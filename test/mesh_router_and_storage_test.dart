import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_sos/core/models/sos_message.dart';
import 'package:offline_sos/core/network/mesh_router.dart';
import 'package:offline_sos/core/storage/diagnostic_event_repository.dart';
import 'package:offline_sos/core/storage/mesh_storage_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

SosMessage _sampleMsg({
  required String id,
  String category = 'SOS',
  bool routeAsAlert = true,
  bool isDirect = false,
  String? targetNode,
  int hopCount = 0,
  bool isArchived = false,
  DateTime? timestamp,
}) {
  return SosMessage(
    messageId: id,
    senderNode: 'NodeA',
    senderRole: 'Owner',
    targetNode: targetNode,
    isDirect: isDirect,
    category: category,
    routeAsAlert: routeAsAlert,
    text: 'Test payload',
    includesLocation: false,
    lat: null,
    lng: null,
    hopCount: hopCount,
    timestamp: (timestamp ?? DateTime.now()).toIso8601String(),
    isArchived: isArchived,
  );
}

void main() {
  group('MeshRouter', () {
    test('clamps max hops between 3 and 7 based on alert and peer count', () {
      expect(
        MeshRouter.computeMaxHops(isAlert: true, connectedPeerCount: 0),
        7,
      );
      expect(
        MeshRouter.computeMaxHops(isAlert: true, connectedPeerCount: 5),
        5,
      );
      expect(
        MeshRouter.computeMaxHops(isAlert: false, connectedPeerCount: 5),
        3,
      );
    });

    test('drops duplicates and tombstoned messages without forwarding', () {
      final msg = _sampleMsg(id: 'm1', hopCount: 1);
      final dupDecision = MeshRouter.evaluateIncoming(
        message: msg,
        localDisplayIdentity: 'NodeB',
        fallbackNodeId: 'B001',
        connectedPeerCount: 2,
        seenIds: {'m1'},
        deletedIds: {},
      );
      expect(dupDecision.isDuplicate, isTrue);
      expect(dupDecision.shouldDeliverLocally, isFalse);
      expect(dupDecision.forwardedMessage, isNull);

      final tombDecision = MeshRouter.evaluateIncoming(
        message: msg,
        localDisplayIdentity: 'NodeB',
        fallbackNodeId: 'B001',
        connectedPeerCount: 2,
        seenIds: {},
        deletedIds: {'m1'},
      );
      expect(tombDecision.isTombstoned, isTrue);
      expect(tombDecision.shouldDeliverLocally, isFalse);
      expect(tombDecision.forwardedMessage, isNull);
    });

    test('increments hopCount when forwarding broadcast under max hops', () {
      final msg = _sampleMsg(id: 'm2', hopCount: 2);
      final decision = MeshRouter.evaluateIncoming(
        message: msg,
        localDisplayIdentity: 'NodeB',
        fallbackNodeId: 'B001',
        connectedPeerCount: 2,
        seenIds: {},
        deletedIds: {},
      );
      expect(decision.shouldDeliverLocally, isTrue);
      expect(decision.forwardedMessage, isNotNull);
      expect(decision.forwardedMessage!.hopCount, 3);
    });
  });

  group('PrefsMeshStorageRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('saves messages, tombstones, and retention days cleanly', () async {
      final repo = PrefsMeshStorageRepository();
      final m1 = _sampleMsg(id: 'keep-1');
      final m2 = _sampleMsg(id: 'del-1');

      await repo.saveMessagesAndRetention(
        messages: [m1, m2],
        autoDeleteDays: 15,
      );

      await repo.recordTombstonesAndPurge(
        newlyDeletedIds: {'del-1'},
        remainingMessages: [m1],
        autoDeleteDays: 15,
      );

      final snap = await repo.loadSnapshot(
        defaultRetentionDays: 7,
        allowedRetentionOptions: [3, 5, 7, 15, 30],
      );

      expect(snap.autoDeleteDays, 15);
      expect(snap.deletedIds.contains('del-1'), isTrue);
      expect(snap.messages.map((e) => e.messageId).toList(), ['keep-1']);
    });
  });

  group('PrefsDiagnosticEventRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('automatically removes events at least 30 days old', () async {
      final now = DateTime(2026, 12, 7, 12);
      final oldEvent = DiagnosticEvent(
        occurredAt: now.subtract(const Duration(days: 31)),
        message: 'old',
      );
      final boundaryEvent = DiagnosticEvent(
        occurredAt: now.subtract(const Duration(days: 30)),
        message: 'boundary',
      );
      final recentEvent = DiagnosticEvent(
        occurredAt: now.subtract(const Duration(days: 29)),
        message: 'recent',
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        PrefsDiagnosticEventRepository.storageKey,
        jsonEncode([
          oldEvent.toJson(),
          boundaryEvent.toJson(),
          recentEvent.toJson(),
        ]),
      );

      final events = await PrefsDiagnosticEventRepository().loadRecentEvents(
        now: now,
      );

      expect(events.map((event) => event.message), ['recent']);
      final persisted = jsonDecode(
        prefs.getString(PrefsDiagnosticEventRepository.storageKey)!,
      ) as List<dynamic>;
      expect(persisted, hasLength(1));
    });
  });
}
