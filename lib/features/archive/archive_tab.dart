import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../core/models/sos_message.dart';
import '../../core/models/tag_models.dart';
import '../../core/ui/mesh_theme.dart';
import '../../core/utils/display_formatters.dart';

typedef MeshArchiveCardBuilder = Widget Function(
  SosMessage item,
  double scale, {
  bool allowArchiveSelection,
  bool showMessageSelection,
  int repeatCount,
  VoidCallback? onArchiveGroup,
});

/// Clean native-style Archive & Storage view with compact retention controls,
/// segmented filter pills, tag summaries, and bulk restore/delete actions.
class ArchiveTabView extends StatefulWidget {
  final double scale;
  final double bottomInset;
  final int autoDeleteDays;
  final List<int> retentionOptions;
  final List<SosMessage> allMessages;
  final List<SosMessage> archivedItems;
  final Set<String> selectedArchiveIds;
  final int storageBytes;
  final Set<String> unreadIds;
  final MeshTagItem Function(String tagName) tagFor;
  final MeshArchiveCardBuilder buildEntryCard;
  final ValueChanged<int> onChangeRetentionDays;
  final ValueChanged<List<SosMessage>> onToggleSelectAllArchived;
  final ValueChanged<Iterable<String>> onRestoreArchiveIds;
  final ValueChanged<Iterable<String>> onDeleteArchiveIds;
  final VoidCallback? onClearAllArchive;

  const ArchiveTabView({
    super.key,
    required this.scale,
    required this.bottomInset,
    required this.autoDeleteDays,
    required this.retentionOptions,
    required this.allMessages,
    required this.archivedItems,
    required this.selectedArchiveIds,
    this.storageBytes = 0,
    this.unreadIds = const {},
    required this.tagFor,
    required this.buildEntryCard,
    required this.onChangeRetentionDays,
    required this.onToggleSelectAllArchived,
    required this.onRestoreArchiveIds,
    required this.onDeleteArchiveIds,
    this.onClearAllArchive,
  });

  @override
  State<ArchiveTabView> createState() => _ArchiveTabViewState();
}

class _ArchiveTabViewState extends State<ArchiveTabView> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _filterMode = 'all';
  final Set<String> _selectedFilterTags = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Map<String, int> _allocateStorageBytes() {
    final messages = widget.allMessages;
    if (messages.isEmpty) return const {};

    final weights = messages
        .map((message) => utf8.encode(jsonEncode(message.toJson())).length)
        .toList();
    final totalWeight = weights.fold<int>(0, (sum, bytes) => sum + bytes);
    if (totalWeight == 0) return const {};

    final allocated = <String, int>{};
    var assignedBytes = 0;
    for (var index = 0; index < messages.length; index++) {
      final bytes = index == messages.length - 1
          ? widget.storageBytes - assignedBytes
          : widget.storageBytes * weights[index] ~/ totalWeight;
      allocated[messages[index].messageId] = bytes;
      assignedBytes += bytes;
    }
    return allocated;
  }

  List<_ArchiveBreakdownEntry> _buildBreakdownEntries(
    List<SosMessage> messages, {
    required Map<String, int> storageByMessageId,
  }) {
    final grouped = <String, _ArchiveBreakdownStats>{};
    for (final message in messages) {
      final category = message.category.trim();
      final labels = [
        category.isNotEmpty
            ? category
            : message.allTags.isNotEmpty
            ? message.allTags.first
            : 'Uncategorized',
      ];
      final uniqueLabels = labels.toSet().toList();
      final messageBytes = storageByMessageId[message.messageId] ?? 0;
      final bytesPerLabel = uniqueLabels.isEmpty
          ? 0
          : messageBytes ~/ uniqueLabels.length;
      var remainingBytes = uniqueLabels.isEmpty
          ? 0
          : messageBytes % uniqueLabels.length;

      for (final label in uniqueLabels) {
        final stats = grouped.putIfAbsent(label, _ArchiveBreakdownStats.new);
        stats.messageCount++;
        stats.storageBytes += bytesPerLabel + (remainingBytes > 0 ? 1 : 0);
        if (remainingBytes > 0) remainingBytes--;
      }
    }

    final entries =
        grouped.entries
            .map(
              (entry) => _ArchiveBreakdownEntry(
                label: entry.key,
                messageCount: entry.value.messageCount,
                storageBytes: entry.value.storageBytes,
              ),
            )
            .toList()
          ..sort(
            (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
          );
    return entries;
  }

  Future<void> _openVaultBreakdown(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required List<SosMessage> messages,
    bool showStorage = false,
  }) async {
    final storageByMessageId = showStorage
        ? _allocateStorageBytes()
        : const <String, int>{};
    final sheetHeight = (MediaQuery.sizeOf(context).height * 0.72)
        .clamp(240.0, 520.0)
        .toDouble();

    await showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Builder(
          builder: (context) {
            final c = OfflineSosTheme.colorsOf(context);
            final entries = _buildBreakdownEntries(
              messages,
              storageByMessageId: storageByMessageId,
            );
            return SizedBox(
              height: sheetHeight,
              child: Material(
                key: const ValueKey<String>('archive_vault_breakdown_sheet'),
                color: c.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: c.solidTint(color, 0.16),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(icon, size: 19, color: color),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 17 * widget.scale,
                                fontWeight: FontWeight.w800,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const Divider(height: 12),
                      Expanded(
                        child: ListView.separated(
                          itemCount: entries.isEmpty ? 1 : entries.length,
                          separatorBuilder: (_, _) =>
                              Divider(height: 1, color: c.borderSubtle),
                          itemBuilder: (context, index) {
                            if (entries.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 32),
                                child: Center(
                                  child: Text(
                                    'No messages to show.',
                                    style: TextStyle(color: c.textMuted),
                                  ),
                                ),
                              );
                            }
                            final entry = entries[index];
                            final tag = widget.tagFor(entry.label);
                            final entryColor = c.readableTagColor(tag.color);
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 2,
                                vertical: 2,
                              ),
                              leading: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: c.solidTint(entryColor, 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  tag.icon,
                                  size: 18,
                                  color: entryColor,
                                ),
                              ),
                              title: Text(
                                entry.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                '${entry.messageCount} '
                                '${entry.messageCount == 1 ? 'message' : 'messages'}',
                              ),
                              trailing: showStorage
                                  ? Text(
                                      formatStorageSize(entry.storageBytes),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: c.info,
                                      ),
                                    )
                                  : Text(
                                      '${entry.messageCount}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: entryColor,
                                      ),
                                    ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _openRetentionSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final colors = OfflineSosTheme.colorsOf(ctx);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: colors.solidTint(colors.info, 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.timer_outlined,
                      size: 18,
                      color: colors.info,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Archive Retention',
                      style: TextStyle(
                        fontSize: 17 * widget.scale,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Archived items auto-delete after the selected period.',
                style: TextStyle(fontSize: 12, color: colors.textMuted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.retentionOptions.map((days) {
                  final selected = widget.autoDeleteDays == days;
                  final isNever = days <= 0;
                  return ChoiceChip(
                    avatar: Icon(
                      isNever
                          ? Icons.all_inclusive_rounded
                          : Icons.timer_outlined,
                      size: 15,
                      color: selected ? colors.info : colors.textMuted,
                    ),
                    label: Text(isNever ? 'Never' : '$days days'),
                    selected: selected,
                    onSelected: (_) {
                      Navigator.pop(ctx);
                      widget.onChangeRetentionDays(days);
                    },
                  );
                }).toList(),
              ),
              if (widget.archivedItems.isNotEmpty &&
                  widget.onClearAllArchive != null) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.danger,
                    side: BorderSide(
                      color: colors.solidBorder(colors.danger, 0.45),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    widget.onClearAllArchive!();
                  },
                  icon: const Icon(Icons.delete_sweep_rounded, size: 18),
                  label: const Text(
                    'Clear All Archived',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _openFilterSheet(
    BuildContext context,
    Map<String, int> tagCounts,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final c = OfflineSosTheme.colorsOf(ctx);
          final modeOptions = [
            (
              id: 'all',
              label: 'All Items',
              icon: Icons.all_inbox_rounded,
              color: c.info,
            ),
            (
              id: 'alerts',
              label: 'Alerts',
              icon: Icons.warning_amber_rounded,
              color: c.accent,
            ),
            (
              id: 'chat',
              label: 'Chat',
              icon: Icons.forum_rounded,
              color: const Color(0xFF6366F1),
            ),
            (
              id: 'unread',
              label: 'Unread',
              icon: Icons.mark_chat_unread_rounded,
              color: c.success,
            ),
            (
              id: 'pending',
              label: 'Queued',
              icon: Icons.schedule_rounded,
              color: c.warning,
            ),
          ];

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c.solidTint(c.info, 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.tune_rounded, size: 18, color: c.info),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Filter Archive',
                        style: TextStyle(
                          fontSize: 17 * widget.scale,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    if (_filterMode != 'all' || _selectedFilterTags.isNotEmpty)
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _filterMode = 'all';
                            _selectedFilterTags.clear();
                          });
                          setSheet(() {});
                        },
                        icon: Icon(
                          Icons.restart_alt_rounded,
                          size: 16,
                          color: c.accent,
                        ),
                        label: Text(
                          'Reset',
                          style: TextStyle(
                            color: c.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'MESSAGE TYPE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: c.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: modeOptions.map((m) {
                    final sel = _filterMode == m.id;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        setState(() => _filterMode = m.id);
                        setSheet(() {});
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: sel
                              ? c.solidTint(m.color, 0.18)
                              : c.surfaceSecondary,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: sel ? m.color : c.borderSubtle,
                            width: sel ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              m.icon,
                              size: 15,
                              color: sel ? m.color : c.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              m.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: sel ? m.color : c.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (tagCounts.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'TAG CATEGORIES',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: c.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: tagCounts.entries.map((entry) {
                      final tag = widget.tagFor(entry.key);
                      final col = c.readableTagColor(tag.color);
                      final sel = _selectedFilterTags.contains(entry.key);
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() {
                            if (sel) {
                              _selectedFilterTags.remove(entry.key);
                            } else {
                              _selectedFilterTags.add(entry.key);
                            }
                          });
                          setSheet(() {});
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: c.solidTint(col, sel ? 0.22 : 0.11),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: sel ? col : c.solidBorder(col, 0.35),
                              width: sel ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(tag.icon, size: 14, color: col),
                              const SizedBox(width: 5),
                              Text(
                                '${entry.key} (${entry.value})',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: col,
                                ),
                              ),
                              if (sel) ...[
                                const SizedBox(width: 5),
                                Icon(Icons.check_rounded, size: 14, color: col),
                              ],
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: c.infoButton,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.done_rounded, size: 18),
                  label: const Text(
                    'Done',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  bool _isPending(SosMessage m) =>
      m.deliveryStatus.toLowerCase().contains('pending') ||
      m.deliveryStatus.toLowerCase().contains('queue');

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final s = widget.scale;
    const vaultPurple = Color(0xFF8B5CF6);
    const storageCyan = Color(0xFF06B6D4);
    final archivedCount = widget.archivedItems.length;

    final query = _searchQuery.trim().toLowerCase();
    final filtered = widget.archivedItems.where((m) {
      if (_filterMode == 'alerts' && !m.isAlertItem) return false;
      if (_filterMode == 'chat' && m.isAlertItem) return false;
      if (_filterMode == 'unread' && !widget.unreadIds.contains(m.messageId)) {
        return false;
      }
      if (_filterMode == 'pending' && !_isPending(m)) return false;
      if (_selectedFilterTags.isNotEmpty &&
          !m.allTags.any(_selectedFilterTags.contains)) {
        return false;
      }
      if (query.isNotEmpty) {
        final match =
            m.text.toLowerCase().contains(query) ||
            m.senderNode.toLowerCase().contains(query) ||
            m.allTags.any((t) => t.toLowerCase().contains(query));
        if (!match) return false;
      }
      return true;
    }).toList();

    final Map<String, int> tagCounts = {};
    for (final m in widget.archivedItems) {
      for (final tagName in m.allTags.toSet()) {
        tagCounts[tagName] = (tagCounts[tagName] ?? 0) + 1;
      }
    }

    final activeFilterCount =
        (_filterMode != 'all' ? 1 : 0) + _selectedFilterTags.length;

    final allArchivedSelected =
        filtered.isNotEmpty &&
        filtered.every((m) => widget.selectedArchiveIds.contains(m.messageId));
    final selectedArchiveIds = widget.selectedArchiveIds.toList(
      growable: false,
    );
    final hasSelectedArchiveItems = selectedArchiveIds.isNotEmpty;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, widget.bottomInset + 24),
      children: [
        Container(
          key: const ValueKey<String>('archive_vault_card'),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 10, 15, 6),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: c.solidTint(vaultPurple, 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.archive_rounded,
                        size: 19,
                        color: vaultPurple,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        'Archive Vault',
                        style: TextStyle(
                          fontSize: 17 * s,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _ArchiveSettingRow(
                key: const ValueKey<String>('archive_vault_retention'),
                icon: widget.autoDeleteDays <= 0
                    ? Icons.timer_off_outlined
                    : Icons.timer_outlined,
                label: widget.autoDeleteDays <= 0
                    ? 'Auto-delete · Never'
                    : 'Auto-delete · ${widget.autoDeleteDays} days',
                color: c.warning,
                scale: s,
                onTap: () => _openRetentionSheet(context),
              ),
              Divider(height: 1, color: c.borderSubtle),
              if (widget.archivedItems.isNotEmpty)
                Container(
                  color: c.surfaceMuted,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          key: const ValueKey<String>(
                            'archive_vault_select_all',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: c.info,
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                          ),
                          onPressed: () => widget.onToggleSelectAllArchived(
                            filtered.isNotEmpty
                                ? filtered
                                : widget.archivedItems,
                          ),
                          icon: Icon(
                            allArchivedSelected
                                ? Icons.deselect_rounded
                                : Icons.select_all_rounded,
                            size: 18,
                          ),
                          label: Text(
                            allArchivedSelected ? 'Unselect All' : 'Select All',
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          key: const ValueKey<String>(
                            'archive_vault_restore_selected',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: c.success,
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          onPressed: hasSelectedArchiveItems
                              ? () => widget.onRestoreArchiveIds(
                                  selectedArchiveIds,
                                )
                              : null,
                          icon: const Icon(Icons.unarchive_rounded, size: 17),
                          label: Text(
                            hasSelectedArchiveItems
                                ? 'Restore (${selectedArchiveIds.length})'
                                : 'Restore',
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      if (widget.onClearAllArchive != null ||
                          hasSelectedArchiveItems)
                        Expanded(
                          child: TextButton.icon(
                            key: ValueKey<String>(
                              hasSelectedArchiveItems
                                  ? 'archive_vault_delete_selected'
                                  : 'archive_vault_delete_all',
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: c.danger,
                              visualDensity: VisualDensity.compact,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              minimumSize: const Size(0, 32),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                            ),
                            onPressed: hasSelectedArchiveItems
                                ? () => widget.onDeleteArchiveIds(
                                    selectedArchiveIds,
                                  )
                                : widget.onClearAllArchive,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 17,
                            ),
                            label: Text(
                              hasSelectedArchiveItems
                                  ? 'Delete (${selectedArchiveIds.length})'
                                  : 'Delete All',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (widget.archivedItems.isNotEmpty)
                Divider(height: 1, color: c.borderSubtle),
              _ArchiveMetricRow(
                key: const ValueKey<String>('archive_vault_total_messages'),
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Total messages',
                value: '${widget.allMessages.length}',
                color: c.info,
                onTap: () => _openVaultBreakdown(
                  context,
                  title: 'Total messages',
                  icon: Icons.chat_bubble_outline_rounded,
                  color: c.info,
                  messages: widget.allMessages,
                ),
              ),
              Divider(height: 1, indent: 58, color: c.borderSubtle),
              _ArchiveMetricRow(
                key: const ValueKey<String>('archive_vault_archived_count'),
                icon: Icons.archive_rounded,
                label: 'Archived',
                value: '$archivedCount',
                color: c.accent,
                onTap: () => _openVaultBreakdown(
                  context,
                  title: 'Archived messages',
                  icon: Icons.archive_rounded,
                  color: c.accent,
                  messages: widget.archivedItems,
                ),
              ),
              Divider(height: 1, indent: 58, color: c.borderSubtle),
              _ArchiveMetricRow(
                key: const ValueKey<String>('archive_vault_storage_used'),
                icon: Icons.storage_rounded,
                label: 'Space used',
                value: formatStorageSize(widget.storageBytes),
                color: storageCyan,
                onTap: () => _openVaultBreakdown(
                  context,
                  title: 'Space used',
                  icon: Icons.storage_rounded,
                  color: storageCyan,
                  messages: widget.allMessages,
                  showStorage: true,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search archive…',
                    isDense: true,
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 19,
                      color: c.textMuted,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 17),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: c.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: c.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: c.border),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: activeFilterCount > 0
                  ? c.solidTint(c.info, 0.16)
                  : c.surface,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey<String>('archive_filter_button'),
                onTap: () => _openFilterSheet(context, tagCounts),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: activeFilterCount > 0 ? c.info : c.border,
                      width: activeFilterCount > 0 ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: activeFilterCount > 0 ? c.info : c.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        activeFilterCount > 0
                            ? 'Filter ($activeFilterCount)'
                            : 'Filter',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: activeFilterCount > 0 ? c.info : c.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        if (activeFilterCount > 0) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.filter_alt_rounded, size: 14, color: c.info),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  [
                    if (_filterMode != 'all') _filterMode.toUpperCase(),
                    ..._selectedFilterTags,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5 * s,
                    fontWeight: FontWeight.w700,
                    color: c.info,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () => setState(() {
                  _filterMode = 'all';
                  _selectedFilterTags.clear();
                }),
                child: Text(
                  'Clear Filters',
                  style: TextStyle(fontSize: 11.5, color: c.accent),
                ),
              ),
            ],
          ),
        ],

        const SizedBox(height: 14),

        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: c.solidTint(c.warning, 0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.solidBorder(c.warning, 0.35)),
                  ),
                  child: Icon(
                    Icons.inventory_2_rounded,
                    size: 27,
                    color: c.warning,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.archivedItems.isEmpty
                      ? 'No Archived Messages'
                      : 'No Matching Items',
                  style: TextStyle(
                    fontSize: 15.5 * s,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.archivedItems.isEmpty
                      ? 'Swipe left on messages in Feed to store them safely here.'
                      : 'Try clearing search or adjusting your Filter options.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12 * s, color: c.textMuted),
                ),
              ],
            ),
          )
        else
          ...filtered.map(
            (m) => widget.buildEntryCard(
              m,
              s,
              allowArchiveSelection: true,
              showMessageSelection: false,
            ),
          ),
      ],
    );
  }
}

class _ArchiveSettingRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final double scale;
  final VoidCallback onTap;

  const _ArchiveSettingRow({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.scale,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final readable = c.readableTagColor(color);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 21, color: readable),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5 * scale,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

class _ArchiveMetricRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  const _ArchiveMetricRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final readable = c.readableTagColor(color);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: c.solidTint(readable, 0.13),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: readable),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Icon(Icons.chevron_right_rounded, color: c.textMuted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ArchiveBreakdownStats {
  int messageCount = 0;
  int storageBytes = 0;
}

class _ArchiveBreakdownEntry {
  final String label;
  final int messageCount;
  final int storageBytes;

  const _ArchiveBreakdownEntry({
    required this.label,
    required this.messageCount,
    required this.storageBytes,
  });
}
