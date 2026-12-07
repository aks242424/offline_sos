import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/sos_message.dart';

class MeshStorageSnapshot {
  final List<SosMessage> messages;
  final Set<String> deletedIds;
  final int autoDeleteDays;

  const MeshStorageSnapshot({
    required this.messages,
    required this.deletedIds,
    required this.autoDeleteDays,
  });
}

abstract class MeshStorageRepository {
  Future<MeshStorageSnapshot> loadSnapshot({
    required int defaultRetentionDays,
    required List<int> allowedRetentionOptions,
  });

  Future<void> saveMessagesAndRetention({
    required List<SosMessage> messages,
    required int autoDeleteDays,
  });

  /// Persists deleted message IDs as tombstones so periodic peer syncs do not
  /// re-deliver messages the user has permanently deleted.
  Future<void> recordTombstonesAndPurge({
    required Iterable<String> newlyDeletedIds,
    required List<SosMessage> remainingMessages,
    required int autoDeleteDays,
  });
}

class PrefsMeshStorageRepository implements MeshStorageRepository {
  static const String _prefMessages = 'offline_sos_messages_v20';
  static const String _prefAutoDeleteDays = 'offline_sos_auto_delete_days_v20';
  static const String _prefDeletedIds = 'offline_sos_deleted_ids_v21';

  @override
  Future<MeshStorageSnapshot> loadSnapshot({
    required int defaultRetentionDays,
    required List<int> allowedRetentionOptions,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final rawRetention =
        prefs.getInt(_prefAutoDeleteDays) ?? defaultRetentionDays;
    final retentionDays = allowedRetentionOptions.contains(rawRetention)
        ? rawRetention
        : defaultRetentionDays;

    final deletedList =
        prefs.getStringList(_prefDeletedIds) ?? const <String>[];
    final deletedIds = deletedList.toSet();

    final rawMsgList = prefs.getStringList(_prefMessages) ?? const <String>[];
    final messages = <SosMessage>[];
    for (final raw in rawMsgList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final msg = SosMessage.fromJson(decoded);
          if (msg.messageId.isNotEmpty && !deletedIds.contains(msg.messageId)) {
            messages.add(msg);
          }
        }
      } catch (_) {}
    }

    return MeshStorageSnapshot(
      messages: messages,
      deletedIds: deletedIds,
      autoDeleteDays: retentionDays,
    );
  }

  @override
  Future<void> saveMessagesAndRetention({
    required List<SosMessage> messages,
    required int autoDeleteDays,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = messages
        .map((m) => jsonEncode(m.toJson()))
        .toList(growable: false);
    await prefs.setStringList(_prefMessages, encoded);
    await prefs.setInt(_prefAutoDeleteDays, autoDeleteDays);
  }

  @override
  /// Persists deleted message IDs as tombstones so periodic peer syncs do not
  /// re-deliver messages the user has permanently deleted.
  Future<void> recordTombstonesAndPurge({
    required Iterable<String> newlyDeletedIds,
    required List<SosMessage> remainingMessages,
    required int autoDeleteDays,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final existingDeleted =
        (prefs.getStringList(_prefDeletedIds) ?? const <String>[]).toSet();
    existingDeleted.addAll(newlyDeletedIds);
    await prefs.setStringList(_prefDeletedIds, existingDeleted.toList());
    await saveMessagesAndRetention(
      messages: remainingMessages,
      autoDeleteDays: autoDeleteDays,
    );
  }
}
