import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// Pengaturan aksesibilitas. Berlaku di semua layar.
// shortcut: hanya di memori dan kembali ke awal saat keluar. Simpan di
// perangkat bila pengaturan harus bertahan.
class AppSettings extends ChangeNotifier {
  double textScale = 1;
  bool voice = true;
  bool vibration = true;

  bool get highContrast => AppColors.highContrast;

  void setTextScale(double v) {
    textScale = v;
    notifyListeners();
  }

  void toggleHighContrast() {
    AppColors.highContrast = !AppColors.highContrast;
    notifyListeners();
  }

  void toggleVoice() {
    voice = !voice;
    notifyListeners();
  }

  void toggleVibration() {
    vibration = !vibration;
    notifyListeners();
  }

  void reset() {
    textScale = 1;
    voice = true;
    vibration = true;
    AppColors.highContrast = false;
    notifyListeners();
  }

  /// Ukuran teks dari HP dikali pilihan di aplikasi. Hasilnya dibatasi 200%,
  /// kecuali HP sendiri sudah meminta lebih besar.
  TextScaler scalerFrom(TextScaler system) {
    if (textScale == 1) return system;
    final base = system.scale(16) / 16;
    return TextScaler.linear(math.min(base * textScale, math.max(base, 2)));
  }

  /// Dua getaran pendek: pesanan diterima.
  Future<void> vibrateAccepted() async {
    if (!vibration) return;
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await HapticFeedback.mediumImpact();
  }

  /// Satu getaran panjang: pesanan ditolak.
  Future<void> vibrateRejected() async {
    if (vibration) await HapticFeedback.vibrate();
  }
}

final settings = AppSettings();
