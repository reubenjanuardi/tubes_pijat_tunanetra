import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets.dart';

class _Slide {
  const _Slide(this.image, this.touch, this.title, this.body);
  final String image;

  /// Titik sentuh di foto (0..1), tempat motif titik tekan digambar.
  final Offset touch;
  final String title;
  final String body;
}

const _slides = [
  _Slide(
    'assets/images/onboarding_1.jpg',
    Offset(0.61, 0.76), // tangan memegang handuk
    'Profesional, dekat Anda',
    'Terapis tunanetra terlatih hadir dengan keahlian dan layanan yang dapat Anda percaya.',
  ),
  _Slide(
    'assets/images/onboarding_2.jpg',
    Offset(0.42, 0.62), // meja pijat
    'Pesan sesuai kebutuhan',
    'Pilih layanan, jadwal dan tempat. Tinjau semuanya sebelum membayar.',
  ),
  _Slide(
    'assets/images/onboarding_3.jpg',
    Offset(0.47, 0.60), // tangan terapis
    'Terlatih dan terverifikasi',
    'Organisasi memeriksa sertifikat dan membantu koordinasi pendamping bila dibutuhkan.',
  ),
];

/// Ukuran asli semua foto onboarding.
const _photoSize = Size(1152, 928);

/// Onboarding 3 slide, lanjut ke pilih peran.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  final _scroll = ScrollController();
  // Menjaga halaman aktif saat layout berganti antara sempit dan lebar.
  final _pagesKey = GlobalKey();
  int _page = 0;

  bool get _isLast => _page == _slides.length - 1;

  void _finish() => Navigator.of(context).pushReplacementNamed('/register');

  void _next() {
    if (_isLast) return _finish();
    if (reduceMotion(context)) {
      return _controller.jumpToPage(_page + 1);
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Widget _pages(Widget Function(_Slide) page) => PageView.builder(
    key: _pagesKey,
    controller: _controller,
    itemCount: _slides.length,
    onPageChanged: (i) {
      setState(() => _page = i);
      // Layar pendek: judul halaman baru ada di atas, bukan di dekat tombol.
      if (_scroll.hasClients) _scroll.jumpTo(0);
    },
    itemBuilder: (context, i) => page(_slides[i]),
  );

  @override
  Widget build(BuildContext context) {
    final controls = _Controls(
      page: _page,
      nextLabel: _isLast ? 'Daftar atau masuk' : 'Lanjutkan',
      onNext: _next,
      onSkip: _isLast ? null : _finish,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.header,
        body: Builder(
          builder: (context) {
            final size = MediaQuery.sizeOf(context);
            if (isTwoPane(context)) {
              return Row(
                children: [
                  Expanded(child: _pages((s) => _Photo(slide: s))),
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeLeft: true,
                      child: SafeArea(
                        child: Center(
                          child: SingleChildScrollView(
                            controller: _scroll,
                            child: ContentColumn(
                              maxWidth: 480,
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Column(
                                spacing: 40,
                                children: [
                                  _SlideText(
                                    slide: _slides[_page],
                                    size: 44,
                                    width: math.min(size.width / 2, 480) - 40,
                                  ),
                                  controls,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }
            final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
            if (size.height < 560 * textScale) {
              // Teks besar atau layar pendek: semuanya dalam satu guliran.
              return SafeArea(
                top: false,
                child: SingleChildScrollView(
                  controller: _scroll,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 140 + MediaQuery.paddingOf(context).top,
                        child: _pages((s) => _Photo(slide: s)),
                      ),
                      ContentColumn(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Column(
                          spacing: 24,
                          children: [
                            _SlideText(slide: _slides[_page], size: 32),
                            controls,
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return Column(
              children: [
                Expanded(child: _pages((s) => _NarrowPage(slide: s))),
                SafeArea(
                  top: false,
                  child: ContentColumn(
                    padding: const EdgeInsets.only(top: 12, bottom: 24),
                    child: controls,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NarrowPage extends StatelessWidget {
  const _NarrowPage({required this.slide});
  final _Slide slide;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(
            // Foto mengisi sisa ruang setelah judul dan teks.
            height: math.max(
              140,
              box.maxHeight - MediaQuery.textScalerOf(context).scale(212),
            ),
            width: double.infinity,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppRadius.sheet),
              ),
              child: _Photo(slide: slide),
            ),
          ),
          ContentColumn(
            padding: const EdgeInsets.only(top: 24),
            child: _SlideText(slide: slide, size: 32),
          ),
        ],
      ),
    ),
  );
}

class _SlideText extends StatelessWidget {
  const _SlideText({required this.slide, required this.size, this.width});
  final _Slide slide;
  final double size;
  final double? width;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      DisplayTitle(
        slide.title,
        size: size,
        color: Colors.white,
        width: width,
        screenTitle: true,
      ),
      const SizedBox(height: 12),
      Text(slide.body, style: appText(17, color: AppColors.plum100)),
    ],
  );
}

/// Foto memenuhi bidang, dengan motif titik tekan tepat di titik sentuhnya.
class _Photo extends StatelessWidget {
  const _Photo({required this.slide});
  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    // Pusatkan potongan foto ke arah titik sentuh, tapi sisakan wajah.
    final align = Alignment(slide.touch.dx * 2 - 1, -0.2);
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final scale = math.max(
          size.width / _photoSize.width,
          size.height / _photoSize.height,
        );
        final photo = _photoSize * scale;
        final offset = align.alongOffset(
          Offset(size.width - photo.width, size.height - photo.height),
        );
        final center =
            offset +
            Offset(slide.touch.dx * photo.width, slide.touch.dy * photo.height);
        final radius = size.shortestSide * 0.17;
        // Foto terlalu pendek: titik sentuhnya terpotong, motif tidak digambar.
        final fits = center.dy + radius <= size.height;
        return CustomPaint(
          foregroundPainter: fits
              ? PressureRingsPainter(center: center, radius: radius)
              : null,
          child: Image.asset(
            slide.image,
            width: size.width,
            height: size.height,
            fit: BoxFit.cover,
            alignment: align,
            excludeFromSemantics: true,
          ),
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.page,
    required this.nextLabel,
    required this.onNext,
    required this.onSkip,
  });

  final int page;
  final String nextLabel;
  final VoidCallback onNext;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final next = AppButton(
      label: nextLabel,
      style: AppButtonStyle.accent,
      onPressed: onNext,
    );
    final skip = onSkip == null
        ? null
        : AppButton(
            label: 'Lewati',
            style: AppButtonStyle.quiet,
            onPressed: onSkip,
          );
    return LayoutBuilder(
      builder: (context, box) {
        // Berdampingan hanya bila kedua label muat dalam satu baris.
        final sideBySide =
            box.maxWidth >= MediaQuery.textScalerOf(context).scale(280);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 20,
          children: [
            Semantics(
              liveRegion: true,
              label:
                  'Halaman ${page + 1} dari ${_slides.length}: ${_slides[page].title}',
              child: Row(
                spacing: 8,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    Container(
                      width: i == page ? 40 : 16,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == page ? AppColors.kunyit : AppColors.plum300,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
            // Susunan dan key tetap sama di semua halaman, supaya tombol yang
            // sedang fokus tidak dibuat ulang saat "Lewati" hilang.
            if (sideBySide)
              Row(
                spacing: 12,
                children: [
                  if (skip != null) Expanded(flex: 2, child: skip),
                  Expanded(key: const ValueKey('next'), flex: 3, child: next),
                ],
              )
            else
              Column(spacing: 12, children: [next, ?skip]),
          ],
        );
      },
    );
  }
}
