import 'package:material_ui/material_ui.dart';

import '../../core/models/tag_models.dart';

class SettingsTabView extends StatelessWidget {
  final double scale;
  final double bottomInset;
  final String notifMode;
  final bool backgroundModeEnabled;
  final double textScale;
  final List<MeshTagItem> allTags;
  final List<String> builtInTagNames;
  final bool Function(String tagName) isAlertTag;
  final ValueChanged<String> onChangeNotifMode;
  final ValueChanged<bool> onToggleBackgroundMode;
  final ValueChanged<double> onChangeTextScale;
  final void Function(String tagName, bool value) onSetTagAlertOverride;
  final ValueChanged<MeshTagItem> onEditTag;
  final ValueChanged<MeshTagItem> onDeleteCustomTag;
  final VoidCallback onAddCustomTag;

  const SettingsTabView({
    super.key,
    required this.scale,
    required this.bottomInset,
    required this.notifMode,
    required this.backgroundModeEnabled,
    required this.textScale,
    required this.allTags,
    required this.builtInTagNames,
    required this.isAlertTag,
    required this.onChangeNotifMode,
    required this.onToggleBackgroundMode,
    required this.onChangeTextScale,
    required this.onSetTagAlertOverride,
    required this.onEditTag,
    required this.onDeleteCustomTag,
    required this.onAddCustomTag,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(12, 10, 12, 16 + bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notifications',
                  style: TextStyle(
                    fontSize: 13.5 * scale,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(
                        'Alerts + Messages',
                        style: TextStyle(fontSize: 11.5 * scale),
                      ),
                      selected: notifMode == 'both',
                      onSelected: (_) => onChangeNotifMode('both'),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Only Alerts',
                        style: TextStyle(fontSize: 11.5 * scale),
                      ),
                      selected: notifMode == 'alerts',
                      onSelected: (_) => onChangeNotifMode('alerts'),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Only Messages',
                        style: TextStyle(fontSize: 11.5 * scale),
                      ),
                      selected: notifMode == 'messages',
                      onSelected: (_) => onChangeNotifMode('messages'),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Off',
                        style: TextStyle(fontSize: 11.5 * scale),
                      ),
                      selected: notifMode == 'off',
                      onSelected: (_) => onChangeNotifMode('off'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Background Mesh Service',
                        style: TextStyle(
                          fontSize: 13.5 * scale,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        backgroundModeEnabled
                            ? 'Active: keeps mesh alive & shows status notification.'
                            : 'Off: mesh pauses cleanly when app is closed.',
                        style: TextStyle(
                          fontSize: 11.5 * scale,
                          color: Colors.white60,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: backgroundModeEnabled,
                  onChanged: onToggleBackgroundMode,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Text Size: ${(textScale * 100).round()}%',
                  style: TextStyle(
                    fontSize: 13.5 * scale,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Slider(
                  value: textScale,
                  min: 0.90,
                  max: 1.20,
                  divisions: 6,
                  onChanged: onChangeTextScale,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Tags & Routing (Alert vs Message)',
                  style: TextStyle(
                    fontSize: 13.5 * scale,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Alert tags appear in Alerts; non-alert tags appear in Messages. Tap edit to customize default text.',
                  style: TextStyle(
                    fontSize: 11.5 * scale,
                    color: Colors.white60,
                  ),
                ),
                const SizedBox(height: 10),
                ...allTags.map((tag) {
                  final isBuiltIn = builtInTagNames.contains(tag.name);
                  final alertChecked = isAlertTag(tag.name);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06080E),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Row(
                      children: [
                        Icon(tag.icon, size: 18, color: tag.color),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tag.name,
                                style: TextStyle(
                                  fontSize: 12.5 * scale,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (tag.defaultValue != null &&
                                  tag.defaultValue!.isNotEmpty)
                                Text(
                                  'Default: ${tag.defaultValue}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11 * scale,
                                    color: const Color(0xFF38BDF8),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Alert',
                              style: TextStyle(
                                fontSize: 11 * scale,
                                color: alertChecked
                                    ? const Color(0xFFFF453A)
                                    : Colors.white54,
                              ),
                            ),
                            Checkbox(
                              value: alertChecked,
                              onChanged: (v) =>
                                  onSetTagAlertOverride(tag.name, v ?? false),
                            ),
                            IconButton(
                              tooltip: 'Edit Tag',
                              icon: const Icon(
                                Icons.edit_rounded,
                                size: 17,
                                color: Colors.white70,
                              ),
                              onPressed: () => onEditTag(tag),
                            ),
                            if (!isBuiltIn)
                              IconButton(
                                tooltip: 'Delete Custom Tag',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 17,
                                  color: Color(0xFFFF453A),
                                ),
                                onPressed: () => onDeleteCustomTag(tag),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF38BDF8),
                    side: const BorderSide(color: Color(0xFF38BDF8)),
                  ),
                  onPressed: onAddCustomTag,
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                  label: Text(
                    'Add Custom Tag',
                    style: TextStyle(
                      fontSize: 12.5 * scale,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
