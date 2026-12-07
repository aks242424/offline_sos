import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/models/tag_models.dart';
import '../../core/ui/futuristic_widgets.dart';
import '../../core/ui/mesh_theme.dart';

/// SOS broadcast page with live status indicators, tag-colored dial,
/// preset cards, and live mesh topology.
class EmergencyTabView extends StatefulWidget {
  final double scale;
  final double bottomInset;
  final String localNodeName;
  final MeshTagItem activeTag;
  final List<MeshTagItem> tiles;
  final String selectedTagName;
  final Map<String, String> connectedPeers;
  final int discoveredCount;
  final bool meshActive;
  final String? meshDiagnosticHint;
  final bool sending;
  final bool bluetoothAllowed;
  final bool locationAllowed;
  final ValueChanged<String> onSelectTag;
  final ValueChanged<int> onOpenSlotPicker;
  final VoidCallback? onRetryMesh;
  final VoidCallback? onOpenDiagnostics;
  final VoidCallback? onOpenPermissions;
  final VoidCallback? onOpenBluetoothSettings;
  final VoidCallback? onOpenLocationSettings;
  final VoidCallback onSend;

  const EmergencyTabView({
    super.key,
    required this.scale,
    required this.bottomInset,
    this.localNodeName = 'OfflineNode',
    required this.activeTag,
    required this.tiles,
    required this.selectedTagName,
    required this.connectedPeers,
    this.discoveredCount = 0,
    required this.meshActive,
    this.meshDiagnosticHint,
    required this.sending,
    this.bluetoothAllowed = false,
    this.locationAllowed = false,
    required this.onSelectTag,
    required this.onOpenSlotPicker,
    this.onRetryMesh,
    this.onOpenDiagnostics,
    this.onOpenPermissions,
    this.onOpenBluetoothSettings,
    this.onOpenLocationSettings,
    required this.onSend,
  });

  @override
  State<EmergencyTabView> createState() => _EmergencyTabViewState();
}

class _EmergencyTabViewState extends State<EmergencyTabView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  Timer? _armTimer;
  int _armSecondsLeft = 0;

  bool get _isArmed => _armSecondsLeft > 0;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulseAnimation();
  }

  @override
  void didUpdateWidget(covariant EmergencyTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulseAnimation();
  }

  void _syncPulseAnimation() {
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (disableAnimations) {
      _pulseCtrl.stop();
    } else if (!_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _armTimer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _handleSosDialTap() {
    if (widget.sending) return;
    if (_isArmed) {
      _cancelArming();
      widget.onSend();
      return;
    }

    setState(() => _armSecondsLeft = 2);
    _armTimer?.cancel();
    _armTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_armSecondsLeft <= 1) {
        timer.cancel();
        setState(() => _armSecondsLeft = 0);
        widget.onSend();
      } else {
        setState(() => _armSecondsLeft -= 1);
      }
    });
  }

  void _cancelArming() {
    _armTimer?.cancel();
    if (_armSecondsLeft != 0 && mounted) {
      setState(() => _armSecondsLeft = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final s = widget.scale;
    final tag = widget.activeTag;
    final dialColor = c.readableTagColor(tag.color);
    final peerCount = widget.connectedPeers.length;

    final meshModeColor = peerCount > 0
        ? c.success
        : (widget.meshActive ? const Color(0xFFF59E0B) : c.danger);
    final meshLabel = peerCount > 0
        ? 'Connected'
        : (widget.meshActive ? 'Scanning' : 'Offline');
    final meshStateLabel = peerCount > 0
        ? (peerCount == 1 ? '1 Peer' : '$peerCount Peers')
        : (widget.meshActive ? '0 Peers' : 'No Link');
    final bluetoothModeColor = widget.bluetoothAllowed
        ? c.info
        : const Color(0xFFFF7043);
    final locationModeColor = widget.locationAllowed
        ? const Color(0xFF9D6BFF)
        : const Color(0xFFF43F5E);

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth;
        final gridColumns = contentWidth >= 900 ? 4 : 3;
        final gridAspectRatio = contentWidth >= 900 ? 1.15 : 0.98;

        return ListView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, widget.bottomInset + 24),
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _StatusIndicatorBox(
                      key: const ValueKey<String>('status_tile_mesh'),
                      icon: peerCount > 0
                          ? Icons.hub_rounded
                          : (widget.meshActive
                                ? Icons.radar_rounded
                                : Icons.sensors_off_rounded),
                      label: meshLabel,
                      stateLabel: meshStateLabel,
                      emphasized: peerCount > 0,
                      modeColor: meshModeColor,
                      scale: s,
                      onTap: widget.onOpenDiagnostics,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatusIndicatorBox(
                      key: const ValueKey<String>('status_tile_bluetooth'),
                      icon: widget.bluetoothAllowed
                          ? Icons.bluetooth_connected_rounded
                          : Icons.bluetooth_disabled_rounded,
                      label: 'Bluetooth',
                      stateLabel: widget.bluetoothAllowed ? 'On' : 'Off',
                      emphasized: widget.bluetoothAllowed,
                      modeColor: bluetoothModeColor,
                      scale: s,
                      onTap:
                          widget.onOpenBluetoothSettings ??
                          widget.onOpenPermissions,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatusIndicatorBox(
                      key: const ValueKey<String>('status_tile_location'),
                      icon: widget.locationAllowed
                          ? Icons.location_on_rounded
                          : Icons.location_off_rounded,
                      label: 'Location',
                      stateLabel: widget.locationAllowed ? 'On' : 'Off',
                      emphasized: widget.locationAllowed,
                      modeColor: locationModeColor,
                      scale: s,
                      onTap:
                          widget.onOpenLocationSettings ??
                          widget.onOpenPermissions,
                    ),
                  ),
                ],
              ),
            ),

            if (widget.meshDiagnosticHint != null &&
                widget.meshDiagnosticHint!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.warning),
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
                        widget.meshDiagnosticHint!,
                        style: TextStyle(
                          fontSize: 11.5 * s,
                          fontWeight: FontWeight.w600,
                          color: c.warning,
                        ),
                      ),
                    ),
                    if (widget.onRetryMesh != null)
                      TextButton(
                        onPressed: widget.onRetryMesh,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Retry'),
                      ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 14),

            Center(
              child: SizedBox(
                width: contentWidth >= 760 ? 760 : contentWidth,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: c.solidBorder(
                        _isArmed ? c.warning : dialColor,
                        0.45,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      AnimatedBuilder(
                        animation: _pulseCtrl,
                        builder: (context, _) {
                          final pulse = _pulseCtrl.value;
                          final activeRingColor = _isArmed
                              ? c.warning
                              : dialColor;
                          return SizedBox(
                            width: 186,
                            height: 186,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 170 + (pulse * 12),
                                  height: 170 + (pulse * 12),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: c.solidBorder(
                                        activeRingColor,
                                        _isArmed ? 0.55 : (0.24 + pulse * 0.14),
                                      ),
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 152 + (pulse * 6),
                                  height: 152 + (pulse * 6),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: c.solidTint(
                                      activeRingColor,
                                      _isArmed ? 0.24 : 0.14,
                                    ),
                                  ),
                                ),
                                Material(
                                  color: _isArmed ? c.warning : dialColor,
                                  shape: const CircleBorder(),
                                  elevation: 0,
                                  child: InkWell(
                                    key: const ValueKey<String>(
                                      'sos_action_button',
                                    ),
                                    customBorder: const CircleBorder(),
                                    onTap: widget.sending
                                        ? null
                                        : _handleSosDialTap,
                                    child: SizedBox(
                                      width: 138,
                                      height: 138,
                                      child: widget.sending
                                          ? const Center(
                                              child: SizedBox(
                                                width: 30,
                                                height: 30,
                                                child:
                                                    CircularProgressIndicator(
                                                      color: Colors.white,
                                                      strokeWidth: 3,
                                                    ),
                                              ),
                                            )
                                          : Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  _isArmed
                                                      ? Icons.sensors_rounded
                                                      : tag.icon,
                                                  color: Colors.white,
                                                  size: 36,
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  _isArmed
                                                      ? 'ARMING $_armSecondsLeft'
                                                      : tag.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 18.5 * s,
                                                    fontWeight: FontWeight.w900,
                                                    letterSpacing: 0.4,
                                                  ),
                                                ),
                                                Text(
                                                  _isArmed
                                                      ? 'SEND NOW'
                                                      : (tag.sendAsAlert
                                                            ? 'ALERT'
                                                            : 'MESSAGE'),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.9),
                                                    fontSize: 10 * s,
                                                    fontWeight: FontWeight.w700,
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
                        },
                      ),
                      if (_isArmed) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _cancelArming,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: c.textPrimary,
                            side: BorderSide(color: c.borderStrong),
                          ),
                          icon: const Icon(Icons.close_rounded, size: 17),
                          label: const Text('Cancel Broadcast'),
                        ),
                      ] else if (tag.defaultValue != null &&
                          tag.defaultValue!.trim().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          tag.defaultValue!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12 * s,
                            color: c.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.tiles.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: gridColumns,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: gridAspectRatio,
              ),
              itemBuilder: (context, idx) {
                final item = widget.tiles[idx];
                final selected = item.name == widget.selectedTagName;
                final tagColor = c.readableTagColor(item.color);
                final editableSlot = idx >= 2;

                return Container(
                  decoration: BoxDecoration(
                    color: selected ? c.solidTint(tagColor, 0.16) : c.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected ? tagColor : c.border,
                      width: selected ? 1.8 : 1,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => widget.onSelectTag(item.name),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: c.solidTint(tagColor, 0.18),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(
                                    item.icon,
                                    size: 16,
                                    color: tagColor,
                                  ),
                                ),
                                if (editableSlot)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => widget.onOpenSlotPicker(idx),
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.swap_horiz_rounded,
                                        size: 16,
                                        color: c.textMuted,
                                      ),
                                    ),
                                  )
                                else if (selected)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 16,
                                    color: tagColor,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.bottomLeft,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontSize: 12 * s,
                                        fontWeight: FontWeight.w800,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      item.sendAsAlert ? 'Alert' : 'Chat',
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontSize: 10 * s,
                                        fontWeight: FontWeight.w700,
                                        color: tagColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: widget.meshActive && peerCount > 0
                      ? c.solidBorder(c.success, 0.45)
                      : c.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.hub_outlined,
                        size: 18,
                        color: widget.meshActive ? c.info : c.textMuted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Live Mesh Topology',
                          style: TextStyle(
                            fontSize: 13.5 * s,
                            fontWeight: FontWeight.w800,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: c.solidTint(
                            widget.meshActive
                                ? (peerCount > 0 ? c.success : c.info)
                                : c.textMuted,
                            0.15,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          widget.meshActive
                              ? (peerCount == 0
                                    ? 'Scanning'
                                    : '$peerCount Linked')
                              : 'Paused',
                          style: TextStyle(
                            fontSize: 10.5 * s,
                            fontWeight: FontWeight.w700,
                            color: widget.meshActive
                                ? (peerCount > 0 ? c.success : c.info)
                                : c.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  MeshTopologyCanvas(
                    localNodeName: widget.localNodeName,
                    meshActive: widget.meshActive,
                    connectedPeerNames: widget.connectedPeers.values.toList(),
                    discoveredCount: widget.discoveredCount,
                    height: 164,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatusIndicatorBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String stateLabel;
  final bool emphasized;
  final Color modeColor;
  final double scale;
  final VoidCallback? onTap;

  const _StatusIndicatorBox({
    super.key,
    required this.icon,
    required this.label,
    required this.stateLabel,
    required this.emphasized,
    required this.modeColor,
    required this.scale,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final accent = c.readableTagColor(modeColor);
    final fill = c.solidTint(accent, emphasized ? 0.14 : 0.11);
    final iconBg = c.solidTint(accent, emphasized ? 0.24 : 0.19);

    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent, width: emphasized ? 1.6 : 1.3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 17, color: accent),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11 * scale,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  stateLabel,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10 * scale,
                    fontWeight: FontWeight.w700,
                    color: accent,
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
