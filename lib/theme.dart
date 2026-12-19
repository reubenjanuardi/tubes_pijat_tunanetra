import 'package:flutter/material.dart';

/// Design tokens. Struktur dari Figma "Pijat Tunanetra v1", warna mengikuti
/// tema inklusiva.id (hijau teal + emas, latar krem).
class AppColors {
  static const background = Color(0xFFF6F3EE); // krem
  static const surface = Colors.white; // kartu & input
  static const line = Color(0xFFE4DDD4);
  static const ink900 = Color(0xFF14312E);
  static const ink600 = Color(0xFF5E6E6A);
  static const primary50 = Color(0xFFE7F3F2);
  static const primary600 = Color(0xFF0F6E6B);
  static const primary700 = Color(0xFF0A4F4C);
  static const accent100 = Color(0xFFFBF3DE);
  static const accent600 = Color(0xFF8A6410);
  static const gold400 = Color(0xFFF3D48A);
  static const gold600 = Color(0xFFC4922A); // hanya border, kontras teks kurang
  static const highContrast = Colors.black;
}

class AppRadius {
  static const input = 12.0;
  static const button = 14.0;
  static const card = 16.0;
  static const sheet = 24.0;
}

const _font = 'PlusJakartaSans';

TextStyle appText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.ink900,
  double height = 1.45,
}) => TextStyle(
  fontFamily: _font,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
);

ThemeData buildTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: _font,
  scaffoldBackgroundColor: AppColors.background,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.primary600,
    primary: AppColors.primary600,
    surface: AppColors.surface,
  ),
);
