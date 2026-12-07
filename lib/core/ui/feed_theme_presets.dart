import 'package:material_ui/material_ui.dart';

/// Deterministic color pairing for outgoing ("You") and remote sender devices.
class SenderColorStyle {
  final Color accent;
  final Color darkFill;
  final Color lightFill;

  const SenderColorStyle({
    required this.accent,
    required this.darkFill,
    required this.lightFill,
  });

  Color fillFor(bool isDark) => isDark ? darkFill : lightFill;
}

/// Assigns a dedicated color to locally sent messages and distinct, deterministic
/// colors per remote sender device across Feed and Direct Chat views.
class MeshSenderColorCatalog {
  static const SenderColorStyle selfStyle = SenderColorStyle(
    accent: Color(0xFF4F46E5),
    darkFill: Color(0xFF191D33),
    lightFill: Color(0xFFEEF2FF),
  );

  static const List<SenderColorStyle> _deviceStyles = [
    SenderColorStyle(
      accent: Color(0xFF0EA5E9),
      darkFill: Color(0xFF121F2B),
      lightFill: Color(0xFFF0F9FF),
    ),
    SenderColorStyle(
      accent: Color(0xFF10B981),
      darkFill: Color(0xFF11221C),
      lightFill: Color(0xFFECFDF5),
    ),
    SenderColorStyle(
      accent: Color(0xFFF59E0B),
      darkFill: Color(0xFF221C11),
      lightFill: Color(0xFFFFFBEB),
    ),
    SenderColorStyle(
      accent: Color(0xFFF43F5E),
      darkFill: Color(0xFF23131A),
      lightFill: Color(0xFFFFF1F2),
    ),
    SenderColorStyle(
      accent: Color(0xFF8B5CF6),
      darkFill: Color(0xFF1B162B),
      lightFill: Color(0xFFF5F3FF),
    ),
    SenderColorStyle(
      accent: Color(0xFF14B8A6),
      darkFill: Color(0xFF112121),
      lightFill: Color(0xFFF0FDFA),
    ),
    SenderColorStyle(
      accent: Color(0xFFF97316),
      darkFill: Color(0xFF231812),
      lightFill: Color(0xFFFFF7ED),
    ),
    SenderColorStyle(
      accent: Color(0xFFEC4899),
      darkFill: Color(0xFF22131E),
      lightFill: Color(0xFFFDF2F8),
    ),
  ];

  static SenderColorStyle forSender(String senderName) {
    final normalized = senderName.trim().toLowerCase();
    if (normalized.isEmpty) return _deviceStyles.first;
    var hash = 2166136261;
    for (final unit in normalized.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7FFFFFFF;
    }
    return _deviceStyles[hash % _deviceStyles.length];
  }
}
