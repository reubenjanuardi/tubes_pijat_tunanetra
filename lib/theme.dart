import 'package:flutter/material.dart';

/// Design tokens "Terong dan kunyit". Alasan tiap pilihan ada di DESIGN.md.
class AppColors {
  /// Kontras tinggi. Diatur lewat `settings`, jangan diubah langsung.
  static bool highContrast = false;

  static Color _pick(int normal, int contrast) =>
      Color(highContrast ? contrast : normal);

  static Color get background => _pick(0xFFFBF8F6, 0xFF000000);
  static Color get surface => _pick(0xFFFFFFFF, 0xFF141414);

  static Color get ink => _pick(0xFF2B1428, 0xFFFFFFFF); // teks utama
  static Color get inkMuted => _pick(0xFF6B5267, 0xFFE6D5E0); // pendukung

  static Color get plum => _pick(0xFF5A2149, 0xFFFFD1E6); // tombol utama
  static Color get plumDark => _pick(0xFF431636, 0xFFF2A9CB); // saat ditekan
  static Color get onPlum => _pick(0xFFFFFFFF, 0xFF000000); // teks di atas plum
  static Color get focusOnPlum => _pick(0xFFE3A008, 0xFF5A2149);
  static Color get plum50 => _pick(0xFFF3E6EE, 0xFF2E1A28); // panel lembut

  /// Bidang header. Isinya selalu terang: putih, [plum100], atau [kunyit].
  static Color get header => _pick(0xFF5A2149, 0xFF000000);
  static const headerDark = Color(0xFF431636); // tombol di header saat ditekan
  static const plum300 = Color(0xFFB48AA6); // garis di atas header
  static const plum100 = Color(0xFFEBD6E3); // teks pendukung di atas header

  /// Aksen. Hanya dipakai di atas [header]; di latar terang kontrasnya kurang.
  static const kunyit = Color(0xFFE3A008);
  static const onKunyit = Color(0xFF2B1428); // teks di atas kunyit

  // Border kontrol, kontras minimal 3:1
  static Color get line => _pick(0xFF9A6D8C, 0xFFB48AA6);
  // Pemisah saja, bukan batas kontrol
  static Color get divider => _pick(0xFFE3D3DD, 0xFF6B5267);

  static Color get error => _pick(0xFFA3211C, 0xFFFFB4AB);
  static Color get errorSoft => _pick(0xFFFCEBE8, 0xFF3B0B08);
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
  Color? color,
  double height = 1.45,
  double? letterSpacing,
}) => TextStyle(
  fontFamily: _font,
  fontSize: size,
  fontWeight: weight,
  color: color ?? AppColors.ink,
  height: height,
  letterSpacing: letterSpacing,
);

/// Judul layar: besar, tebal, rapat.
TextStyle displayText(double size, {Color? color}) => appText(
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
    brightness: AppColors.highContrast ? Brightness.dark : Brightness.light,
    primary: AppColors.plum,
    onPrimary: AppColors.onPlum,
    surface: AppColors.surface,
    error: AppColors.error,
  ),
  textSelectionTheme: TextSelectionThemeData(
    cursorColor: AppColors.plum,
    selectionColor: AppColors.plum100,
    selectionHandleColor: AppColors.plum,
  ),
);
