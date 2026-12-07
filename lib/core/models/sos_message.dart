import 'dart:convert';
import 'dart:typed_data';

class SosMessage {
  final String messageId;
  final String senderNode;
  final String senderRole;
  final String? targetNode;
  final bool isDirect;
  final String category;
  final List<String> tags;
  final bool routeAsAlert;
  final String text;
  final bool includesLocation;
  final double? lat;
  final double? lng;
  final int hopCount;
  final String timestamp;
  final String deliveryStatus;
  final String? sendDurationText;
  final bool isArchived;

  const SosMessage({
    required this.messageId,
    required this.senderNode,
    required this.senderRole,
    this.targetNode,
    required this.isDirect,
    required this.category,
    this.tags = const [],
    this.routeAsAlert = false,
    required this.text,
    required this.includesLocation,
    required this.lat,
    required this.lng,
    required this.hopCount,
    required this.timestamp,
    this.deliveryStatus = 'Received',
    this.sendDurationText,
    this.isArchived = false,
  });

  SosMessage copyWith({
    String? messageId,
    String? senderNode,
    String? senderRole,
    String? targetNode,
    bool? isDirect,
    String? category,
    List<String>? tags,
    bool? routeAsAlert,
    String? text,
    bool? includesLocation,
    double? lat,
    double? lng,
    int? hopCount,
    String? timestamp,
    String? deliveryStatus,
    String? sendDurationText,
    bool? isArchived,
  }) {
    return SosMessage(
      messageId: messageId ?? this.messageId,
      senderNode: senderNode ?? this.senderNode,
      senderRole: senderRole ?? this.senderRole,
      targetNode: targetNode ?? this.targetNode,
      isDirect: isDirect ?? this.isDirect,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      routeAsAlert: routeAsAlert ?? this.routeAsAlert,
      text: text ?? this.text,
      includesLocation: includesLocation ?? this.includesLocation,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      hopCount: hopCount ?? this.hopCount,
      timestamp: timestamp ?? this.timestamp,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      sendDurationText: sendDurationText ?? this.sendDurationText,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  DateTime get parsedTime => DateTime.tryParse(timestamp) ?? DateTime.now();

  String get dateKey {
    final dt = parsedTime.toLocal();
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$month-$day';
  }

  String get shortTimeLabel {
    final dt = parsedTime.toLocal();
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $period';
  }

  bool get isAlertItem => !isDirect && routeAsAlert;

  /// Multi-tag display labels; falls back to [category] for older packets.
  List<String> get allTags {
    final seen = <String>{};
    final resolved = <String>[];
    for (final raw in tags) {
      final clean = raw.trim();
      if (clean.isEmpty) continue;
      if (seen.add(clean.toLowerCase())) {
        resolved.add(clean);
      }
    }
    if (resolved.isNotEmpty) return resolved;
    final cleanCategory = category.trim();
    return [cleanCategory.isEmpty ? 'Chat' : cleanCategory];
  }

  Map<String, dynamic> toJson() => {
    'messageId': messageId,
    'senderNode': senderNode,
    'senderRole': senderRole,
    'targetNode': targetNode,
    'isDirect': isDirect,
    'category': category,
    'tags': tags,
    'routeAsAlert': routeAsAlert,
    'text': text,
    'includesLocation': includesLocation,
    'lat': lat,
    'lng': lng,
    'hopCount': hopCount,
    'timestamp': timestamp,
    'deliveryStatus': deliveryStatus,
    'sendDurationText': sendDurationText,
    'isArchived': isArchived,
  };

  factory SosMessage.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final parsedTags = <String>[];
    if (rawTags is List) {
      for (final entry in rawTags) {
        final clean = entry.toString().trim();
        if (clean.isNotEmpty) parsedTags.add(clean);
      }
    }
    final rawCategory = json['category']?.toString().trim() ?? '';
    final category = rawCategory.isNotEmpty
        ? rawCategory
        : (parsedTags.isNotEmpty ? parsedTags.first : 'Chat');
    final isDirect = json['isDirect'] == true;
    final hasExplicitRoute =
        json.containsKey('routeAsAlert') && json['routeAsAlert'] != null;
    final routeAsAlert = !isDirect &&
        (hasExplicitRoute
            ? json['routeAsAlert'] == true
            : category.toLowerCase() != 'chat');

    return SosMessage(
      messageId: json['messageId']?.toString() ?? '',
      senderNode: json['senderNode']?.toString() ?? 'Unknown',
      senderRole: json['senderRole']?.toString() ?? 'Owner',
      targetNode: json['targetNode']?.toString(),
      isDirect: isDirect,
      category: category,
      tags: parsedTags,
      routeAsAlert: routeAsAlert,
      text: json['text']?.toString() ?? '',
      includesLocation: json['includesLocation'] == true,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      hopCount: (json['hopCount'] as num?)?.toInt() ?? 0,
      timestamp:
          json['timestamp']?.toString() ?? DateTime.now().toIso8601String(),
      deliveryStatus: json['deliveryStatus']?.toString() ?? 'Received',
      sendDurationText: json['sendDurationText']?.toString(),
      isArchived: json['isArchived'] == true,
    );
  }

  Uint8List toBytes() => Uint8List.fromList(utf8.encode(jsonEncode(toJson())));

  static SosMessage? fromBytes(Uint8List bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is Map<String, dynamic>) {
        return SosMessage.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
