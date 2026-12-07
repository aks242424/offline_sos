import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'feed_theme_presets.dart';
import 'mesh_theme.dart';

/// Reusable rounded command-center surface card adhering to 18-24dp corners,
/// subtle 1dp hairline borders, and restrained elevation shadows.
class CyberSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;
  final List<BoxShadow>? shadows;
  final VoidCallback? onTap;
  final bool elevated;

  const CyberSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.color,
    this.borderColor,
    this.shadows,
    this.onTap,
    this.elevated = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final fill = color ?? (elevated ? c.surfaceElevated : c.surface);
    final outline = borderColor ?? c.border;

    return Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: outline, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

/// Consistent circular/rounded square icon badge across every screen.
class CyberIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double radius;

  const CyberIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
    this.iconSize = 20,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.solidTint(color, 0.14),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.solidBorder(color, 0.32)),
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

/// Uppercase telemetry/status pill used for node states, radios, and counters.
class CyberStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final bool showDot;
  final VoidCallback? onTap;

  const CyberStatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.showDot = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.solidTint(color, 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.solidBorder(color, 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}

/// Section header label used consistently across command dashboard and settings.
class CyberSectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  final VoidCallback? onTrailingTap;

  const CyberSectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.onTrailingTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
                color: c.textMuted,
              ),
            ),
          ),
          if (trailing != null)
            GestureDetector(
              onTap: onTrailingTap,
              child: Text(
                trailing!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: onTrailingTap != null ? c.info : c.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact live mesh visualizer centered on the local node and its peers.
class MeshTopologyCanvas extends StatefulWidget {
  final String localNodeName;
  final bool meshActive;
  final List<String> connectedPeerNames;
  final int discoveredCount;
  final double height;
  final bool interactiveTap;

  const MeshTopologyCanvas({
    super.key,
    required this.localNodeName,
    required this.meshActive,
    required this.connectedPeerNames,
    required this.discoveredCount,
    this.height = 176,
    this.interactiveTap = false,
  });

  @override
  State<MeshTopologyCanvas> createState() => _MeshTopologyCanvasState();
}

class _MeshTopologyCanvasState extends State<MeshTopologyCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _radarCtrl;

  @override
  void initState() {
    super.initState();
    _radarCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.meshActive && !disableAnimations) {
      if (!_radarCtrl.isAnimating) _radarCtrl.repeat();
    } else {
      _radarCtrl.stop();
    }
  }

  @override
  void didUpdateWidget(covariant MeshTopologyCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    final disableAnimations = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.meshActive && !disableAnimations) {
      if (!_radarCtrl.isAnimating) _radarCtrl.repeat();
    } else {
      _radarCtrl.stop();
    }
  }

  @override
  void dispose() {
    _radarCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final peers = widget.connectedPeerNames;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _radarCtrl,
        builder: (context, _) {
          return CustomPaint(
            painter: _MeshTopologyPainter(
              colors: c,
              localNodeName: widget.localNodeName,
              meshActive: widget.meshActive,
              peerNames: peers,
              discoveredCount: widget.discoveredCount,
              sweepProgress: _radarCtrl.value,
            ),
          );
        },
      ),
    );
  }
}

class _MeshTopologyPainter extends CustomPainter {
  final OfflineSosColors colors;
  final String localNodeName;
  final bool meshActive;
  final List<String> peerNames;
  final int discoveredCount;
  final double sweepProgress;

  _MeshTopologyPainter({
    required this.colors,
    required this.localNodeName,
    required this.meshActive,
    required this.peerNames,
    required this.discoveredCount,
    required this.sweepProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = (math.min(size.width, size.height) / 2) - 28;
    if (maxRadius <= 12) return;

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final factor in [0.42, 0.72, 1.0]) {
      ringPaint.color = meshActive
          ? colors.info.withValues(alpha: factor == 1.0 ? 0.14 : 0.22)
          : colors.borderSubtle;
      canvas.drawCircle(center, maxRadius * factor, ringPaint);
    }

    if (meshActive) {
      final pulseRadius = maxRadius * (0.25 + (0.75 * sweepProgress));
      final pulseAlpha = (1.0 - sweepProgress).clamp(0.0, 1.0) * 0.36;
      canvas.drawCircle(
        center,
        pulseRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = (peerNames.isNotEmpty ? colors.success : colors.info)
              .withValues(alpha: pulseAlpha),
      );
    }

    final axisPaint = Paint()
      ..color = colors.borderSubtle
      ..strokeWidth = 0.8;
    canvas.drawLine(
      Offset(center.dx - maxRadius, center.dy),
      Offset(center.dx + maxRadius, center.dy),
      axisPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxRadius),
      Offset(center.dx, center.dy + maxRadius),
      axisPaint,
    );

    final visiblePeerCount = peerNames.length > 4 ? 3 : peerNames.length;
    final displayPeers = peerNames.take(visiblePeerCount).toList();
    final overflowCount = peerNames.length - visiblePeerCount;
    final topologyNodeCount =
        displayPeers.length + (overflowCount > 0 ? 1 : 0);
    final peerPositions = <Offset>[];
    final peerColors = _resolveDistinctPeerColors(displayPeers);
    for (int i = 0; i < topologyNodeCount; i++) {
      final double angle;
      if (peerNames.length == 2) {
        angle = math.pi * i;
      } else if (peerNames.length >= 3 && topologyNodeCount > 1) {
        angle =
            (-8 * math.pi / 9) +
            (7 * math.pi / 9) * i / (topologyNodeCount - 1);
      } else {
        angle = -math.pi / 2;
      }
      final orbit = peerNames.length <= 2
          ? maxRadius * 0.74
          : maxRadius * 0.80;
      peerPositions.add(
        Offset(
          center.dx + math.cos(angle) * orbit,
          center.dy + math.sin(angle) * orbit,
        ),
      );
    }

    for (int i = 0; i < displayPeers.length; i++) {
      final pos = peerPositions[i];
      final peerColor = peerColors[i];
      canvas.drawLine(
        center,
        pos,
        Paint()
          ..color = peerColor
          ..strokeWidth = 2.2,
      );

      canvas.drawCircle(
        pos,
        13,
        Paint()..color = Color.lerp(colors.surface, peerColor, 0.22)!,
      );
      canvas.drawCircle(
        pos,
        7.5,
        Paint()..color = colors.surfaceElevated,
      );
      canvas.drawCircle(
        pos,
        5.5,
        Paint()..color = peerColor,
      );

      if (displayPeers.length <= 2) {
        _drawChipLabel(
          canvas,
          displayPeers[i],
          displayPeers.length == 2
              ? Offset(pos.dx, center.dy - 22)
              : Offset(pos.dx, pos.dy + (pos.dy >= center.dy ? 21 : -22)),
          colors.textPrimary,
          colors.surfaceSecondary,
          peerColor,
        );
      }
    }

    if (overflowCount > 0) {
      final pos = peerPositions.last;
      canvas.drawLine(
        center,
        pos,
        Paint()
          ..color = colors.borderStrong
          ..strokeWidth = 2.2,
      );
      _drawChipLabel(
        canvas,
        overflowCount > 999 ? '+999+' : '+$overflowCount',
        pos,
        colors.textPrimary,
        colors.surfaceElevated,
        colors.borderStrong,
      );
    }

    final unlinkedDiscoveryCount = math.max(
      0,
      discoveredCount - peerNames.length,
    );
    if (meshActive && peerNames.isEmpty && unlinkedDiscoveryCount > 0) {
      final count = math.min(unlinkedDiscoveryCount, 4);
      for (int i = 0; i < count; i++) {
        final angle = (-math.pi / 4) + (2 * math.pi * i / count);
        final pos = Offset(
          center.dx + math.cos(angle) * (maxRadius * 0.72),
          center.dy + math.sin(angle) * (maxRadius * 0.72),
        );
        canvas.drawCircle(
          pos,
          6,
          Paint()..color = colors.warning,
        );
        canvas.drawLine(
          center,
          pos,
          Paint()
            ..color = colors.solidBorder(colors.warning, 0.4)
            ..strokeWidth = 1.2,
        );
      }
    }

    final hubColor = meshActive
        ? (peerNames.isNotEmpty ? colors.success : colors.info)
        : colors.textMuted;
    canvas.drawCircle(
      center,
      19,
      Paint()..color = colors.solidTint(hubColor, 0.18),
    );
    canvas.drawCircle(
      center,
      12,
      Paint()..color = colors.surfaceElevated,
    );
    canvas.drawCircle(
      center,
      12,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = hubColor,
    );
    canvas.drawCircle(
      center,
      5.5,
      Paint()..color = hubColor,
    );

    final trimmedLocal = localNodeName.trim().isEmpty
        ? 'THIS NODE'
        : (localNodeName.trim().length > 14
            ? '${localNodeName.trim().substring(0, 13)}…'
            : localNodeName.trim());
    _drawChipLabel(
      canvas,
      trimmedLocal,
      Offset(center.dx, center.dy + 25),
      colors.textPrimary,
      colors.surfaceElevated,
      colors.solidBorder(hubColor, 0.48),
    );
  }

  static const List<Color> _topologyPalette = [
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFF43F5E),
    Color(0xFF8B5CF6),
    Color(0xFFF97316),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
  ];

  List<Color> _resolveDistinctPeerColors(List<String> names) {
    final used = <int>{};
    final out = <Color>[];
    for (final name in names) {
      final preferred = MeshSenderColorCatalog.forSender(name).accent;
      var idx = _topologyPalette.indexWhere(
        (c) => c.toARGB32() == preferred.toARGB32(),
      );
      if (idx < 0) idx = 0;
      while (used.contains(idx) && used.length < _topologyPalette.length) {
        idx = (idx + 1) % _topologyPalette.length;
      }
      used.add(idx);
      out.add(_topologyPalette[idx]);
    }
    return out;
  }

  void _drawChipLabel(
    Canvas canvas,
    String text,
    Offset centerPos,
    Color textColor,
    Color bgColor,
    Color borderColor,
  ) {
    final trimmed = text.length > 14 ? '${text.substring(0, 13)}…' : text;
    final tp = TextPainter(
      text: TextSpan(
        text: trimmed,
        style: TextStyle(
          color: textColor,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final rect = Rect.fromCenter(
      center: centerPos,
      width: tp.width + 12,
      height: tp.height + 5,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    canvas.drawRRect(rrect, Paint()..color = bgColor);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = borderColor,
    );
    tp.paint(canvas, Offset(rect.left + 6, rect.top + 2.5));
  }

  @override
  bool shouldRepaint(covariant _MeshTopologyPainter oldDelegate) {
    if (oldDelegate.meshActive != meshActive ||
        oldDelegate.localNodeName != localNodeName ||
        oldDelegate.discoveredCount != discoveredCount ||
        oldDelegate.sweepProgress != sweepProgress ||
        oldDelegate.colors != colors ||
        oldDelegate.peerNames.length != peerNames.length) {
      return true;
    }
    for (int i = 0; i < peerNames.length; i++) {
      if (oldDelegate.peerNames[i] != peerNames[i]) return true;
    }
    return false;
  }
}
