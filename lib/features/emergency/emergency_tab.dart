import 'package:material_ui/material_ui.dart';

import '../../core/models/tag_models.dart';

class EmergencyTabView extends StatelessWidget {
  final double scale;
  final double bottomInset;
  final MeshTagItem activeTag;
  final List<MeshTagItem> tiles;
  final String selectedTagName;
  final String? selectedTargetPeerId;
  final Map<String, String> connectedPeers;
  final bool meshActive;
  final bool sending;
  final String? lastSendTimeLabel;
  final TextEditingController messageController;
  final ValueChanged<String> onSelectTag;
  final ValueChanged<int> onOpenSlotPicker;
  final VoidCallback onOpenDirectDeviceMenu;
  final VoidCallback onClearDirectTarget;
  final void Function({
    required bool attachLocation,
    required bool forceMeshBroadcast,
  })
  onSend;

  const EmergencyTabView({
    super.key,
    required this.scale,
    required this.bottomInset,
    required this.activeTag,
    required this.tiles,
    required this.selectedTagName,
    required this.selectedTargetPeerId,
    required this.connectedPeers,
    required this.meshActive,
    required this.sending,
    required this.lastSendTimeLabel,
    required this.messageController,
    required this.onSelectTag,
    required this.onOpenSlotPicker,
    required this.onOpenDirectDeviceMenu,
    required this.onClearDirectTarget,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final isDirectSelected = selectedTargetPeerId != null;
    final directPeerName = isDirectSelected
        ? (connectedPeers[selectedTargetPeerId] ?? 'Connected Peer')
        : 'None (Mesh)';

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(12, 4, 12, 10 + bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Column(
              children: [
                GestureDetector(
                  onTap: sending
                      ? null
                      : () => onSend(
                          attachLocation:
                              activeTag.isLocation || activeTag.name == 'SOS',
                          forceMeshBroadcast: true,
                        ),
                  child: Container(
                    width: 148,
                    height: 148,
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: activeTag.color.withAlpha(24),
                      border: Border.all(
                        color: activeTag.color.withAlpha(155),
                        width: 2.5,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            activeTag.color,
                            activeTag.color.withAlpha(200),
                            const Color(0xFF1A0709),
                          ],
                          stops: const [0.0, 0.65, 1.0],
                        ),
                        border: Border.all(
                          color: activeTag.color.withAlpha(220),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: activeTag.color.withAlpha(115),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: sending
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Sending...',
                                    style: TextStyle(
                                      fontSize: 11.5 * scale,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    activeTag.icon,
                                    size: 21,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    activeTag.name,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 19 * scale,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Broadcast Mesh',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 10.5 * scale,
                                      color: Colors.white.withAlpha(225),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
                if (lastSendTimeLabel != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    lastSendTimeLabel!,
                    style: TextStyle(
                      fontSize: 11.5 * scale,
                      color: const Color(0xFF38BDF8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF101624),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: meshActive
                          ? const Color(0xFF30D158)
                          : Colors.amber,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '${connectedPeers.length} Connected',
                    style: TextStyle(
                      fontSize: 12.5 * scale,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(width: 1, height: 14, color: Colors.white24),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.wifi_off_rounded,
                    size: 14,
                    color: Color(0xFFFF453A),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Offline Mode',
                    style: TextStyle(
                      fontSize: 12.5 * scale,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: tiles.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 1.45,
            ),
            itemBuilder: (_, idx) {
              final tag = tiles[idx];
              final selected = selectedTagName == tag.name;
              final editableSlotIdx = idx >= 2 ? idx - 2 : -1;

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onSelectTag(tag.name),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? tag.color.withAlpha(32)
                        : const Color(0xFF0E131F),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? tag.color : Colors.white12,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(tag.icon, size: 19, color: tag.color),
                            const SizedBox(height: 2),
                            Text(
                              tag.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5 * scale,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              tag.defaultValue != null &&
                                      tag.defaultValue!.isNotEmpty
                                  ? tag.defaultValue!
                                  : tag.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10 * scale,
                                color: tag.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (editableSlotIdx >= 0)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => onOpenSlotPicker(editableSlotIdx),
                            child: const Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(
                                Icons.swap_horiz_rounded,
                                size: 14,
                                color: Colors.white54,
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
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onOpenDirectDeviceMenu,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                gradient: isDirectSelected
                    ? const LinearGradient(
                        colors: [Color(0xFF142B4D), Color(0xFF0B172B)],
                      )
                    : const LinearGradient(
                        colors: [Color(0xFF121A2E), Color(0xFF0C111E)],
                      ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDirectSelected
                      ? const Color(0xFF38BDF8)
                      : Colors.white12,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: isDirectSelected
                          ? const Color(0xFF0284C7).withAlpha(65)
                          : const Color(0xFF1A2338),
                    ),
                    child: Icon(
                      Icons.smartphone_rounded,
                      size: 20,
                      color: isDirectSelected
                          ? const Color(0xFF38BDF8)
                          : Colors.white70,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Direct Device',
                          style: TextStyle(
                            fontSize: 13.5 * scale,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          isDirectSelected
                              ? 'Target: $directPeerName'
                              : 'Tap to choose peer (${connectedPeers.length} available)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5 * scale,
                            color: isDirectSelected
                                ? const Color(0xFF38BDF8)
                                : Colors.white54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isDirectSelected) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: onClearDirectTarget,
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: Colors.white60,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: messageController,
                  minLines: 5,
                  maxLines: 7,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  style: TextStyle(fontSize: 14 * scale, height: 1.35),
                  decoration: InputDecoration(
                    hintText:
                        activeTag.defaultValue != null &&
                            activeTag.defaultValue!.isNotEmpty
                        ? 'Default "${activeTag.name}": ${activeTag.defaultValue} (add custom text...)'
                        : (activeTag.isMedical
                              ? 'Optional note with personal/medical details...'
                              : 'Write custom message or emergency details...'),
                    hintStyle: TextStyle(
                      fontSize: 13 * scale,
                      color: Colors.white38,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF06080E),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
                if (isDirectSelected) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            backgroundColor: const Color(0xFF0284C7),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: sending
                              ? null
                              : () => onSend(
                                  attachLocation: false,
                                  forceMeshBroadcast: false,
                                ),
                          icon: const Icon(Icons.send_rounded, size: 18),
                          label: Text(
                            'Send Direct',
                            style: TextStyle(
                              fontSize: 13 * scale,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: sending
                              ? null
                              : () => onSend(
                                  attachLocation: true,
                                  forceMeshBroadcast: false,
                                ),
                          icon: const Icon(Icons.location_on_rounded, size: 18),
                          label: Text(
                            'Send Location',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5 * scale,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
