import 'package:material_ui/material_ui.dart';

import '../../core/models/sos_message.dart';
import '../../core/ui/feed_theme_presets.dart';
import '../../core/ui/futuristic_widgets.dart';
import '../../core/ui/mesh_theme.dart';

/// Real-time mesh network diagnostics showing live topology, linked devices,
/// concise packet stats, and recent runtime events.
class MeshDiagnosticsScreen extends StatelessWidget {
  final String localNodeName;
  final String fallbackNodeId;
  final String deviceModel;
  final bool meshActive;
  final String? diagnosticHint;
  final Map<String, String> connectedPeers;
  final int discoveredCount;
  final List<SosMessage> allMessages;
  final int duplicatesDropped;
  final int storageBytes;
  final bool backgroundModeEnabled;
  final bool bluetoothOn;
  final bool locationOn;
  final bool hasLocationFix;
  final List<String> diagnosticEvents;
  final Future<void> Function() onRestartMesh;
  final Future<List<String>?> Function() onClearEvents;

  const MeshDiagnosticsScreen({
    super.key,
    required this.localNodeName,
    required this.fallbackNodeId,
    required this.deviceModel,
    required this.meshActive,
    required this.diagnosticHint,
    required this.connectedPeers,
    required this.discoveredCount,
    required this.allMessages,
    required this.duplicatesDropped,
    required this.storageBytes,
    required this.backgroundModeEnabled,
    required this.bluetoothOn,
    required this.locationOn,
    required this.hasLocationFix,
    required this.diagnosticEvents,
    required this.onRestartMesh,
    required this.onClearEvents,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final peerNames = connectedPeers.values.toList();
    final sentCount = allMessages
        .where((m) => m.senderNode == localNodeName)
        .length;
    final receivedCount = allMessages.length - sentCount;
    final pendingCount = allMessages
        .where((m) => m.deliveryStatus.toLowerCase().contains('pending'))
        .length;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 6,
        title: const Text(
          'Mesh Diagnostics',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              tooltip: 'Rescan Mesh',
              onPressed: () {
                onRestartMesh();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Mesh scan restarted')),
                );
              },
              icon: const Icon(Icons.refresh_rounded, size: 20),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: meshActive
                    ? (peerNames.isNotEmpty
                          ? c.solidBorder(c.success, 0.42)
                          : c.border)
                    : c.solidBorder(c.warning, 0.42),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.hub_outlined,
                      size: 20,
                      color: meshActive ? c.info : c.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Live Mesh Topology',
                        style: TextStyle(
                          fontSize: 15,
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
                          meshActive
                              ? (peerNames.isNotEmpty ? c.success : c.info)
                              : c.warning,
                          0.14,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        meshActive
                            ? (peerNames.isEmpty
                                  ? 'Scanning'
                                  : '${peerNames.length} Connected')
                            : 'Offline',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: meshActive
                              ? (peerNames.isNotEmpty ? c.success : c.info)
                              : c.warning,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                MeshTopologyCanvas(
                  localNodeName: localNodeName,
                  meshActive: meshActive,
                  connectedPeerNames: peerNames,
                  discoveredCount: discoveredCount,
                  height: 205,
                ),
                if (diagnosticHint != null && diagnosticHint!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: c.solidTint(c.warning, 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.solidBorder(c.warning, 0.4)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: c.warning,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            diagnosticHint!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: c.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),
          const CyberSectionHeader(title: 'CONNECTED NODES'),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.border),
            ),
            child: connectedPeers.isEmpty
                ? Row(
                    children: [
                      Icon(Icons.devices_rounded, size: 20, color: c.textMuted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          meshActive ? 'Searching for nearby devices…' : 'Scanner paused until radio permissions are enabled.',
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      for (int i = 0; i < connectedPeers.length; i++) ...[
                        _ConnectedPeerRow(
                          name: connectedPeers.values.elementAt(i),
                          onSuccessColor: c.success,
                        ),
                        if (i < connectedPeers.length - 1)
                          Divider(height: 16, color: c.borderSubtle),
                      ],
                    ],
                  ),
          ),

          const SizedBox(height: 18),
          const CyberSectionHeader(title: 'MESSAGE COUNTS'),
          Row(
            children: [
              Expanded(
                child: _DiagMetricBox(
                  icon: Icons.north_east_rounded,
                  label: 'Sent',
                  value: '$sentCount',
                  color: c.accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DiagMetricBox(
                  icon: Icons.south_west_rounded,
                  label: 'Received',
                  value: '$receivedCount',
                  color: c.info,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DiagMetricBox(
                  icon: Icons.schedule_rounded,
                  label: 'Queued',
                  value: '$pendingCount',
                  color: c.warning,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DiagMetricBox(
                  icon: Icons.inventory_2_outlined,
                  label: 'Total',
                  value: '${allMessages.length}',
                  color: c.success,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),
          _CollapsibleRecentEventsSection(
            events: diagnosticEvents,
            onClearEvents: onClearEvents,
          ),
        ],
      ),
    );
  }
}

class _CollapsibleRecentEventsSection extends StatefulWidget {
  final List<String> events;
  final Future<List<String>?> Function() onClearEvents;

  const _CollapsibleRecentEventsSection({
    required this.events,
    required this.onClearEvents,
  });

  @override
  State<_CollapsibleRecentEventsSection> createState() =>
      _CollapsibleRecentEventsSectionState();
}

class _CollapsibleRecentEventsSectionState
    extends State<_CollapsibleRecentEventsSection> {
  bool _expanded = false;
  late List<String> _events;

  @override
  void initState() {
    super.initState();
    _events = List<String>.from(widget.events);
  }

  @override
  void didUpdateWidget(covariant _CollapsibleRecentEventsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.events != oldWidget.events) {
      _events = List<String>.from(widget.events);
    }
  }

  Future<void> _clearEvents() async {
    final events = await widget.onClearEvents();
    if (events == null || !mounted) return;
    setState(() => _events = events);
  }

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final recent = _events.take(10).toList();

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: const ValueKey<String>('diagnostics_recent_events_toggle'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Icon(Icons.history_rounded, size: 18, color: c.info),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Recent Events',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    key: const ValueKey<String>('diagnostics_clear_all_events'),
                    onPressed: _events.isEmpty ? null : _clearEvents,
                    icon: const Icon(Icons.delete_sweep_outlined, size: 15),
                    label: const Text('Clear all'),
                    style: TextButton.styleFrom(
                      foregroundColor: c.danger,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    key: const ValueKey<String>('diagnostics_event_count'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: c.surfaceSecondary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_events.length}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: c.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: c.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            Divider(height: 1, color: c.borderSubtle),
            Padding(
              padding: const EdgeInsets.all(14),
              child: recent.isEmpty
                  ? Text(
                      'No recent events.',
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int i = 0; i < recent.length; i++) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: c.info,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    recent[i],
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (i < recent.length - 1)
                            Divider(height: 6, color: c.borderSubtle),
                        ],
                      ],
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ConnectedPeerRow extends StatelessWidget {
  final String name;
  final Color onSuccessColor;

  const _ConnectedPeerRow({required this.name, required this.onSuccessColor});

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final style = MeshSenderColorCatalog.forSender(name);
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: style.accent,
            shape: BoxShape.circle,
          ),
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: c.solidTint(onSuccessColor, 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: onSuccessColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                'Connected',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: onSuccessColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DiagMetricBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _DiagMetricBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: c.textPrimary,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: c.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
