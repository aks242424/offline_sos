import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Solid surface, text, border, and semantic color tokens for Dark & Light themes.
@immutable
class OfflineSosColors extends ThemeExtension<OfflineSosColors> {
  final Color scaffold;
  final Color surface;
  final Color surfaceSecondary;
  final Color surfaceElevated;
  final Color surfaceMuted;
  final Color surfaceInput;
  final Color border;
  final Color borderSubtle;
  final Color borderStrong;
  final Color shadow;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textHint;
  final Color emptyIcon;
  final Color accent;
  final Color accentHighlight;
  final Color accentSoft;
  final Color info;
  final Color infoFill;
  final Color infoButton;
  final Color success;
  final Color warning;
  final Color danger;
  final Color directCardStart;
  final Color directCardEnd;
  final Color directSelectedStart;
  final Color directSelectedEnd;
  final Color directIconBg;
  final Color subTabInactiveText;
  final Color badgeBackdrop;
  final double tagDarkenFactor;

  const OfflineSosColors({
    required this.scaffold,
    required this.surface,
    required this.surfaceSecondary,
    required this.surfaceElevated,
    required this.surfaceMuted,
    required this.surfaceInput,
    required this.border,
    required this.borderSubtle,
    required this.borderStrong,
    required this.shadow,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textHint,
    required this.emptyIcon,
    required this.accent,
    required this.accentHighlight,
    required this.accentSoft,
    required this.info,
    required this.infoFill,
    required this.infoButton,
    required this.success,
    required this.warning,
    required this.danger,
    required this.directCardStart,
    required this.directCardEnd,
    required this.directSelectedStart,
    required this.directSelectedEnd,
    required this.directIconBg,
    required this.subTabInactiveText,
    required this.badgeBackdrop,
    required this.tagDarkenFactor,
  });

  static const OfflineSosColors dark = OfflineSosColors(
    scaffold: Color(0xFF0E1118),
    surface: Color(0xFF171C28),
    surfaceSecondary: Color(0xFF1F2536),
    surfaceElevated: Color(0xFF252C40),
    surfaceMuted: Color(0xFF1E2434),
    surfaceInput: Color(0xFF121622),
    border: Color(0xFF2B3246),
    borderSubtle: Color(0xFF23293B),
    borderStrong: Color(0xFF3E4760),
    shadow: Color(0xFF07090D),
    textPrimary: Color(0xFFF5F6FA),
    textSecondary: Color(0xFFA8B0C2),
    textMuted: Color(0xFF7B8499),
    textHint: Color(0xFF5D657A),
    emptyIcon: Color(0xFF3E465C),
    accent: Color(0xFFFF512F),
    accentHighlight: Color(0xFFFF7043),
    accentSoft: Color(0xFF331D20),
    info: Color(0xFF25B9F0),
    infoFill: Color(0xFF172D3E),
    infoButton: Color(0xFF0284C7),
    success: Color(0xFF20D879),
    warning: Color(0xFFFFC857),
    danger: Color(0xFFFF4545),
    directCardStart: Color(0xFF171C28),
    directCardEnd: Color(0xFF1F2536),
    directSelectedStart: Color(0xFF182C42),
    directSelectedEnd: Color(0xFF142133),
    directIconBg: Color(0xFF252C40),
    subTabInactiveText: Color(0xFFA8B0C2),
    badgeBackdrop: Color(0xFF141824),
    tagDarkenFactor: 0.0,
  );

  static const OfflineSosColors light = OfflineSosColors(
    scaffold: Color(0xFFF1F4F9),
    surface: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFE9EEF5),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFE1E7F0),
    surfaceInput: Color(0xFFF5F7FB),
    border: Color(0xFFD2DBE8),
    borderSubtle: Color(0xFFE4EAF2),
    borderStrong: Color(0xFFB3C0D4),
    shadow: Color(0xFFD5DCE8),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    textHint: Color(0xFF94A3B8),
    emptyIcon: Color(0xFFCBD5E1),
    accent: Color(0xFFFF512F),
    accentHighlight: Color(0xFFFF7043),
    accentSoft: Color(0xFFFFEAE4),
    info: Color(0xFF0284C7),
    infoFill: Color(0xFFE0F2FE),
    infoButton: Color(0xFF0284C7),
    success: Color(0xFF16A34A),
    warning: Color(0xFFD97706),
    danger: Color(0xFFDC2626),
    directCardStart: Colors.white,
    directCardEnd: Color(0xFFF8FAFC),
    directSelectedStart: Color(0xFFE0F2FE),
    directSelectedEnd: Color(0xFFBAE6FD),
    directIconBg: Color(0xFFE9EEF5),
    subTabInactiveText: Color(0xFF475569),
    badgeBackdrop: Color(0xFFE2E8F0),
    tagDarkenFactor: 0.22,
  );

  Color readableTagColor(Color base) {
    if (tagDarkenFactor <= 0.0) return base;
    return Color.lerp(base, Colors.black, tagDarkenFactor) ?? base;
  }

  /// Returns an opaque solid tint blended from the active surface color.
  Color solidTint(Color target, [double strength = 0.14]) =>
      Color.lerp(surface, target, strength) ?? surface;

  /// Returns an opaque solid border color blended from the active surface.
  Color solidBorder(Color target, [double strength = 0.42]) =>
      Color.lerp(surface, target, strength) ?? border;

  @override
  OfflineSosColors copyWith({
    Color? scaffold,
    Color? surface,
    Color? surfaceSecondary,
    Color? surfaceElevated,
    Color? surfaceMuted,
    Color? surfaceInput,
    Color? border,
    Color? borderSubtle,
    Color? borderStrong,
    Color? shadow,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textHint,
    Color? emptyIcon,
    Color? accent,
    Color? accentHighlight,
    Color? accentSoft,
    Color? info,
    Color? infoFill,
    Color? infoButton,
    Color? success,
    Color? warning,
    Color? danger,
    Color? directCardStart,
    Color? directCardEnd,
    Color? directSelectedStart,
    Color? directSelectedEnd,
    Color? directIconBg,
    Color? subTabInactiveText,
    Color? badgeBackdrop,
    double? tagDarkenFactor,
  }) {
    return OfflineSosColors(
      scaffold: scaffold ?? this.scaffold,
      surface: surface ?? this.surface,
      surfaceSecondary: surfaceSecondary ?? this.surfaceSecondary,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      surfaceInput: surfaceInput ?? this.surfaceInput,
      border: border ?? this.border,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      shadow: shadow ?? this.shadow,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textHint: textHint ?? this.textHint,
      emptyIcon: emptyIcon ?? this.emptyIcon,
      accent: accent ?? this.accent,
      accentHighlight: accentHighlight ?? this.accentHighlight,
      accentSoft: accentSoft ?? this.accentSoft,
      info: info ?? this.info,
      infoFill: infoFill ?? this.infoFill,
      infoButton: infoButton ?? this.infoButton,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      directCardStart: directCardStart ?? this.directCardStart,
      directCardEnd: directCardEnd ?? this.directCardEnd,
      directSelectedStart: directSelectedStart ?? this.directSelectedStart,
      directSelectedEnd: directSelectedEnd ?? this.directSelectedEnd,
      directIconBg: directIconBg ?? this.directIconBg,
      subTabInactiveText: subTabInactiveText ?? this.subTabInactiveText,
      badgeBackdrop: badgeBackdrop ?? this.badgeBackdrop,
      tagDarkenFactor: tagDarkenFactor ?? this.tagDarkenFactor,
    );
  }

  @override
  OfflineSosColors lerp(ThemeExtension<OfflineSosColors>? other, double t) {
    if (other is! OfflineSosColors) return this;
    return OfflineSosColors(
      scaffold: Color.lerp(scaffold, other.scaffold, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSecondary:
          Color.lerp(surfaceSecondary, other.surfaceSecondary, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      surfaceInput: Color.lerp(surfaceInput, other.surfaceInput, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textHint: Color.lerp(textHint, other.textHint, t)!,
      emptyIcon: Color.lerp(emptyIcon, other.emptyIcon, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentHighlight: Color.lerp(accentHighlight, other.accentHighlight, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoFill: Color.lerp(infoFill, other.infoFill, t)!,
      infoButton: Color.lerp(infoButton, other.infoButton, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      directCardStart: Color.lerp(directCardStart, other.directCardStart, t)!,
      directCardEnd: Color.lerp(directCardEnd, other.directCardEnd, t)!,
      directSelectedStart:
          Color.lerp(directSelectedStart, other.directSelectedStart, t)!,
      directSelectedEnd:
          Color.lerp(directSelectedEnd, other.directSelectedEnd, t)!,
      directIconBg: Color.lerp(directIconBg, other.directIconBg, t)!,
      subTabInactiveText:
          Color.lerp(subTabInactiveText, other.subTabInactiveText, t)!,
      badgeBackdrop: Color.lerp(badgeBackdrop, other.badgeBackdrop, t)!,
      tagDarkenFactor:
          lerpDouble(tagDarkenFactor, other.tagDarkenFactor, t) ??
          tagDarkenFactor,
    );
  }
}

class OfflineSosTheme {
  static const Color accent = Color(0xFFFF512F);
  static const Color accentHighlight = Color(0xFFFF7043);
  static const double cardRadius = 20.0;
  static const double buttonRadius = 18.0;

  static ThemeData get dark => _buildTheme(
    brightness: Brightness.dark,
    colors: OfflineSosColors.dark,
    appBarBg: const Color(0xFF0B0D13),
    secondary: const Color(0xFF25B9F0),
  );

  static ThemeData get light => _buildTheme(
    brightness: Brightness.light,
    colors: OfflineSosColors.light,
    appBarBg: const Color(0xFFF3F6FB),
    secondary: const Color(0xFF0284C7),
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required OfflineSosColors colors,
    required Color appBarBg,
    required Color secondary,
  }) {
    final isDarkMode = brightness == Brightness.dark;
    final colorScheme = isDarkMode
        ? ColorScheme.dark(
            primary: colors.accent,
            secondary: secondary,
            surface: colors.surface,
            onSurface: colors.textPrimary,
            error: colors.danger,
          )
        : ColorScheme.light(
            primary: colors.accent,
            secondary: secondary,
            surface: colors.surface,
            onSurface: colors.textPrimary,
            error: colors.danger,
          );

    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: colors.scaffold,
      colorScheme: colorScheme,
      dividerColor: colors.border,
      cardTheme: CardThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBg,
        foregroundColor: colors.textPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: colors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: TextStyle(
          color: colors.textSecondary,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: colors.surface,
        showDragHandle: true,
        dragHandleColor: colors.borderStrong,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surfaceMuted,
        selectedColor: colors.infoFill,
        side: BorderSide(color: colors.border),
        checkmarkColor: colors.accent,
        labelStyle: TextStyle(
          color: colors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          color: colors.info,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: TextStyle(color: colors.textSecondary),
        hintStyle: TextStyle(color: colors.textHint),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: colors.borderStrong),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: colors.accent, width: 1.5),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colors.accent;
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: BorderSide(color: colors.borderStrong, width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return colors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colors.accent;
          return colors.surfaceMuted;
        }),
        trackOutlineColor: WidgetStateProperty.all(colors.border),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: colors.accent,
        inactiveTrackColor: colors.surfaceMuted,
        thumbColor: colors.accent,
        overlayColor: colors.accent.withValues(alpha: 0.16),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor:
            isDarkMode ? const Color(0xFF222838) : const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(
          color: Color(0xFFF5F6FA),
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      extensions: [colors],
    );
  }

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static OfflineSosColors colorsOf(BuildContext context) =>
      Theme.of(context).extension<OfflineSosColors>() ??
      (isDark(context) ? OfflineSosColors.dark : OfflineSosColors.light);

  static Color scaffoldOf(BuildContext context) => colorsOf(context).scaffold;

  static Color surfaceOf(BuildContext context) => colorsOf(context).surface;

  static Color mutedSurfaceOf(BuildContext context) =>
      colorsOf(context).surfaceMuted;

  static Color borderOf(BuildContext context) => colorsOf(context).border;

  static Color textPrimaryOf(BuildContext context) =>
      colorsOf(context).textPrimary;

  static Color textSecondaryOf(BuildContext context) =>
      colorsOf(context).textSecondary;
}
