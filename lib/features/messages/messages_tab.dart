import 'package:material_ui/material_ui.dart';

import '../../core/models/sos_message.dart';
import '../../core/models/tag_models.dart';

typedef MeshEntryCardBuilder = Widget Function(
  SosMessage item,
  double scale, {
  bool allowArchiveSelection,
  bool showMessageSelection,
  int repeatCount,
});

class MessagesSectionTabView extends StatelessWidget {
  final double scale;
  final double bottomInset;
  final int messagesSubTab;
  final List<SosMessage> activeAlertsList;
  final List<SosMessage> activeMessagesList;
  final List<String> selectedFilterTags;
  final Set<String> selectedMessageIds;
  final MeshTagItem Function(String tagName) tagFor;
  final MeshEntryCardBuilder buildEntryCard;
  final ValueChanged<int> onSubTabChanged;
  final VoidCallback onOpenFilterMenu;
  final VoidCallback onOpenCategoryArchiveSheet;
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
    required this.tagFor,
    required this.buildEntryCard,
    required this.onSubTabChanged,
    required this.onOpenFilterMenu,
    required this.onOpenCategoryArchiveSheet,
    required this.onToggleSelectAllVisible,
    required this.onArchiveMessageIds,
  });

  @override
  Widget build(BuildContext context) {
    final baseList = messagesSubTab == 1
        ? activeAlertsList
        : activeMessagesList;

    final filtered = selectedFilterTags.isEmpty
        ? baseList
        : baseList
              .where(
                (m) => selectedFilterTags.any(
                  (f) => f.toLowerCase() == m.category.toLowerCase(),
                ),
              )
              .toList(growable: false);

    final Map<String, List<SosMessage>> byTag = {};
    for (final m in filtered) {
      byTag.putIfAbsent(m.category, () => []).add(m);
    }

    final allVisibleSelected =
        filtered.isNotEmpty &&
        filtered.every((m) => selectedMessageIds.contains(m.messageId));

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(12, 10, 12, 16 + bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E131F),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => onSubTabChanged(1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: messagesSubTab == 1
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFFFF453A),
                                        Color(0xFFD70015),
                                      ],
                                    )
                                  : null,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.notifications_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Alerts',
                                  style: TextStyle(
                                    fontSize: 12.5 * scale,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${activeAlertsList.length}',
                                    style: TextStyle(
                                      fontSize: 11 * scale,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => onSubTabChanged(0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: messagesSubTab == 0
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFF38BDF8),
                                        Color(0xFF0284C7),
                                      ],
                                    )
                                  : null,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.chat_bubble_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Messages',
                                  style: TextStyle(
                                    fontSize: 12.5 * scale,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${activeMessagesList.length}',
                                    style: TextStyle(
                                      fontSize: 11 * scale,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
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
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: selectedFilterTags.isNotEmpty
                      ? const Color(0xFF14243B)
                      : const Color(0xFF0E131F),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selectedFilterTags.isNotEmpty
                        ? const Color(0xFF38BDF8)
                        : Colors.white12,
                  ),
                ),
                child: IconButton(
                  tooltip: 'Filter Tags',
                  icon: Icon(
                    Icons.filter_list_rounded,
                    size: 20,
                    color: selectedFilterTags.isNotEmpty
                        ? const Color(0xFF38BDF8)
                        : Colors.white70,
                  ),
                  onPressed: onOpenFilterMenu,
                ),
              ),
            ],
          ),
          if (selectedFilterTags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Filtered by: ${selectedFilterTags.join(', ')}',
              style: TextStyle(
                fontSize: 12 * scale,
                color: const Color(0xFF38BDF8),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton.icon(
                onPressed: filtered.isEmpty
                    ? null
                    : () => onToggleSelectAllVisible(filtered),
                icon: const Icon(Icons.checklist_rounded, size: 17),
                label: Text(
                  allVisibleSelected ? 'Clear Sel' : 'Select All',
                  style: TextStyle(fontSize: 12 * scale),
                ),
              ),
              TextButton.icon(
                onPressed: baseList.isEmpty ? null : onOpenCategoryArchiveSheet,
                icon: const Icon(Icons.category_rounded, size: 17),
                label: Text(
                  'By Category',
                  style: TextStyle(fontSize: 12 * scale),
                ),
              ),
              const Spacer(),
              if (selectedMessageIds.isNotEmpty)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  onPressed: () => onArchiveMessageIds(selectedMessageIds),
                  icon: const Icon(Icons.archive_rounded, size: 16),
                  label: Text(
                    'Archive (${selectedMessageIds.length})',
                    style: TextStyle(
                      fontSize: 12 * scale,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (byTag.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 44),
              child: Column(
                children: [
                  const Icon(
                    Icons.forum_outlined,
                    size: 48,
                    color: Colors.white24,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    messagesSubTab == 1 ? 'No alerts yet' : 'No messages yet',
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
                  ...group.value
                      .fold<List<({SosMessage msg, int count})>>([], (acc, m) {
                        if (acc.isNotEmpty &&
                            acc.last.msg.senderNode == m.senderNode &&
                            acc.last.msg.category == m.category &&
                            acc.last.msg.text == m.text) {
                          final last = acc.removeLast();
                          acc.add((msg: last.msg, count: last.count + 1));
                        } else {
                          acc.add((msg: m, count: 1));
                        }
                        return acc;
                      })
                      .map(
                        (entry) => buildEntryCard(
                          entry.msg,
                          scale,
                          showMessageSelection: true,
                          repeatCount: entry.count,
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
