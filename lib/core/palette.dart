import 'package:flutter/material.dart';

/// Warm, hand-painted looking palette. [CozyPalette.contrast] is a
/// high-contrast alternative used by the accessibility setting.
@immutable
class CozyPalette {
  const CozyPalette({
    required this.cream,
    required this.ink,
    required this.inkSoft,
    required this.primary,
    required this.primaryDark,
    required this.accent,
    required this.carrot,
    required this.star,
    required this.crystal,
    required this.danger,
    required this.grass,
    required this.forest,
    required this.wood,
    required this.stone,
    required this.sky,
    required this.night,
    required this.outline,
    required this.borderWidth,
  });

  final Color cream;
  final Color ink;
  final Color inkSoft;
  final Color primary;
  final Color primaryDark;
  final Color accent;
  final Color carrot;
  final Color star;
  final Color crystal;
  final Color danger;
  final Color grass;
  final Color forest;
  final Color wood;
  final Color stone;
  final Color sky;
  final Color night;
  final Color outline;
  final double borderWidth;

  static const CozyPalette normal = CozyPalette(
    cream: Color(0xFFFFF7E8),
    ink: Color(0xFF3A3226),
    inkSoft: Color(0xFF6E6252),
    primary: Color(0xFF2F8F6F),
    primaryDark: Color(0xFF1D5F49),
    accent: Color(0xFFE7A93C),
    carrot: Color(0xFFF08A3C),
    star: Color(0xFFFFD166),
    crystal: Color(0xFF7FC8F8),
    danger: Color(0xFFD9534F),
    grass: Color(0xFF6FBF73),
    forest: Color(0xFF2C6E54),
    wood: Color(0xFF9C6B4A),
    stone: Color(0xFF9AA5A0),
    sky: Color(0xFFBFE3D6),
    night: Color(0xFF243B55),
    outline: Color(0xFF3A3226),
    borderWidth: 2,
  );

  static const CozyPalette contrast = CozyPalette(
    cream: Color(0xFFFFFFFF),
    ink: Color(0xFF000000),
    inkSoft: Color(0xFF1F1F1F),
    primary: Color(0xFF00432C),
    primaryDark: Color(0xFF002418),
    accent: Color(0xFF7A4A00),
    carrot: Color(0xFFA63E00),
    star: Color(0xFF6B4E00),
    crystal: Color(0xFF003F6B),
    danger: Color(0xFF8B0000),
    grass: Color(0xFF1E5B22),
    forest: Color(0xFF0F3A1A),
    wood: Color(0xFF5A3A22),
    stone: Color(0xFF4A4A4A),
    sky: Color(0xFF000000),
    night: Color(0xFF000000),
    outline: Color(0xFF000000),
    borderWidth: 3,
  );

  static CozyPalette of(bool highContrast) =>
      highContrast ? contrast : normal;

  ThemeData toTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: primary,
      onPrimary: cream,
      secondary: accent,
      onSecondary: ink,
      surface: cream,
      onSurface: ink,
      error: danger,
      onError: cream,
      outline: outline,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: cream,
      splashFactory: InkSparkle.splashFactory,
      textTheme: Typography.material2021().black.apply(
            bodyColor: ink,
            displayColor: ink,
          ),
      iconTheme: IconThemeData(color: ink),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: cream,
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
          textStyle: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: outline, width: borderWidth),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          backgroundColor: cream,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          side: BorderSide(color: outline, width: borderWidth),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? cream : inkSoft,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? primary : cream,
        ),
        trackOutlineColor: WidgetStateProperty.all(outline),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: cream,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.2),
      ),
      dividerTheme: DividerThemeData(color: outline.withValues(alpha: 0.25)),
    );
  }
}
