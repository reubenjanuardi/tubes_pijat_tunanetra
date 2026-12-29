import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme.dart';
import '../widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static const duration = Duration(seconds: 2);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(SplashScreen.duration, () {
      if (mounted) Navigator.of(context).pushReplacementNamed('/onboarding');
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DisplayTitle(
          'Pijat Tunanetra',
          size: 44,
          color: Colors.white,
          width: isTwoPane(context)
              ? MediaQuery.sizeOf(context).width / 2 - 48
              : null,
          screenTitle: true,
        ),
        const SizedBox(height: 12),
        Text(
          'Sentuhan profesional. Akses untuk semua.',
          style: appText(20, color: AppColors.plum100),
        ),
        const SizedBox(height: 32),
        Text(
          'Memuat aplikasi',
          style: appText(16, weight: FontWeight.w600, color: Colors.white),
        ),
      ],
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.header,
        body: SafeArea(
          child: isTwoPane(context)
              ? Row(
                  children: [
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: SizedBox.expand(child: _Press()),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: SizedBox(width: double.infinity, child: text),
                        ),
                      ),
                    ),
                  ],
                )
              : CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 160,
                                ),
                                child: const _Press(),
                              ),
                            ),
                            const SizedBox(height: 24),
                            text,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Satu tekanan: lingkaran menyebar sekali dari ikon tangan, lalu diam.
class _Press extends StatelessWidget {
  const _Press();

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: reduceMotion(context) ? 1 : 0, end: 1),
    duration: const Duration(milliseconds: 1100),
    curve: Curves.easeOutCubic,
    builder: (context, t, child) => CustomPaint(
      painter: PressureRingsPainter(progress: t),
      child: child,
    ),
    child: Center(
      child: Container(
        width: 88,
        height: 88,
        decoration: const BoxDecoration(
          color: AppColors.kunyit,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: SvgPicture.asset(
          'assets/icons/hand_heart.svg',
          width: 56,
          height: 56,
          excludeFromSemantics: true,
          colorFilter: const ColorFilter.mode(
            AppColors.onKunyit,
            BlendMode.srcIn,
          ),
        ),
      ),
    ),
  );
}
