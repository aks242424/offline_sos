import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_sos/core/models/sos_message.dart';
import 'package:offline_sos/core/network/mesh_history_sync.dart';

void main() {
  test('history request preserves selected categories', () {
    const request = MeshHistorySyncRequest(
      includeAlerts: true,
      includeChats: false,
    );

    final decoded = MeshHistorySyncRequest.fromBytes(request.toBytes());

    expect(decoded?.includeAlerts, isTrue);
    expect(decoded?.includeChats, isFalse);
  });

  test('history request rejects empty or invalid requests', () {
    final emptyRequest = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'type': 'offline_sos_history_request_v1',
          'includeAlerts': false,
          'includeChats': false,
        }),
      ),
    );

    expect(MeshHistorySyncRequest.fromBytes(Uint8List(0)), isNull);
    expect(MeshHistorySyncRequest.fromBytes(emptyRequest), isNull);
  });

  test('history item preserves its SOS message', () {
    const message = SosMessage(
      messageId: 'message-1',
      senderNode: 'Rescue-1',
      senderRole: 'Owner',
      isDirect: false,
      category: 'SOS',
      routeAsAlert: true,
      text: 'Need help',
      includesLocation: false,
      lat: null,
      lng: null,
      hopCount: 1,
      timestamp: '2026-12-07T10:00:00.000Z',
    );

    final decoded = MeshHistorySyncItem.fromBytes(
      MeshHistorySyncItem(message).toBytes(),
    );

    expect(decoded?.message.messageId, 'message-1');
    expect(decoded?.message.text, 'Need help');
  });
}
