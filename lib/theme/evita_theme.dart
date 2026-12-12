import 'package:flutter/material.dart';

class EvitaThemeController {
  EvitaThemeController._();

  static final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(ThemeMode.system);

  static bool get isDark => mode.value == ThemeMode.dark;

  static bool get isSystem => mode.value == ThemeMode.system;

  static void setDark(bool value) {
    mode.value = value ? ThemeMode.dark : ThemeMode.light;
  }

  static void setSystem() {
    mode.value = ThemeMode.system;
  }
}

class EvitaPalette {
  const EvitaPalette({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.text,
    required this.mutedText,
    required this.primary,
    required this.secondary,
    required this.mint,
    required this.orange,
    required this.red,
    required this.border,
    required this.shadow,
  });

  final bool isDark;
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color text;
  final Color mutedText;
  final Color primary;
  final Color secondary;
  final Color mint;
  final Color orange;
  final Color red;
  final Color border;
  final Color shadow;

  static EvitaPalette of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? darkPalette : lightPalette;
  }

  static const darkPalette = EvitaPalette(
    isDark: true,
    background: Color(0xFF050914),
    surface: Color(0xFF0D1324),
    surfaceAlt: Color(0xFF151B2E),
    text: Color(0xFFF8FAFF),
    mutedText: Color(0xFFAEB6D4),
    primary: Color(0xFF7C4DFF),
    secondary: Color(0xFFA78BFA),
    mint: Color(0xFF17E7D6),
    orange: Color(0xFFFF8A3D),
    red: Color(0xFFFF5C7A),
    border: Color(0xFF2A3150),
    shadow: Color(0x99000000),
  );

  static const lightPalette = EvitaPalette(
    isDark: false,
    background: Color(0xFFFBFAFF),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF4F0FF),
    text: Color(0xFF171A33),
    mutedText: Color(0xFF68708E),
    primary: Color(0xFF6C5CE7),
    secondary: Color(0xFFA29BFE),
    mint: Color(0xFF00B894),
    orange: Color(0xFFFF8A00),
    red: Color(0xFFE85D75),
    border: Color(0xFFE7E2FF),
    shadow: Color(0x22000000),
  );
}

ThemeData evitaThemeData(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final palette = isDark ? EvitaPalette.darkPalette : EvitaPalette.lightPalette;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: palette.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: palette.primary,
      brightness: brightness,
      primary: palette.primary,
      secondary: palette.mint,
      surface: palette.surface,
      error: palette.red,
    ),
    fontFamily: 'Roboto',
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surfaceAlt,
      hintStyle: TextStyle(color: palette.mutedText),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: palette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: palette.primary, width: 1.5),
      ),
    ),
  );
}
