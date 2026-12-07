import 'package:material_ui/material_ui.dart';

import '../../core/models/sos_message.dart';
import '../../core/models/tag_models.dart';
import '../../core/ui/feed_theme_presets.dart';
import '../../core/ui/mesh_theme.dart';

typedef MeshEntryCardBuilder = Widget Function(
  SosMessage item,
  double scale, {
  bool allowArchiveSelection,
  bool showMessageSelection,
  int repeatCount,
  VoidCallback? onArchiveGroup,
});

/// Alerts & Chat feed with deterministic self/device message colors,
/// tag-colored category badges, search/filter controls, and an optimized
/// Direct Chat device selector.
class MessagesSectionTabView extends StatefulWidget {
  final double scale;
  final double bottomInset;
  final int messagesSubTab;
  final List<SosMessage> activeAlertsList;
  final List<SosMessage> activeMessagesList;
  final List<String> selectedFilterTags;
  final Set<String> selectedMessageIds;
  final Set<String> unreadIds;
  final Map<String, String> connectedPeers;
  final String? selectedTargetPeerId;
  final ValueChanged<String?>? onSelectDirectPeer;
  final Future<void> Function(
    String text, {
    String? peerId,
    bool attachLocation,
    List<String> categories,
  })?
  onSendDirectChat;
  final List<MeshTagItem> availableTags;
  final Future<String?> Function()? onAddCustomTag;
  final VoidCallback? onRescanMesh;
  final MeshTagItem Function(String tagName) tagFor;
  final MeshEntryCardBuilder buildEntryCard;
  final ValueChanged<int> onSubTabChanged;
  final VoidCallback onOpenFilterMenu;
  final VoidCallback onOpenCategoryArchiveSheet;
  final VoidCallback? onMarkAllRead;
  final ValueChanged<List<SosMessage>> onToggleSelectAllVisible;
  final ValueChanged<Iterable<String>> onArchiveMessageIds;

  const MessagesSectionTabView({
    super.key,
    required this.scale,
    required this.bottomInset,
    required this.messagesSubTab,
    required this.activeAlertsList,
    required this.activeMessagesList,
    required this.selectedFilterTags,
    required this.selectedMessageIds,
    this.unreadIds = const {},
    this.connectedPeers = const {},
    this.selectedTargetPeerId,
    this.onSelectDirectPeer,
    this.onSendDirectChat,
    this.availableTags = const [],
    this.onAddCustomTag,
    this.onRescanMesh,
    required this.tagFor,
    required this.buildEntryCard,
    required this.onSubTabChanged,
    required this.onOpenFilterMenu,
    required this.onOpenCategoryArchiveSheet,
    this.onMarkAllRead,
    required this.onToggleSelectAllVisible,
    required this.onArchiveMessageIds,
  });

  @override
  State<MessagesSectionTabView> createState() => _MessagesSectionTabViewState();
}

class _MessagesSectionTabViewState extends State<MessagesSectionTabView> {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _chatCtrl = TextEditingController();
  bool _selectionMode = false;
  bool _filterPeerThread = false;
  bool _attachLocation = false;
  bool _sendingChat = false;
  final List<String> _selectedVisualTags = ['Chat'];
  String _searchQuery = '';

  List<String> get _effectiveSelectedTags =>
      _selectedVisualTags.isEmpty ? const ['Chat'] : _selectedVisualTags;

  void _toggleVisualTag(String tagName) {
    final idx = _selectedVisualTags.indexWhere(
      (e) => e.toLowerCase() == tagName.toLowerCase(),
    );
    if (idx >= 0) {
      _selectedVisualTags.removeAt(idx);
    } else {
      _selectedVisualTags.add(tagName);
    }
  }

  Future<void> _handleAddCustomTag(VoidCallback refresh) async {
    if (widget.onAddCustomTag == null) return;
    final created = await widget.onAddCustomTag!();
    if (!mounted) return;
    if (created != null && created.trim().isNotEmpty) {
      final clean = created.trim();
      final exists = _selectedVisualTags.any(
        (e) => e.toLowerCase() == clean.toLowerCase(),
      );
      if (!exists) {
        _selectedVisualTags.add(clean);
      }
      setState(() {});
      refresh();
    }
  }

  String _tagsSummaryLabel() {
    final effective = _effectiveSelectedTags;
    if (effective.length == 1) {
      return 'Tags · ${effective.first}';
    }
    return 'Tags · ${effective.first} +${effective.length - 1}';
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _chatCtrl.dispose();
    super.dispose();
  }

  String _formatDateHeading(String key) {
    final now = DateTime.now();
    final todayKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final yest = now.subtract(const Duration(days: 1));
    final yestKey =
        '${yest.year}-${yest.month.toString().padLeft(2, '0')}-${yest.day.toString().padLeft(2, '0')}';
    if (key == todayKey) return 'Today';
    if (key == yestKey) return 'Yesterday';
    final parts = key.split('-');
    if (parts.length == 3) {
      final m = int.tryParse(parts[1]) ?? 1;
      return '${parts[2]} ${_months[(m - 1).clamp(0, 11)]} ${parts[0]}';
    }
    return key;
  }

  List<_GroupedDisplayItem> _groupAlerts(List<SosMessage> source) {
    final grouped = <String, _GroupedDisplayItem>{};
    final order = <String>[];
    for (final m in source) {
      final gk = '${m.dateKey}|${m.senderNode}|${m.category}|${m.text.trim()}';
      if (!grouped.containsKey(gk)) {
        grouped[gk] = _GroupedDisplayItem(lead: m, ids: [m.messageId]);
        order.add(gk);
      } else {
        grouped[gk]!.ids.add(m.messageId);
      }
    }
    return order.map((k) => grouped[k]!).toList();
  }

  Future<void> _openDeviceSelectorSheet(BuildContext context) async {
    String peerQuery = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final c = OfflineSosTheme.colorsOf(ctx);
          final peers = widget.connectedPeers.entries.toList();
          final q = peerQuery.trim().toLowerCase();
          final filteredPeers = q.isEmpty
              ? peers
              : peers
                    .where(
                      (p) =>
                          p.value.toLowerCase().contains(q) ||
                          p.key.toLowerCase().contains(q),
                    )
                    .toList();
          final allMeshSelected = widget.selectedTargetPeerId == null;

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              18,
              6,
              18,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(Icons.devices_rounded, size: 20, color: c.info),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Select Chat Target',
                        style: TextStyle(
                          fontSize: 17 * widget.scale,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: c.solidTint(
                          peers.isNotEmpty ? c.success : c.textMuted,
                          0.15,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${peers.length} online',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: peers.isNotEmpty ? c.success : c.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _DeviceTargetTile(
                  avatarColor: c.info,
                  icon: Icons.wifi_tethering_rounded,
                  title: 'All Mesh Peers',
                  selected: allMeshSelected,
                  online: true,
                  onTap: () {
                    widget.onSelectDirectPeer?.call(null);
                    setState(() => _filterPeerThread = false);
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'CONNECTED DEVICES (${peers.length})',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: c.textMuted,
                      ),
                    ),
                  ],
                ),
                if (peers.length > 3) ...[
                  const SizedBox(height: 8),
                  TextField(
                    onChanged: (v) => setSheet(() => peerQuery = v),
                    decoration: InputDecoration(
                      hintText: 'Search device name…',
                      isDense: true,
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: c.textMuted,
                      ),
                      filled: true,
                      fillColor: c.surfaceInput,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: c.borderSubtle),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                if (peers.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: c.surfaceSecondary,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.smartphone_outlined,
                          size: 28,
                          color: c.textMuted,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'No devices connected right now',
                          style: TextStyle(
                            fontSize: 13 * widget.scale,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                        if (widget.onRescanMesh != null) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              widget.onRescanMesh!();
                            },
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Rescan Mesh'),
                          ),
                        ],
                      ],
                    ),
                  )
                else if (filteredPeers.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Center(
                      child: Text(
                        'No device matches "$peerQuery"',
                        style: TextStyle(fontSize: 12.5, color: c.textMuted),
                      ),
                    ),
                  )
                else
                  ...filteredPeers.map((entry) {
                    final deviceStyle = MeshSenderColorCatalog.forSender(
                      entry.value,
                    );
                    final isSel = widget.selectedTargetPeerId == entry.key;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _DeviceTargetTile(
                        avatarColor: deviceStyle.accent,
                        icon: Icons.smartphone_rounded,
                        title: entry.value,
                        subtitle: 'Direct private chat · ID ${entry.key}',
                        selected: isSel,
                        online: true,
                        onTap: () {
                          widget.onSelectDirectPeer?.call(entry.key);
                          Navigator.pop(ctx);
                        },
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openMultiTagPickerDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) {
          final c = OfflineSosTheme.colorsOf(ctx);
          final tagOptions = widget.availableTags.isNotEmpty
              ? widget.availableTags
              : [widget.tagFor(_effectiveSelectedTags.first)];

          return Dialog(
            backgroundColor: c.surface,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: c.border),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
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
                          border: Border.all(color: c.solidBorder(c.info, 0.42)),
                        ),
                        child: Icon(
                          Icons.bookmarks_rounded,
                          size: 18,
                          color: c.info,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Chat Tags',
                              style: TextStyle(
                                fontSize: 16 * widget.scale,
                                fontWeight: FontWeight.w800,
                                color: c.textPrimary,
                              ),
                            ),
                            Text(
                              '${_effectiveSelectedTags.length} selected · Display only',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: c.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(Icons.close_rounded, color: c.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _MultiTagSelectorPanel(
                    tags: tagOptions,
                    selectedTags: _selectedVisualTags,
                    onToggleTag: (name) {
                      setState(() => _toggleVisualTag(name));
                      setDialog(() {});
                    },
                    onClear: () {
                      setState(() => _selectedVisualTags.clear());
                      setDialog(() {});
                    },
                    onCreateCustomTag: widget.onAddCustomTag == null
                        ? null
                        : () => _handleAddCustomTag(() => setDialog(() {})),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Done',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openComposeDialog(BuildContext context) async {
    if (widget.onSendDirectChat == null) return;
    bool showTagPicker = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) {
          final c = OfflineSosTheme.colorsOf(ctx);
          final selectedPeerName = widget.selectedTargetPeerId == null
              ? null
              : widget.connectedPeers[widget.selectedTargetPeerId];
          final targetAccent = selectedPeerName == null
              ? c.info
              : MeshSenderColorCatalog.forSender(selectedPeerName).accent;
          final effectiveTags = _effectiveSelectedTags;
          final primaryTag = widget.tagFor(effectiveTags.first);
          final tagColor = c.readableTagColor(primaryTag.color);
          final tagOptions = widget.availableTags.isNotEmpty
              ? widget.availableTags
              : [primaryTag];

          return Dialog(
            backgroundColor: c.surface,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: c.border),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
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
                          color: c.solidTint(targetAccent, 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: c.solidBorder(targetAccent, 0.45),
                          ),
                        ),
                        child: Icon(
                          selectedPeerName == null
                              ? Icons.wifi_tethering_rounded
                              : Icons.smartphone_rounded,
                          size: 18,
                          color: targetAccent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedPeerName ?? 'Broadcast Chat',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16 * widget.scale,
                                fontWeight: FontWeight.w800,
                                color: c.textPrimary,
                              ),
                            ),
                            Text(
                              selectedPeerName == null
                                  ? 'All Mesh · Sent to Chat'
                                  : 'Direct Private · Sent to Chat',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: targetAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(Icons.close_rounded, color: c.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () =>
                              setDialog(() => showTagPicker = !showTagPicker),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: c.solidTint(tagColor, 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: showTagPicker
                                    ? tagColor
                                    : c.solidBorder(tagColor, 0.45),
                                width: showTagPicker ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(primaryTag.icon, size: 16, color: tagColor),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _tagsSummaryLabel(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: tagColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  showTagPicker
                                      ? Icons.expand_less_rounded
                                      : Icons.expand_more_rounded,
                                  size: 16,
                                  color: tagColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            setState(() => _attachLocation = !_attachLocation);
                            setDialog(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: _attachLocation
                                  ? c.solidTint(c.success, 0.16)
                                  : c.surfaceSecondary,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _attachLocation
                                    ? c.success
                                    : c.borderSubtle,
                                width: _attachLocation ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _attachLocation
                                      ? Icons.location_on_rounded
                                      : Icons.add_location_alt_outlined,
                                  size: 16,
                                  color: _attachLocation
                                      ? c.success
                                      : c.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _attachLocation ? 'GPS On' : 'GPS',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _attachLocation
                                        ? c.success
                                        : c.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (showTagPicker) ...[
                    const SizedBox(height: 10),
                    _MultiTagSelectorPanel(
                      tags: tagOptions,
                      selectedTags: _selectedVisualTags,
                      onToggleTag: (name) {
                        setState(() => _toggleVisualTag(name));
                        setDialog(() {});
                      },
                      onClear: () {
                        setState(() => _selectedVisualTags.clear());
                        setDialog(() {});
                      },
                      onCreateCustomTag: widget.onAddCustomTag == null
                          ? null
                          : () => _handleAddCustomTag(() => setDialog(() {})),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _chatCtrl,
                    minLines: 5,
                    maxLines: 9,
                    autofocus: true,
                    onChanged: (_) => setDialog(() {}),
                    decoration: InputDecoration(
                      hintText: 'Enter message…',
                      alignLabelWithHint: true,
                      filled: true,
                      fillColor: c.surfaceInput,
                      contentPadding: const EdgeInsets.all(14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: c.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: c.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: targetAccent, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _sendingChat || _chatCtrl.text.trim().isEmpty
                          ? null
                          : () async {
                              final msgText = _chatCtrl.text.trim();
                              if (msgText.isEmpty) return;
                              setDialog(() => _sendingChat = true);
                              setState(() => _sendingChat = true);
                              try {
                                await widget.onSendDirectChat!(
                                  msgText,
                                  peerId: widget.selectedTargetPeerId,
                                  attachLocation: _attachLocation,
                                  categories: List<String>.from(
                                    _effectiveSelectedTags,
                                  ),
                                );
                                _chatCtrl.clear();
                                if (ctx.mounted) Navigator.pop(ctx);
                              } finally {
                                if (mounted) {
                                  setState(() => _sendingChat = false);
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: targetAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _sendingChat
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              selectedPeerName == null
                                  ? Icons.send_rounded
                                  : Icons.lock_rounded,
                              size: 18,
                            ),
                      label: const Text(
                        'SEND',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final s = widget.scale;
    final isChatTab = widget.messagesSubTab == 0;
    final rawList = isChatTab
        ? widget.activeMessagesList
        : widget.activeAlertsList;

    final selectedPeerName = widget.selectedTargetPeerId == null
        ? null
        : widget.connectedPeers[widget.selectedTargetPeerId];
    final selectedPeerColor = selectedPeerName == null
        ? c.info
        : MeshSenderColorCatalog.forSender(selectedPeerName).accent;

    final query = _searchQuery.trim().toLowerCase();
    final filtered = rawList.where((m) {
      if (isChatTab && _filterPeerThread && selectedPeerName != null) {
        final involvesPeer =
            m.senderNode == selectedPeerName ||
            m.targetNode == selectedPeerName;
        if (!involvesPeer) return false;
      }
      if (widget.selectedFilterTags.isNotEmpty &&
          !m.allTags.any(widget.selectedFilterTags.contains)) {
        return false;
      }
      if (query.isNotEmpty) {
        final matches =
            m.text.toLowerCase().contains(query) ||
            m.senderNode.toLowerCase().contains(query) ||
            m.allTags.any((t) => t.toLowerCase().contains(query));
        if (!matches) return false;
      }
      return true;
    }).toList();

    final alertUnread = widget.activeAlertsList
        .where((m) => widget.unreadIds.contains(m.messageId))
        .length;
    final chatUnread = widget.activeMessagesList
        .where((m) => widget.unreadIds.contains(m.messageId))
        .length;

    final displayedGroups = isChatTab
        ? filtered
              .map((m) => _GroupedDisplayItem(lead: m, ids: [m.messageId]))
              .toList()
        : _groupAlerts(filtered);

    final selectedCount = widget.selectedMessageIds.length;
    final visibleIds = filtered.map((m) => m.messageId).toSet();
    final selfAccent = MeshSenderColorCatalog.selfStyle.accent;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              isChatTab ? 10 : 20,
            ),
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SubTabPill(
                        label: 'Alerts (${widget.activeAlertsList.length})',
                        icon: Icons.warning_amber_rounded,
                        selected: !isChatTab,
                        activeColor: c.accent,
                        unreadDot: alertUnread > 0,
                        onTap: () => widget.onSubTabChanged(1),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _SubTabPill(
                        label: 'Chat (${widget.activeMessagesList.length})',
                        icon: Icons.forum_rounded,
                        selected: isChatTab,
                        activeColor: selfAccent,
                        unreadDot: chatUnread > 0,
                        onTap: () => widget.onSubTabChanged(0),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: isChatTab
                              ? 'Search chat…'
                              : 'Search alerts…',
                          isDense: true,
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 19,
                            color: c.textMuted,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 17,
                                  ),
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
                  const SizedBox(width: 6),
                  _CompactSquareAction(
                    icon: Icons.filter_list_rounded,
                    active: widget.selectedFilterTags.isNotEmpty,
                    tooltip: 'Filter by tag',
                    onTap: widget.onOpenFilterMenu,
                  ),
                  if (rawList.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    _CompactSquareAction(
                      icon: Icons.inventory_2_outlined,
                      active: false,
                      tooltip: 'Archive by tag',
                      onTap: widget.onOpenCategoryArchiveSheet,
                    ),
                    const SizedBox(width: 6),
                    _CompactSquareAction(
                      icon: Icons.checklist_rounded,
                      active: _selectionMode,
                      tooltip: 'Select items',
                      onTap: () =>
                          setState(() => _selectionMode = !_selectionMode),
                    ),
                  ],
                ],
              ),

              if (widget.unreadIds.isNotEmpty ||
                  _selectionMode ||
                  selectedCount > 0) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.border),
                  ),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (_selectionMode && filtered.isNotEmpty) ...[
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: () =>
                              widget.onToggleSelectAllVisible(filtered),
                          icon: const Icon(Icons.select_all_rounded, size: 16),
                          label: Text(
                            filtered.every(
                                  (m) => widget.selectedMessageIds.contains(
                                    m.messageId,
                                  ),
                                )
                                ? 'Unselect All'
                                : 'Select All',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                      if (widget.unreadIds.isNotEmpty &&
                          widget.onMarkAllRead != null)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: widget.onMarkAllRead,
                          icon: Icon(
                            Icons.done_all_rounded,
                            size: 16,
                            color: c.info,
                          ),
                          label: Text(
                            'Mark Read (${widget.unreadIds.length})',
                            style: TextStyle(fontSize: 12, color: c.info),
                          ),
                        ),
                      if (selectedCount > 0)
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            backgroundColor: c.solidTint(c.warning, 0.18),
                            foregroundColor: c.warning,
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () {
                            final toArchive = widget.selectedMessageIds
                                .where(visibleIds.contains)
                                .toList();
                            widget.onArchiveMessageIds(
                              toArchive.isEmpty
                                  ? widget.selectedMessageIds.toList()
                                  : toArchive,
                            );
                          },
                          icon: const Icon(Icons.archive_rounded, size: 15),
                          label: Text('Archive ($selectedCount)'),
                        ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),

              if (displayedGroups.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 30,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.border),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        isChatTab
                            ? Icons.chat_bubble_outline_rounded
                            : Icons.sensors_off_rounded,
                        size: 32,
                        color: isChatTab ? selfAccent : c.accent,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isChatTab
                            ? (_filterPeerThread && selectedPeerName != null
                                  ? 'No Messages With $selectedPeerName'
                                  : 'No Messages')
                            : 'No Emergency Alerts',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15.5 * s,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ..._buildDateGroupedList(displayedGroups, s, c),
            ],
          ),
        ),

        if (isChatTab && widget.onSendDirectChat != null)
          _buildDirectChatDock(
            context,
            c: c,
            s: s,
            selectedPeerName: selectedPeerName,
            selectedPeerColor: selectedPeerColor,
            selfAccent: selfAccent,
          ),
      ],
    );
  }

  Widget _buildDirectChatDock(
    BuildContext context, {
    required OfflineSosColors c,
    required double s,
    required String? selectedPeerName,
    required Color selectedPeerColor,
    required Color selfAccent,
  }) {
    final effectiveTags = _effectiveSelectedTags;
    final primaryTag = widget.tagFor(effectiveTags.first);
    final primaryTagColor = c.readableTagColor(primaryTag.color);
    final isBroadcast = selectedPeerName == null;
    final hasCustomTagSelection =
        effectiveTags.length > 1 ||
        effectiveTags.first.toLowerCase() != 'chat';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _DockSlotButton(
                  icon: Icons.wifi_tethering_rounded,
                  label: 'Broadcast',
                  color: isBroadcast ? c.info : c.textSecondary,
                  highlighted: isBroadcast,
                  onTap: () {
                    widget.onSelectDirectPeer?.call(null);
                    setState(() => _filterPeerThread = false);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 3,
                child: _DockSlotButton(
                  key: const ValueKey<String>('direct_chat_target_button'),
                  icon: Icons.devices_rounded,
                  trailingIcon: Icons.expand_more_rounded,
                  label: 'Devices (${widget.connectedPeers.length})',
                  color: isBroadcast ? c.textPrimary : selectedPeerColor,
                  highlighted: !isBroadcast,
                  bordered: true,
                  onTap: () => _openDeviceSelectorSheet(context),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 4,
                child: _SelectedPeerSlot(
                  peerName: selectedPeerName,
                  peerColor: selectedPeerColor,
                  onTap: () => _openDeviceSelectorSheet(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: _DockSlotButton(
                  key: const ValueKey<String>('direct_chat_tags_button'),
                  icon: primaryTag.icon,
                  trailingIcon: Icons.expand_more_rounded,
                  label: _tagsSummaryLabel(),
                  color: primaryTagColor,
                  highlighted: true,
                  onTap: () => _openMultiTagPickerDialog(context),
                ),
              ),
              if (!isBroadcast) ...[
                const SizedBox(width: 6),
                Expanded(
                  flex: 3,
                  child: _DockSlotButton(
                    icon: _filterPeerThread
                        ? Icons.filter_alt_rounded
                        : Icons.filter_alt_outlined,
                    label: 'Thread',
                    color: _filterPeerThread
                        ? selectedPeerColor
                        : c.textSecondary,
                    highlighted: _filterPeerThread,
                    bordered: true,
                    onTap: () => setState(
                      () => _filterPeerThread = !_filterPeerThread,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Expanded(
                flex: 3,
                child: Semantics(
                  label: _attachLocation
                      ? 'GPS attached (tap to disable)'
                      : 'Attach GPS coordinates',
                  button: true,
                  child: _DockSlotButton(
                    icon: _attachLocation
                        ? Icons.location_on_rounded
                        : Icons.add_location_alt_outlined,
                    label: _attachLocation ? 'GPS On' : 'GPS',
                    color: _attachLocation ? c.success : c.textSecondary,
                    highlighted: _attachLocation,
                    bordered: true,
                    onTap: () => setState(
                      () => _attachLocation = !_attachLocation,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Material(
            color: c.surfaceSecondary,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const ValueKey<String>('direct_chat_compose_trigger'),
              onTap: () => _openComposeDialog(context),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 9, 8, 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isBroadcast ? c.borderSubtle : selectedPeerColor,
                    width: isBroadcast ? 1 : 1.4,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.edit_note_rounded,
                      size: 19,
                      color: isBroadcast ? c.textMuted : selectedPeerColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _chatCtrl.text.trim().isNotEmpty
                            ? _chatCtrl.text.trim()
                            : 'Enter message…',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5 * s,
                          fontWeight: FontWeight.w500,
                          color: _chatCtrl.text.trim().isNotEmpty
                              ? c.textPrimary
                              : c.textMuted,
                        ),
                      ),
                    ),
                    if (hasCustomTagSelection) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: c.solidTint(primaryTagColor, 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          effectiveTags.length > 1
                              ? '${effectiveTags.first} +${effectiveTags.length - 1}'
                              : effectiveTags.first,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: primaryTagColor,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isBroadcast ? selfAccent : selectedPeerColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isBroadcast
                                ? Icons.send_rounded
                                : Icons.lock_outline_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            'Send',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDateGroupedList(
    List<_GroupedDisplayItem> items,
    double s,
    OfflineSosColors c,
  ) {
    final out = <Widget>[];
    String? lastDate;
    for (final group in items) {
      if (group.lead.dateKey != lastDate) {
        lastDate = group.lead.dateKey;
        out.add(
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 10),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: c.surfaceSecondary,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.borderSubtle),
                ),
                child: Text(
                  _formatDateHeading(lastDate),
                  style: TextStyle(
                    fontSize: 11 * s,
                    fontWeight: FontWeight.w700,
                    color: c.textMuted,
                  ),
                ),
              ),
            ),
          ),
        );
      }
      out.add(
        widget.buildEntryCard(
          group.lead,
          s,
          allowArchiveSelection: false,
          showMessageSelection:
              _selectionMode || widget.selectedMessageIds.isNotEmpty,
          repeatCount: group.ids.length,
          onArchiveGroup: () => widget.onArchiveMessageIds(group.ids),
        ),
      );
    }
    return out;
  }
}

class _DeviceTargetTile extends StatelessWidget {
  final Color avatarColor;
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final bool online;
  final VoidCallback onTap;

  const _DeviceTargetTile({
    required this.avatarColor,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.online,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final subtitle = this.subtitle;
    return Material(
      color: selected
          ? c.solidTint(avatarColor, 0.15)
          : c.surfaceSecondary,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? avatarColor : c.borderSubtle,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: avatarColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 18, color: Colors.white),
                  ),
                  if (online)
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: c.success,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.surface, width: 1.8),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                    if (subtitle != null && subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: c.textMuted),
                      ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, color: avatarColor, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupedDisplayItem {
  final SosMessage lead;
  final List<String> ids;

  _GroupedDisplayItem({required this.lead, required this.ids});
}

class _SubTabPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final bool unreadDot;
  final VoidCallback onTap;

  const _SubTabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.unreadDot,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Material(
      color: selected ? activeColor : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : c.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : c.textSecondary,
                    ),
                  ),
                ),
              ),
              if (unreadDot && !selected) ...[
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: activeColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactSquareAction extends StatelessWidget {
  final IconData icon;
  final bool active;
  final String tooltip;
  final VoidCallback onTap;

  const _CompactSquareAction({
    required this.icon,
    required this.active,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? c.infoFill : c.surface,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: active ? c.info : c.border),
            ),
            child: Icon(
              icon,
              size: 19,
              color: active ? c.info : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _DockSlotButton extends StatelessWidget {
  final IconData icon;
  final IconData? trailingIcon;
  final String label;
  final Color color;
  final bool highlighted;
  final bool bordered;
  final VoidCallback onTap;

  const _DockSlotButton({
    super.key,
    required this.icon,
    this.trailingIcon,
    required this.label,
    required this.color,
    required this.highlighted,
    this.bordered = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Material(
      color: highlighted ? c.solidTint(color, 0.16) : c.surfaceSecondary,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: highlighted
                  ? c.solidBorder(color, 0.55)
                  : (bordered ? c.borderSubtle : Colors.transparent),
              width: highlighted ? 1.2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 2),
                Icon(trailingIcon, size: 15, color: color),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectedPeerSlot extends StatelessWidget {
  final String? peerName;
  final Color peerColor;
  final VoidCallback onTap;

  const _SelectedPeerSlot({
    required this.peerName,
    required this.peerColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final hasPeer = peerName != null;
    return Material(
      color: hasPeer ? c.solidTint(peerColor, 0.14) : c.surfaceSecondary,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasPeer ? c.solidBorder(peerColor, 0.5) : c.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (hasPeer) ...[
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: peerColor,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.smartphone_rounded,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 6.5,
                        height: 6.5,
                        decoration: BoxDecoration(
                          color: c.success,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.surface, width: 1.1),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    peerName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: peerColor,
                    ),
                  ),
                ),
              ] else ...[
                Icon(
                  Icons.smartphone_outlined,
                  size: 15,
                  color: c.textMuted,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'All Mesh',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: c.textMuted,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MultiTagSelectorPanel extends StatelessWidget {
  final List<MeshTagItem> tags;
  final List<String> selectedTags;
  final ValueChanged<String> onToggleTag;
  final VoidCallback onClear;
  final VoidCallback? onCreateCustomTag;

  const _MultiTagSelectorPanel({
    required this.tags,
    required this.selectedTags,
    required this.onToggleTag,
    required this.onClear,
    this.onCreateCustomTag,
  });

  bool _isSelected(String name) =>
      selectedTags.any((e) => e.toLowerCase() == name.toLowerCase());

  Widget _buildTagChip(
    BuildContext context,
    OfflineSosColors c,
    MeshTagItem tag,
  ) {
    final tCol = c.readableTagColor(tag.color);
    final sel = _isSelected(tag.name);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => onToggleTag(tag.name),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: c.solidTint(tCol, sel ? 0.22 : 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: sel ? tCol : c.solidBorder(tCol, 0.35),
            width: sel ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tag.icon, size: 13, color: tCol),
            const SizedBox(width: 4),
            Text(
              tag.name,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: tCol,
              ),
            ),
            if (sel) ...[
              const SizedBox(width: 4),
              Icon(Icons.check_rounded, size: 13, color: tCol),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final builtInTags = tags.where((t) => !t.isCustom).toList();
    final customTags = tags.where((t) => t.isCustom).toList();

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: c.surfaceSecondary,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Select multiple tags · Display only (stays in Chat)',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: c.textMuted,
                  ),
                ),
              ),
              if (selectedTags.isNotEmpty)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onClear,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Text(
                      'Clear',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: c.info,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (builtInTags.isNotEmpty) ...[
            const SizedBox(height: 9),
            Text(
              'BUILT-IN TAGS',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: c.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: builtInTags
                  .map((tag) => _buildTagChip(context, c, tag))
                  .toList(),
            ),
          ],
          const SizedBox(height: 11),
          Row(
            children: [
              Text(
                'CUSTOM TAGS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: c.textMuted,
                ),
              ),
              const Spacer(),
              if (onCreateCustomTag != null)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onCreateCustomTag,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: c.solidTint(c.accent, 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: c.solidBorder(c.accent, 0.42)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 12, color: c.accent),
                        const SizedBox(width: 3),
                        Text(
                          'New',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: c.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (customTags.isEmpty)
            Text(
              'No custom tags yet',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: c.textMuted,
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: customTags
                  .map((tag) => _buildTagChip(context, c, tag))
                  .toList(),
            ),
        ],
      ),
    );
  }
}
