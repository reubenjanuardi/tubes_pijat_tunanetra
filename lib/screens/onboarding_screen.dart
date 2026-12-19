import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';

class _Slide {
  const _Slide(this.image, this.title, this.body);
  final String image;
  final String title;
  final String body;
}

const _slides = [
  _Slide(
    'assets/images/onboarding_1.jpg',
    'Profesional, dekat Anda',
    'Terapis tunanetra terlatih hadir dengan keahlian dan layanan yang dapat Anda percaya.',
  ),
  _Slide(
    'assets/images/onboarding_2.jpg',
    'Pesan sesuai kebutuhan',
    'Pilih layanan, jadwal dan tempat. Tinjau semuanya sebelum membayar.',
  ),
  _Slide(
    'assets/images/onboarding_3.jpg',
    'Terlatih dan terverifikasi',
    'Organisasi memeriksa sertifikat dan membantu koordinasi pendamping bila dibutuhkan.',
  ),
];

/// Onboarding 3 slide "Selamat datang", lanjut ke register mitra.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  bool get _isLast => _page == _slides.length - 1;

  void _finish() => Navigator.of(context).pushReplacementNamed('/register');

  void _next() {
    if (_isLast) return _finish();
    _controller.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Selamat datang',
      body: PageView.builder(
        controller: _controller,
        itemCount: _slides.length,
        onPageChanged: (i) => setState(() => _page = i),
        itemBuilder: (context, i) => _SlideView(slide: _slides[i], index: i),
      ),
      actions: [
        AppButton(label: _isLast ? 'Mulai' : 'Lanjutkan', onPressed: _next),
        AppButton(label: 'Lewati', secondary: true, onPressed: _finish),
      ],
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide, required this.index});

  final _Slide slide;
  final int index;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: contentPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              slide.image,
              height: 250,
              width: double.infinity,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(height: 12),
          Text(slide.title, style: appText(28, weight: FontWeight.w700)),
          const SizedBox(height: 12),
          Text(slide.body, style: appText(16, color: AppColors.ink600)),
          const SizedBox(height: 12),
          Semantics(
            label: 'Halaman ${index + 1} dari ${_slides.length}',
            child: Row(
              children: [
                for (var d = 0; d < _slides.length; d++) ...[
                  if (d > 0) const SizedBox(width: 8),
                  Container(
                    width: d == index ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: d == index ? AppColors.primary600 : AppColors.line,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
