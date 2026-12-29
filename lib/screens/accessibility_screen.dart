import 'package:flutter/material.dart';

import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';

/// Pengaturan aksesibilitas mitra. Perubahan langsung terlihat di layar ini.
class AccessibilityScreen extends StatelessWidget {
  const AccessibilityScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) => AppScreen(
      title: 'Pengaturan aksesibilitas',
      subtitle: 'Berlaku di semua layar sampai Anda keluar.',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const _TextSizeSlider(),
          const SizedBox(height: 4),
          _SettingToggle(
            title: 'Kontras tinggi',
            note: 'Latar hitam dengan teks terang',
            on: settings.highContrast,
            onTap: settings.toggleHighContrast,
          ),
          _SettingToggle(
            title: 'Panduan suara',
            note: 'Hasil aksi dibacakan pembaca layar HP Anda',
            on: settings.voice,
            onTap: settings.toggleVoice,
          ),
          _SettingToggle(
            title: 'Getaran',
            note: 'Tanda saat pesanan diterima atau ditolak',
            on: settings.vibration,
            onTap: settings.toggleVibration,
          ),
          const SizedBox(height: 4),
          const SoftPanel(
            title: 'Kecepatan suara',
            note: 'Diatur dari pembaca layar HP Anda, TalkBack atau VoiceOver.',
          ),
          const SoftPanel(title: 'Nada notifikasi', note: 'Belum tersedia'),
        ],
      ),
      actions: const [HelpButton()],
    ),
  );
}

class _TextSizeSlider extends StatelessWidget {
  const _TextSizeSlider();

  static String _percent(double v) => '${(v * 100).round()}%';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // Dibacakan lewat slider di bawah, jangan dua kali.
      ExcludeSemantics(
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          children: [
            Text('Ukuran teks', style: appText(18, weight: FontWeight.w700)),
            Text(
              _percent(settings.textScale),
              style: appText(
                18,
                weight: FontWeight.w700,
                color: AppColors.plum,
              ),
            ),
          ],
        ),
      ),
      MergeSemantics(
        child: Semantics(
          label: 'Ukuran teks',
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 8,
              activeTrackColor: AppColors.plum,
              inactiveTrackColor: AppColors.line,
              thumbColor: AppColors.plum,
              overlayColor: AppColors.line.withValues(alpha: 0.4),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
            ),
            child: Slider(
              value: settings.textScale,
              min: 1,
              max: 1.6,
              divisions: 3,
              semanticFormatterCallback: _percent,
              onChanged: settings.setTextScale,
            ),
          ),
        ),
      ),
    ],
  );
}

/// Sakelar satu baris. Keadaannya ditulis, tidak hanya lewat warna.
class _SettingToggle extends StatelessWidget {
  const _SettingToggle({
    required this.title,
    required this.note,
    required this.on,
    required this.onTap,
  });

  final String title;
  final String note;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    semanticLabel: '$title. $note',
    toggled: on,
    color: AppColors.surface,
    borderColor: AppColors.line,
    radius: AppRadius.card,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        spacing: 16,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: appText(18, weight: FontWeight.w700)),
                Text(note, style: appText(16, color: AppColors.inkMuted)),
                Text(
                  on ? 'Aktif' : 'Nonaktif',
                  style: appText(
                    16,
                    weight: FontWeight.w700,
                    color: AppColors.plum,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            on ? Icons.toggle_on : Icons.toggle_off_outlined,
            size: 48,
            color: on ? AppColors.plum : AppColors.line,
          ),
        ],
      ),
    ),
  );
}
