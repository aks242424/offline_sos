import 'dart:convert';
import 'dart:typed_data';

import '../models/sos_message.dart';

class MeshHistorySyncRequest {
  static const String _type = 'offline_sos_history_request_v1';

  final bool includeAlerts;
  final bool includeChats;

  const MeshHistorySyncRequest({
    required this.includeAlerts,
    required this.includeChats,
  });

  Uint8List toBytes() => Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'type': _type,
        'includeAlerts': includeAlerts,
        'includeChats': includeChats,
      }),
    ),
  );

  static MeshHistorySyncRequest? fromBytes(Uint8List bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['type'] != _type ||
          decoded['includeAlerts'] is! bool ||
          decoded['includeChats'] is! bool) {
        return null;
      }

      final includeAlerts = decoded['includeAlerts'] as bool;
      final includeChats = decoded['includeChats'] as bool;
      if (!includeAlerts && !includeChats) return null;

      return MeshHistorySyncRequest(
        includeAlerts: includeAlerts,
        includeChats: includeChats,
      );
    } on FormatException {
      return null;
    }
  }
}

class MeshHistorySyncItem {
  static const String _type = 'offline_sos_history_item_v1';

  final SosMessage message;

  const MeshHistorySyncItem(this.message);

  Uint8List toBytes() => Uint8List.fromList(
    utf8.encode(jsonEncode({'type': _type, 'message': message.toJson()})),
  );

  static MeshHistorySyncItem? fromBytes(Uint8List bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['type'] != _type ||
          decoded['message'] is! Map<String, dynamic>) {
        return null;
      }

      final messageBytes = Uint8List.fromList(
        utf8.encode(jsonEncode(decoded['message'])),
      );
      final message = SosMessage.fromBytes(messageBytes);
      if (message == null || message.messageId.isEmpty) return null;
      return MeshHistorySyncItem(message);
    } on FormatException {
      return null;
    }
  }
}
