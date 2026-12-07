import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/models/sos_message.dart';
import '../../core/models/tag_models.dart';
import '../../core/ui/mesh_theme.dart';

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
  final List<SosMessage> archivedItems;
  final Set<String> selectedArchiveIds;
  final int totalStoredCount;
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
    required this.archivedItems,
    required this.selectedArchiveIds,
    this.totalStoredCount = 0,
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
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colors.solidTint(colors.info, 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.auto_delete_rounded,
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
                          : Icons.schedule_rounded,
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

    final kbUsed = widget.storageBytes / 1024;
    const budgetKb = 512.0;
    final usageRatio = math.min(1.0, math.max(0.0, kbUsed / budgetKb));
    final allArchivedSelected =
        filtered.isNotEmpty &&
        filtered.every((m) => widget.selectedArchiveIds.contains(m.messageId));

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, widget.bottomInset + 24),
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.solidTint(vaultPurple, 0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: c.solidBorder(vaultPurple, 0.45),
                      ),
                    ),
                    child: const Icon(
                      Icons.inventory_2_rounded,
                      size: 20,
                      color: vaultPurple,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Archive Vault',
                          style: TextStyle(
                            fontSize: 15.5 * s,
                            fontWeight: FontWeight.w800,
                            color: c.textPrimary,
                          ),
                        ),
                        Text(
                          widget.autoDeleteDays <= 0
                              ? 'Kept permanently until deleted'
                              : 'Auto-cleans after ${widget.autoDeleteDays} days',
                          style: TextStyle(
                            fontSize: 11 * s,
                            color: c.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _openRetentionSheet(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: c.solidTint(c.info, 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: c.solidBorder(c.info, 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.autoDeleteDays <= 0
                                ? Icons.all_inclusive_rounded
                                : Icons.auto_delete_outlined,
                            size: 13.5,
                            color: c.info,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.autoDeleteDays <= 0
                                ? 'Never'
                                : '${widget.autoDeleteDays}d purge',
                            style: TextStyle(
                              fontSize: 11 * s,
                              fontWeight: FontWeight.w700,
                              color: c.info,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _StorageColorStatCard(
                      icon: Icons.mark_chat_read_rounded,
                      label: 'Stored',
                      value: '${widget.totalStoredCount}',
                      color: vaultPurple,
                      scale: s,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StorageColorStatCard(
                      icon: Icons.archive_rounded,
                      label: 'Archived',
                      value: '${widget.archivedItems.length}',
                      color: c.warning,
                      scale: s,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StorageColorStatCard(
                      icon: Icons.sd_storage_rounded,
                      label: 'Used Space',
                      value: '${kbUsed.toStringAsFixed(1)} KB',
                      color: storageCyan,
                      scale: s,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.pie_chart_outline_rounded, size: 13, color: c.textMuted),
                  const SizedBox(width: 5),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: widget.storageBytes == 0 ? 0.02 : usageRatio,
                        minHeight: 5,
                        backgroundColor: c.surfaceMuted,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          usageRatio > 0.8 ? c.warning : storageCyan,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '512 KB',
                    style: TextStyle(
                      fontSize: 10 * s,
                      fontWeight: FontWeight.w700,
                      color: c.textMuted,
                    ),
                  ),
                ],
              ),
              if (widget.archivedItems.isNotEmpty) ...[
                const SizedBox(height: 11),
                Divider(height: 1, color: c.borderSubtle),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ArchiveActionButton(
                        key: const ValueKey<String>('archive_vault_select_all'),
                        icon: allArchivedSelected
                            ? Icons.deselect_rounded
                            : Icons.select_all_rounded,
                        label: allArchivedSelected
                            ? 'Unselect All'
                            : 'Select All',
                        color: c.info,
                        onTap: () => widget.onToggleSelectAllArchived(
                          filtered.isNotEmpty ? filtered : widget.archivedItems,
                        ),
                      ),
                    ),
                    if (widget.onClearAllArchive != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ArchiveActionButton(
                          key: const ValueKey<String>('archive_vault_delete_all'),
                          icon: Icons.delete_forever_rounded,
                          label: 'Delete All',
                          color: c.danger,
                          onTap: widget.onClearAllArchive!,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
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
                        color: activeFilterCount > 0
                            ? c.info
                            : c.textSecondary,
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

        if (widget.selectedArchiveIds.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.solidBorder(c.info, 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: c.solidTint(c.info, 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.checklist_rounded,
                            size: 14,
                            color: c.info,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${widget.selectedArchiveIds.length} Selected',
                            style: TextStyle(
                              fontSize: 11.5 * s,
                              fontWeight: FontWeight.w800,
                              color: c.info,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => widget.onToggleSelectAllArchived(
                        filtered.isNotEmpty ? filtered : widget.archivedItems,
                      ),
                      child: Text(
                        allArchivedSelected ? 'Unselect' : 'Select All',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: c.info,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ArchiveActionButton(
                        icon: Icons.unarchive_rounded,
                        label: 'Restore (${widget.selectedArchiveIds.length})',
                        color: c.success,
                        onTap: () => widget.onRestoreArchiveIds(
                          widget.selectedArchiveIds.toList(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ArchiveActionButton(
                        icon: Icons.delete_forever_rounded,
                        label: 'Delete (${widget.selectedArchiveIds.length})',
                        color: c.danger,
                        onTap: () => widget.onDeleteArchiveIds(
                          widget.selectedArchiveIds.toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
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

class _StorageColorStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final double scale;

  const _StorageColorStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final readable = c.readableTagColor(color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
      decoration: BoxDecoration(
        color: c.solidTint(readable, 0.12),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: c.solidBorder(readable, 0.38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: c.solidTint(readable, 0.22),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, size: 13.5, color: readable),
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 14 * scale,
                fontWeight: FontWeight.w800,
                color: readable,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10.2 * scale,
                fontWeight: FontWeight.w700,
                color: c.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchiveActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ArchiveActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Material(
      color: c.solidTint(color, 0.14),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.solidBorder(color, 0.45)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: c.solidTint(color, 0.24),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, size: 14, color: color),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
