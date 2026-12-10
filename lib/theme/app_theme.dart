import 'package:flutter/material.dart';

/// App palette built around the primary (#3DCA10) and secondary (#9D10CA)
/// colors, deriving dark translucent surface washes from the primary color's hue
/// while keeping purple accents vibrant and legible.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF3DCA10);
  static const Color secondary = Color(0xFF9D10CA);

  static final HSLColor _primaryHsl = HSLColor.fromColor(primary);
  static final HSLColor _secondaryHsl = HSLColor.fromColor(secondary);

  /// Produces a color sharing the exact hue of [primary] with custom
  /// saturation, lightness, and opacity so overlays blend naturally with
  /// the background photo.
  static Color primaryHueTone({
    double opacity = 1.0,
    double? saturation,
    double? lightness,
  }) {
    return _primaryHsl
        .withSaturation((saturation ?? _primaryHsl.saturation).clamp(0.0, 1.0))
        .withLightness((lightness ?? _primaryHsl.lightness).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: opacity.clamp(0.0, 1.0));
  }

  /// Produces a color sharing the exact hue of [secondary] (#9D10CA).
  static Color secondaryHueTone({
    double opacity = 1.0,
    double? saturation,
    double? lightness,
  }) {
    return _secondaryHsl
        .withSaturation((saturation ?? _secondaryHsl.saturation).clamp(0.0, 1.0))
        .withLightness((lightness ?? _secondaryHsl.lightness).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: opacity.clamp(0.0, 1.0));
  }

  /// Luminous purple tint derived from #9D10CA so purple text and icons
  /// remain crisp and unmistakable over the dark backdrop.
  static Color get secondaryBright =>
      secondaryHueTone(opacity: 1.0, saturation: 0.88, lightness: 0.70);

  /// Flat dark translucent primary-hue overlay laid over `main bg.jpg`.
  static Color get bgOverlay =>
      primaryHueTone(opacity: 0.80, saturation: 0.62, lightness: 0.055);
  static Color get sheetWash =>
      primaryHueTone(opacity: 0.96, saturation: 0.54, lightness: 0.06);
  static Color get hairline =>
      primaryHueTone(opacity: 0.26, saturation: 0.58, lightness: 0.62);

  static const Color textPrimary = Color(0xFFF6FFF2);
  static const Color textSecondary = Color(0xFFCDE9C2);
  static const Color textMuted = Color(0xFF98BD8B);
  static const Color warning = Color(0xFFFFB74D);
  static const Color danger = Color(0xFFFF6B7A);
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      surface: Colors.transparent,
      onPrimary: Color(0xFF071A02),
      onSecondary: Colors.white,
      onSurface: AppColors.textPrimary,
    ),
    scaffoldBackgroundColor: Colors.transparent,
    dividerColor: AppColors.hairline,
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontSize: 44,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.2,
        color: AppColors.textPrimary,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: AppColors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: AppColors.textMuted,
      ),
    ),
  );
}
