import 'package:flutter/foundation.dart';

String formatStorageSize(int bytes) {
  const units = ['B', 'KB', 'MB', 'GB', 'TB', 'PB'];
  if (bytes < 1024) return '$bytes B';

  var size = bytes.toDouble();
  var unitIndex = 0;
  while (size >= 1024 && unitIndex < units.length - 1) {
    size /= 1024;
    unitIndex++;
  }

  final decimals = size >= 100 ? 0 : 1;
  return '${size.toStringAsFixed(decimals)} ${units[unitIndex]}';
}

enum MeshDateFormat { ddMmmYy, ddMmmYyyy, ddMmYySlash, isoYyyyMmDd }

enum MeshTimeFormat { h12AmPm, h24 }

enum MeshLocationFormat { decimal4, decimal5, compass, dms }

/// Local-only display format preferences for message dates, times, and GPS coordinates.
/// Network packets transmit raw ISO timestamps and numeric lat/lng so sender and receiver
/// render every message independently using their own saved preferences.
@immutable
class MeshDisplayFormats {
  final MeshDateFormat dateFormat;
  final MeshTimeFormat timeFormat;
  final MeshLocationFormat locationFormat;

  const MeshDisplayFormats({
    this.dateFormat = MeshDateFormat.ddMmmYy,
    this.timeFormat = MeshTimeFormat.h12AmPm,
    this.locationFormat = MeshLocationFormat.decimal4,
  });

  static const MeshDisplayFormats defaults = MeshDisplayFormats();

  static const String prefDateKey = 'offline_sos_fmt_date_v1';
  static const String prefTimeKey = 'offline_sos_fmt_time_v1';
  static const String prefLocationKey = 'offline_sos_fmt_loc_v1';

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  MeshDisplayFormats copyWith({
    MeshDateFormat? dateFormat,
    MeshTimeFormat? timeFormat,
    MeshLocationFormat? locationFormat,
  }) {
    return MeshDisplayFormats(
      dateFormat: dateFormat ?? this.dateFormat,
      timeFormat: timeFormat ?? this.timeFormat,
      locationFormat: locationFormat ?? this.locationFormat,
    );
  }

  static MeshDateFormat dateFromKey(String? raw) {
    for (final v in MeshDateFormat.values) {
      if (v.name == raw) return v;
    }
    return MeshDateFormat.ddMmmYy;
  }

  static MeshTimeFormat timeFromKey(String? raw) {
    for (final v in MeshTimeFormat.values) {
      if (v.name == raw) return v;
    }
    return MeshTimeFormat.h12AmPm;
  }

  static MeshLocationFormat locationFromKey(String? raw) {
    for (final v in MeshLocationFormat.values) {
      if (v.name == raw) return v;
    }
    return MeshLocationFormat.decimal4;
  }

  String formatDate(DateTime dt) {
    final l = dt.toLocal();
    final dd = l.day.toString().padLeft(2, '0');
    final mm = l.month.toString().padLeft(2, '0');
    final mmm = _months[(l.month - 1).clamp(0, 11)];
    final yyyy = l.year.toString().padLeft(4, '0');
    final yy = yyyy.length >= 2 ? yyyy.substring(yyyy.length - 2) : yyyy;

    switch (dateFormat) {
      case MeshDateFormat.ddMmmYy:
        return '$dd $mmm $yy';
      case MeshDateFormat.ddMmmYyyy:
        return '$dd $mmm $yyyy';
      case MeshDateFormat.ddMmYySlash:
        return '$dd/$mm/$yy';
      case MeshDateFormat.isoYyyyMmDd:
        return '$yyyy-$mm-$dd';
    }
  }

  String formatTime(DateTime dt) {
    final l = dt.toLocal();
    final min = l.minute.toString().padLeft(2, '0');
    switch (timeFormat) {
      case MeshTimeFormat.h12AmPm:
        final hour12 = l.hour % 12 == 0 ? 12 : l.hour % 12;
        final suffix = l.hour >= 12 ? 'PM' : 'AM';
        return '$hour12:$min $suffix';
      case MeshTimeFormat.h24:
        final hh = l.hour.toString().padLeft(2, '0');
        return '$hh:$min';
    }
  }

  String formatDateTime(DateTime dt) => '${formatDate(dt)} · ${formatTime(dt)}';

  String formatCoords(double lat, double lng) {
    switch (locationFormat) {
      case MeshLocationFormat.decimal4:
        return '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
      case MeshLocationFormat.decimal5:
        return '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
      case MeshLocationFormat.compass:
        final ns = lat >= 0 ? 'N' : 'S';
        final ew = lng >= 0 ? 'E' : 'W';
        return '${lat.abs().toStringAsFixed(4)}° $ns, ${lng.abs().toStringAsFixed(4)}° $ew';
      case MeshLocationFormat.dms:
        return '${_toDms(lat, pos: 'N', neg: 'S')}, ${_toDms(lng, pos: 'E', neg: 'W')}';
    }
  }

  static String _toDms(
    double value, {
    required String pos,
    required String neg,
  }) {
    final hemi = value >= 0 ? pos : neg;
    final absVal = value.abs();
    int deg = absVal.floor();
    final minFloat = (absVal - deg) * 60;
    int min = minFloat.floor();
    int sec = ((minFloat - min) * 60).round();
    if (sec >= 60) {
      sec = 0;
      min += 1;
    }
    if (min >= 60) {
      min = 0;
      deg += 1;
    }
    return '$deg°${min.toString().padLeft(2, '0')}\'${sec.toString().padLeft(2, '0')}"$hemi';
  }
}
