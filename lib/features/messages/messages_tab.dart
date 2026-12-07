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
  })?
  onSendDirectChat;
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
  String _searchQuery = '';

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
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final c = OfflineSosTheme.colorsOf(ctx);
        final peers = widget.connectedPeers.entries.toList();
        final allMeshSelected = widget.selectedTargetPeerId == null;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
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
                icon: Icons.cell_tower_rounded,
                title: 'All Mesh Peers',
                subtitle: 'Public broadcast across nearby nodes',
                selected: allMeshSelected,
                online: true,
                onTap: () {
                  widget.onSelectDirectPeer?.call(null);
                  setState(() => _filterPeerThread = false);
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 12),
              Text(
                'CONNECTED DEVICES',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: c.textMuted,
                ),
              ),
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
                        Icons.sensors_off_rounded,
                        size: 26,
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
              else
                ...peers.map((entry) {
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
    );
  }

  Future<void> _submitDirectChat() async {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty || _sendingChat || widget.onSendDirectChat == null) {
      return;
    }
    setState(() => _sendingChat = true);
    try {
      await widget.onSendDirectChat!(
        text,
        peerId: widget.selectedTargetPeerId,
        attachLocation: _attachLocation,
      );
      _chatCtrl.clear();
    } finally {
      if (mounted) setState(() => _sendingChat = false);
    }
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
          !widget.selectedFilterTags.contains(m.category)) {
        return false;
      }
      if (query.isNotEmpty) {
        final matches =
            m.text.toLowerCase().contains(query) ||
            m.senderNode.toLowerCase().contains(query) ||
            m.category.toLowerCase().contains(query);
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
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _RecipientDeviceButton(
                        icon: Icons.wifi_tethering_rounded,
                        label: 'All Mesh',
                        accentColor: c.info,
                        selected: selectedPeerName == null,
                        onTap: () {
                          widget.onSelectDirectPeer?.call(null);
                          setState(() => _filterPeerThread = false);
                        },
                      ),
                      for (final peer in widget.connectedPeers.entries) ...[
                        const SizedBox(width: 10),
                        _RecipientDeviceButton(
                          icon: Icons.smartphone_rounded,
                          label: peer.value,
                          subLabel: 'Direct',
                          accentColor: MeshSenderColorCatalog.forSender(
                            peer.value,
                          ).accent,
                          onlineDot: true,
                          selected: widget.selectedTargetPeerId == peer.key,
                          onTap: () {
                            final already =
                                widget.selectedTargetPeerId == peer.key;
                            widget.onSelectDirectPeer?.call(
                              already ? null : peer.key,
                            );
                            if (already) {
                              setState(() => _filterPeerThread = false);
                            }
                          },
                        ),
                      ],
                      const SizedBox(width: 10),
                      _InlineActionLabel(
                        key: const ValueKey<String>(
                          'direct_chat_target_button',
                        ),
                        icon: Icons.devices_rounded,
                        trailingIcon: Icons.expand_more_rounded,
                        label: 'Devices (${widget.connectedPeers.length})',
                        color: selectedPeerName == null
                            ? c.textSecondary
                            : selectedPeerColor,
                        highlighted: false,
                        onTap: () => _openDeviceSelectorSheet(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      selectedPeerName == null
                          ? Icons.public_rounded
                          : Icons.lock_rounded,
                      size: 13.5,
                      color: selectedPeerName == null
                          ? c.info
                          : selectedPeerColor,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        selectedPeerName == null
                            ? 'Broadcast · All Mesh'
                            : 'Private · $selectedPeerName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11 * s,
                          fontWeight: FontWeight.w700,
                          color: selectedPeerName == null
                              ? c.info
                              : selectedPeerColor,
                        ),
                      ),
                    ),
                    if (selectedPeerName != null) ...[
                      _InlineActionLabel(
                        icon: _filterPeerThread
                            ? Icons.filter_alt_rounded
                            : Icons.filter_alt_outlined,
                        label: 'Thread',
                        color: _filterPeerThread
                            ? selectedPeerColor
                            : c.textSecondary,
                        highlighted: _filterPeerThread,
                        onTap: () => setState(
                          () => _filterPeerThread = !_filterPeerThread,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Semantics(
                      label: _attachLocation
                          ? 'GPS attached (tap to disable)'
                          : 'Attach GPS coordinates',
                      button: true,
                      child: _InlineActionLabel(
                        icon: _attachLocation
                            ? Icons.location_on_rounded
                            : Icons.add_location_alt_outlined,
                        label: _attachLocation ? 'GPS On' : 'GPS',
                        color: _attachLocation ? c.success : c.textSecondary,
                        highlighted: _attachLocation,
                        onTap: () => setState(
                          () => _attachLocation = !_attachLocation,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 3, 5, 3),
                  decoration: BoxDecoration(
                    color: c.surfaceSecondary,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: selectedPeerName == null
                          ? c.borderSubtle
                          : selectedPeerColor,
                      width: selectedPeerName == null ? 1 : 1.4,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10, right: 8),
                        child: Icon(
                          selectedPeerName == null
                              ? Icons.chat_bubble_outline_rounded
                              : Icons.smartphone_rounded,
                          size: 18,
                          color: selectedPeerName == null
                              ? c.textMuted
                              : selectedPeerColor,
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _chatCtrl,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _submitDirectChat(),
                          decoration: InputDecoration(
                            hintText: selectedPeerName == null
                                ? 'Broadcast message to mesh…'
                                : 'Message $selectedPeerName privately…',
                            hintStyle: TextStyle(
                              fontSize: 13.5 * s,
                              color: c.textMuted,
                            ),
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Material(
                        color: selectedPeerName == null
                            ? selfAccent
                            : selectedPeerColor,
                        borderRadius: BorderRadius.circular(22),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _sendingChat ? null : _submitDirectChat,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 9,
                            ),
                            child: _sendingChat
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        selectedPeerName == null
                                            ? Icons.send_rounded
                                            : Icons.lock_outline_rounded,
                                        color: Colors.white,
                                        size: 15,
                                      ),
                                      const SizedBox(width: 5),
                                      const Text(
                                        'Send',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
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
  final String subtitle;
  final bool selected;
  final bool online;
  final VoidCallback onTap;

  const _DeviceTargetTile({
    required this.avatarColor,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.online,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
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
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : c.textSecondary,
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

class _RecipientDeviceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subLabel;
  final Color accentColor;
  final bool onlineDot;
  final bool selected;
  final VoidCallback onTap;

  const _RecipientDeviceButton({
    required this.icon,
    required this.label,
    this.subLabel,
    required this.accentColor,
    this.onlineDot = false,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: selected
                        ? accentColor
                        : c.solidTint(accentColor, 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 15,
                    color: selected ? Colors.white : accentColor,
                  ),
                ),
                if (onlineDot)
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: c.success,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.scaffold, width: 1.4),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 7),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 112),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? accentColor : c.textPrimary,
                    ),
                  ),
                ),
                if (subLabel != null && selected)
                  Text(
                    subLabel!,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineActionLabel extends StatelessWidget {
  final IconData icon;
  final IconData? trailingIcon;
  final String label;
  final Color color;
  final bool highlighted;
  final VoidCallback onTap;

  const _InlineActionLabel({
    super.key,
    required this.icon,
    this.trailingIcon,
    required this.label,
    required this.color,
    required this.highlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: highlighted ? 8 : 4,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: highlighted ? c.solidTint(color, 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 1),
              Icon(trailingIcon, size: 14, color: color),
            ],
          ],
        ),
      ),
    );
  }
}
