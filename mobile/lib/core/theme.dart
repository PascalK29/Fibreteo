import 'package:flutter/material.dart';

class MoovColors {
  static const Color navy = Color(0xFF0A1E46);
  static const Color blue = Color(0xFF0062D1);
  static const Color orange = Color(0xFFFF6B00);
  static const Color background = Color(0xFFF6F8FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE5EAF2);
  static const Color muted = Color(0xFF64748B);

  static const Color weatherGreen = Color(0xFF16A34A);
  static const Color weatherOrange = Color(0xFFF59E0B);
  static const Color weatherRed = Color(0xFFDC2626);

  static Color forWeather(String status) {
    switch (status.toUpperCase()) {
      case 'RED':
        return weatherRed;
      case 'ORANGE':
        return weatherOrange;
      default:
        return weatherGreen;
    }
  }

  static String labelForWeather(String status) {
    switch (status.toUpperCase()) {
      case 'RED':
        return 'Risque de panne';
      case 'ORANGE':
        return 'Débit réduit';
      default:
        return 'Bonne qualité';
    }
  }
}

ThemeData buildMoovTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: MoovColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: MoovColors.blue,
      primary: MoovColors.blue,
      secondary: MoovColors.orange,
      surface: MoovColors.surface,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: MoovColors.surface,
      foregroundColor: MoovColors.navy,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: MoovColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: MoovColors.border),
      ),
    ),
  );
}
