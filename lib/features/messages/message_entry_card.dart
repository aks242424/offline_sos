import 'package:material_ui/material_ui.dart';

import '../../core/models/sos_message.dart';
import '../../core/models/tag_models.dart';
import '../../core/ui/feed_theme_presets.dart';
import '../../core/ui/futuristic_widgets.dart';
import '../../core/ui/mesh_theme.dart';

/// Message card colored distinctly by sender (Self vs deterministic remote device)
/// while labeling the packet category using the tag's own color, icon, and name.
class MessageEntryCard extends StatelessWidget {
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

  final SosMessage item;
  final MeshTagItem tag;
  final double scale;
  final bool isDark;
  final bool isOutgoing;
  final bool isUnread;
  final bool selected;
  final bool allowArchiveSelection;
  final bool showMessageSelection;
  final bool selectionModeActive;
  final int repeatCount;
  final int autoDeleteDays;
  final ValueChanged<bool?>? onSelectChanged;
  final VoidCallback? onMarkRead;
  final VoidCallback? onArchive;
  final VoidCallback? onUnarchive;
  final VoidCallback? onDeletePermanent;
  final VoidCallback? onCopyGps;
  final VoidCallback? onReply;

  const MessageEntryCard({
    super.key,
    required this.item,
    required this.tag,
    required this.scale,
    required this.isDark,
    required this.isOutgoing,
    this.isUnread = false,
    required this.selected,
    required this.allowArchiveSelection,
    required this.showMessageSelection,
    required this.selectionModeActive,
    required this.repeatCount,
    required this.autoDeleteDays,
    required this.onSelectChanged,
    this.onMarkRead,
    required this.onArchive,
    required this.onUnarchive,
    required this.onDeletePermanent,
    required this.onCopyGps,
    required this.onReply,
  });

  String _formatClock(DateTime dt) {
    final l = dt.toLocal();
    return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }

  String _formatFullStamp(DateTime dt) {
    final l = dt.toLocal();
    final day = l.day.toString().padLeft(2, '0');
    final mon = _months[l.month - 1];
    return '$day $mon · ${_formatClock(dt)}';
  }

  String _expiryLabel() {
    final expiresAt = item.parsedTime.add(Duration(days: autoDeleteDays));
    final diff = expiresAt.difference(DateTime.now());
    if (diff.inHours <= 0) return 'Expires today';
    if (diff.inDays < 1) return 'Expires in ${diff.inHours}h';
    return 'Expires in ${diff.inDays}d';
  }

  static final RegExp _inlineGpsPattern = RegExp(
    r'\s*\[GPS\s+([-+]?\d+(?:\.\d+)?),\s*([-+]?\d+(?:\.\d+)?)\]',
    caseSensitive: false,
  );

  ({String body, double? lat, double? lng}) _extractBodyAndGps() {
    final match = _inlineGpsPattern.firstMatch(item.text);
    final cleanedBody = item.text.replaceAll(_inlineGpsPattern, '').trim();
    double? lat = item.lat;
    double? lng = item.lng;
    if ((lat == null || lng == null) && match != null) {
      lat ??= double.tryParse(match.group(1) ?? '');
      lng ??= double.tryParse(match.group(2) ?? '');
    }
    return (
      body: cleanedBody.isEmpty ? item.text : cleanedBody,
      lat: lat,
      lng: lng,
    );
  }

  String _resolvedStatus() {
    final raw = item.deliveryStatus.trim();
    if (!isOutgoing &&
        (raw.isEmpty ||
            raw.contains('Broadcasting') ||
            raw.contains('Sending Direct') ||
            raw.startsWith('Queued'))) {
      return item.hopCount > 0 ? 'Relayed · H${item.hopCount}' : 'Received';
    }
    return raw.isEmpty ? (isOutgoing ? 'Sent' : 'Received') : raw;
  }

  bool _isPendingStatus(String status) {
    final lower = status.toLowerCase();
    return lower.contains('pending') ||
        lower.contains('queue') ||
        lower.contains('offline') ||
        lower.contains('failed');
  }

  void _openDetailSheet(BuildContext context) {
    onMarkRead?.call();
    final c = OfflineSosTheme.colorsOf(context);
    final senderStyle = isOutgoing
        ? MeshSenderColorCatalog.selfStyle
        : MeshSenderColorCatalog.forSender(item.senderNode);
    final tagColor = c.readableTagColor(tag.color);
    final status = _resolvedStatus();
    final isPending = _isPendingStatus(status);
    final parsed = _extractBodyAndGps();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final sc = OfflineSosTheme.colorsOf(ctx);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    CyberIconBadge(
                      icon: tag.icon,
                      color: tagColor,
                      size: 40,
                      iconSize: 19,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isOutgoing
                                ? (item.isDirect
                                      ? 'You → ${item.targetNode ?? 'Peer'}'
                                      : 'You · ${tag.name}')
                                : '${item.senderNode} · ${tag.name}',
                            style: TextStyle(
                              fontSize: 15.5 * scale,
                              fontWeight: FontWeight.w800,
                              color: sc.textPrimary,
                            ),
                          ),
                          Text(
                            _formatFullStamp(item.parsedTime),
                            style: TextStyle(
                              fontSize: 11.5 * scale,
                              color: sc.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    CyberStatusPill(
                      label: status.toUpperCase(),
                      color: isPending ? sc.warning : sc.success,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: sc.surfaceSecondary,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: sc.border),
                  ),
                  child: Text(
                    parsed.body,
                    style: TextStyle(
                      fontSize: 14.5 * scale,
                      height: 1.4,
                      color: sc.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    CyberStatusPill(
                      icon: tag.icon,
                      label: tag.name,
                      color: tagColor,
                    ),
                    CyberStatusPill(
                      icon: Icons.devices_rounded,
                      label: isOutgoing ? 'You' : item.senderNode,
                      color: senderStyle.accent,
                    ),
                    if (item.hopCount > 0)
                      CyberStatusPill(
                        icon: Icons.repeat_rounded,
                        label: '${item.hopCount} hop relay',
                        color: sc.success,
                      ),
                    if (parsed.lat != null && parsed.lng != null)
                      CyberStatusPill(
                        icon: Icons.location_on_rounded,
                        label:
                            '${parsed.lat!.toStringAsFixed(5)}, ${parsed.lng!.toStringAsFixed(5)}',
                        color: sc.info,
                      ),
                    if (item.isArchived)
                      CyberStatusPill(
                        icon: Icons.timer_outlined,
                        label: _expiryLabel(),
                        color: sc.warning,
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (onCopyGps != null)
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          onCopyGps!();
                        },
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        label: const Text('Copy GPS'),
                      ),
                    if (onReply != null)
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          onReply!();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: senderStyle.accent,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.reply_rounded, size: 17),
                        label: const Text('Reply'),
                      ),
                    if (!item.isArchived && onArchive != null)
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          onArchive!();
                        },
                        icon: const Icon(Icons.archive_outlined, size: 17),
                        label: const Text('Archive'),
                      ),
                    if (item.isArchived && onUnarchive != null)
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          onUnarchive!();
                        },
                        icon: const Icon(Icons.unarchive_outlined, size: 17),
                        label: const Text('Restore'),
                      ),
                    if (onDeletePermanent != null)
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          onDeletePermanent!();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: sc.danger,
                        ),
                        icon: const Icon(Icons.delete_forever_rounded, size: 17),
                        label: const Text('Delete'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final senderStyle = isOutgoing
        ? MeshSenderColorCatalog.selfStyle
        : MeshSenderColorCatalog.forSender(item.senderNode);
    final senderAccent = senderStyle.accent;
    final cardBg = senderStyle.fillFor(isDark);
    final tagColor = c.readableTagColor(tag.color);

    final status = _resolvedStatus();
    final isPending = _isPendingStatus(status);
    final parsed = _extractBodyAndGps();
    final hasCoords = parsed.lat != null && parsed.lng != null;
    final showGpsChip = hasCoords || item.includesLocation;
    final showCheckbox = allowArchiveSelection || showMessageSelection;
    final senderInitial = item.senderNode.trim().isEmpty
        ? '?'
        : item.senderNode.trim()[0].toUpperCase();

    final bubbleRadius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(isOutgoing ? 18 : 5),
      bottomRight: Radius.circular(isOutgoing ? 5 : 18),
    );

    final borderCol = selected
        ? c.info
        : (isUnread
              ? senderAccent
              : c.solidBorder(senderAccent, isDark ? 0.32 : 0.26));

    final bubbleWidget = Align(
      alignment: isOutgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.86,
        ),
        child: GestureDetector(
          onLongPress: showCheckbox
              ? () => onSelectChanged?.call(!selected)
              : null,
          onTap: selectionModeActive
              ? () => onSelectChanged?.call(!selected)
              : () => _openDetailSheet(context),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 10),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: bubbleRadius,
              border: Border.all(
                color: borderCol,
                width: (selected || isUnread) ? 1.5 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showCheckbox)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: Checkbox(
                            value: selected,
                            onChanged: onSelectChanged,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                    if (!isOutgoing) ...[
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: senderAccent,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          senderInitial,
                          style: TextStyle(
                            fontSize: 10.5 * scale,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                    ],
                    Flexible(
                      child: Text(
                        isOutgoing
                            ? (item.isDirect && item.targetNode != null
                                  ? 'You → ${item.targetNode}'
                                  : 'You')
                            : item.senderNode,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5 * scale,
                          fontWeight: FontWeight.w800,
                          color: senderAccent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: c.solidTint(tagColor, 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: c.solidBorder(tagColor, 0.42),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(tag.icon, size: 11, color: tagColor),
                          const SizedBox(width: 4),
                          Text(
                            tag.name,
                            style: TextStyle(
                              fontSize: 10 * scale,
                              fontWeight: FontWeight.w800,
                              color: tagColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (item.isDirect) ...[
                      const SizedBox(width: 5),
                      Icon(
                        Icons.lock_person_outlined,
                        size: 13,
                        color: senderAccent,
                      ),
                    ],
                    if (isUnread) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: senderAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                    if (repeatCount > 1) ...[
                      const SizedBox(width: 6),
                      Text(
                        'x$repeatCount',
                        style: TextStyle(
                          color: senderAccent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  parsed.body,
                  style: TextStyle(
                    fontSize: 14 * scale,
                    height: 1.4,
                    color: c.textPrimary,
                    fontWeight: item.isAlertItem
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPending
                              ? Icons.schedule_rounded
                              : Icons.done_all_rounded,
                          size: 13,
                          color: isPending ? c.warning : c.success,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5 * scale,
                            fontWeight: FontWeight.w700,
                            color: isPending ? c.warning : c.success,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _formatClock(item.parsedTime),
                      style: TextStyle(
                        fontSize: 10.5 * scale,
                        color: c.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (showGpsChip)
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: onCopyGps,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on_rounded,
                              size: 12.5,
                              color: c.info,
                            ),
                            if (hasCoords) ...[
                              const SizedBox(width: 2),
                              Text(
                                '${parsed.lat!.toStringAsFixed(4)}, ${parsed.lng!.toStringAsFixed(4)}',
                                style: TextStyle(
                                  fontSize: 10.2 * scale,
                                  fontWeight: FontWeight.w700,
                                  color: c.info,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (allowArchiveSelection && onUnarchive != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: bubbleWidget,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey<String>('msg_dismiss_${item.messageId}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: c.solidTint(c.warning, 0.2),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(Icons.archive_rounded, color: c.warning),
        ),
        confirmDismiss: (_) async {
          onArchive?.call();
          return false;
        },
        child: bubbleWidget,
      ),
    );
  }
}
