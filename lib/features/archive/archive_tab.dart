import 'package:material_ui/material_ui.dart';

import '../../core/models/sos_message.dart';
import '../../core/models/tag_models.dart';

typedef MeshArchiveCardBuilder = Widget Function(
  SosMessage item,
  double scale, {
  bool allowArchiveSelection,
  bool showMessageSelection,
  int repeatCount,
});

class ArchiveTabView extends StatelessWidget {
  final double scale;
  final double bottomInset;
  final int autoDeleteDays;
  final List<int> retentionOptions;
  final List<SosMessage> archivedItems;
  final Set<String> selectedArchiveIds;
  final MeshTagItem Function(String tagName) tagFor;
  final MeshArchiveCardBuilder buildEntryCard;
  final ValueChanged<int> onChangeRetentionDays;
  final ValueChanged<List<SosMessage>> onToggleSelectAllArchived;
  final ValueChanged<Iterable<String>> onRestoreArchiveIds;
  final ValueChanged<Iterable<String>> onDeleteArchiveIds;

  const ArchiveTabView({
    super.key,
    required this.scale,
    required this.bottomInset,
    required this.autoDeleteDays,
    required this.retentionOptions,
    required this.archivedItems,
    required this.selectedArchiveIds,
    required this.tagFor,
    required this.buildEntryCard,
    required this.onChangeRetentionDays,
    required this.onToggleSelectAllArchived,
    required this.onRestoreArchiveIds,
    required this.onDeleteArchiveIds,
  });

  @override
  Widget build(BuildContext context) {
    final Map<String, List<SosMessage>> byTag = {};
    for (final m in archivedItems) {
      byTag.putIfAbsent(m.category, () => []).add(m);
    }

    final allArchivedSelected =
        archivedItems.isNotEmpty &&
        archivedItems.every((m) => selectedArchiveIds.contains(m.messageId));

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(12, 10, 12, 16 + bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Auto-delete archive after:',
                  style: TextStyle(
                    fontSize: 13 * scale,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: retentionOptions.map((days) {
                    final selected = autoDeleteDays == days;
                    return ChoiceChip(
                      label: Text(
                        '$days days',
                        style: TextStyle(fontSize: 12 * scale),
                      ),
                      selected: selected,
                      onSelected: (_) => onChangeRetentionDays(days),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton.icon(
                onPressed: archivedItems.isEmpty
                    ? null
                    : () => onToggleSelectAllArchived(archivedItems),
                icon: const Icon(Icons.checklist_rounded, size: 17),
                label: Text(
                  allArchivedSelected ? 'Clear Sel' : 'Select All',
                  style: TextStyle(fontSize: 12 * scale),
                ),
              ),
              const Spacer(),
              if (selectedArchiveIds.isNotEmpty) ...[
                TextButton.icon(
                  onPressed: () => onRestoreArchiveIds(selectedArchiveIds),
                  icon: const Icon(Icons.unarchive_rounded, size: 17),
                  label: Text(
                    'Restore (${selectedArchiveIds.length})',
                    style: TextStyle(fontSize: 12 * scale),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => onDeleteArchiveIds(selectedArchiveIds),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 17,
                    color: Color(0xFFFF453A),
                  ),
                  label: Text(
                    'Delete (${selectedArchiveIds.length})',
                    style: TextStyle(
                      fontSize: 12 * scale,
                      color: const Color(0xFFFF453A),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          if (byTag.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 44),
              child: Column(
                children: [
                  const Icon(
                    Icons.archive_outlined,
                    size: 48,
                    color: Colors.white24,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No archived messages',
                    style: TextStyle(
                      fontSize: 13.5 * scale,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
            )
          else
            ...byTag.entries.map(
              (group) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      '${group.key} (${group.value.length})',
                      style: TextStyle(
                        fontSize: 13 * scale,
                        fontWeight: FontWeight.bold,
                        color: tagFor(group.key).color,
                      ),
                    ),
                  ),
                  ...group.value.map(
                    (m) =>
                        buildEntryCard(m, scale, allowArchiveSelection: true),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
