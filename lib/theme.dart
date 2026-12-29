import 'package:flutter/material.dart';

/// Design tokens "Terong dan kunyit". Alasan tiap pilihan ada di DESIGN.md.
class AppColors {
  static const background = Color(0xFFFBF8F6);
  static const surface = Colors.white;

  static const ink = Color(0xFF2B1428); // teks utama
  static const inkMuted = Color(0xFF6B5267); // teks pendukung

  static const plum = Color(0xFF5A2149); // header, tombol utama
  static const plumDark = Color(0xFF431636); // plum saat ditekan
  static const plum300 = Color(0xFFB48AA6); // garis di atas plum
  static const plum100 = Color(0xFFEBD6E3); // teks pendukung di atas plum
  static const plum50 = Color(0xFFF3E6EE); // panel lembut

  static const line = Color(0xFF9A6D8C); // border kontrol, kontras >= 3:1
  static const divider = Color(0xFFE3D3DD); // pemisah saja, bukan batas kontrol

  /// Aksen. Hanya dipakai di atas [plum]; di atas latar terang kontrasnya kurang.
  static const kunyit = Color(0xFFE3A008);

  static const error = Color(0xFFA3211C);
  static const errorSoft = Color(0xFFFCEBE8);
}

class AppRadius {
  static const input = 14.0;
  static const button = 16.0;
  static const card = 20.0;
  static const sheet = 28.0;
}

/// Layout dua panel: layar lebar, atau HP landscape yang terlalu pendek untuk
/// menumpuk header, konten dan tombol. Di bawah itu satu kolom, dibatasi 560.
bool isTwoPane(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width >= 840 || (size.width >= 600 && size.height < 480);
}

const _font = 'PlusJakartaSans';

TextStyle appText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.ink,
  double height = 1.45,
  double? letterSpacing,
}) => TextStyle(
  fontFamily: _font,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
  letterSpacing: letterSpacing,
);

/// Judul layar: besar, tebal, rapat.
TextStyle displayText(double size, {Color color = AppColors.ink}) => appText(
  size,
  weight: FontWeight.w700,
  color: color,
  height: 1.15,
  letterSpacing: -size * 0.02,
);

ThemeData buildTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: _font,
  scaffoldBackgroundColor: AppColors.background,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.plum,
    primary: AppColors.plum,
    surface: AppColors.surface,
    error: AppColors.error,
  ),
  textSelectionTheme: const TextSelectionThemeData(
    cursorColor: AppColors.plum,
    selectionColor: AppColors.plum100,
    selectionHandleColor: AppColors.plum,
  ),
);
