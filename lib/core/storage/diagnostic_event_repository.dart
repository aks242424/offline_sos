import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class DiagnosticEvent {
  final DateTime occurredAt;
  final String message;

  const DiagnosticEvent({required this.occurredAt, required this.message});

  Map<String, Object> toJson() => {
    'occurredAt': occurredAt.toIso8601String(),
    'message': message,
  };

  factory DiagnosticEvent.fromJson(Map<String, dynamic> json) {
    final occurredAt = DateTime.tryParse(json['occurredAt']?.toString() ?? '');
    final message = json['message'];
    if (occurredAt == null || message is! String) {
      throw const FormatException('Invalid diagnostic event');
    }
    return DiagnosticEvent(occurredAt: occurredAt, message: message);
  }

  String get displayText {
    final local = occurredAt.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    final second = local.second.toString().padLeft(2, '0');
    return '[$month/$day $hour:$minute:$second] $message';
  }
}

class PrefsDiagnosticEventRepository {
  static const String storageKey = 'offline_sos_diagnostic_events_v1';
  static const Duration retentionPeriod = Duration(days: 30);
  static const int maxStoredEvents = 60;

  Future<List<DiagnosticEvent>> loadRecentEvents({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Invalid diagnostic event history');
    }

    final events = <DiagnosticEvent>[];
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) continue;
      try {
        events.add(DiagnosticEvent.fromJson(item));
      } on FormatException {
        continue;
      }
    }
    final retained = _retainedEvents(events, now ?? DateTime.now());
    await saveEvents(retained, now: now);
    return retained;
  }

  Future<void> saveEvents(
    Iterable<DiagnosticEvent> events, {
    DateTime? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final retained = _retainedEvents(events, now ?? DateTime.now());
    final saved = await prefs.setString(
      storageKey,
      jsonEncode(retained.map((event) => event.toJson()).toList()),
    );
    if (!saved) throw StateError('Could not save diagnostic event history');
  }

  List<DiagnosticEvent> _retainedEvents(
    Iterable<DiagnosticEvent> events,
    DateTime now,
  ) {
    final cutoff = now.subtract(retentionPeriod);
    final retained =
        events.where((event) => event.occurredAt.isAfter(cutoff)).toList()
          ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    if (retained.length > maxStoredEvents) {
      retained.removeRange(maxStoredEvents, retained.length);
    }
    return retained;
  }
}
