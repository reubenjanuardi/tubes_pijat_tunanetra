import 'dart:async';

import 'package:flutter/material.dart';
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
    return AppScreen(
      title: 'Pijat Tunanetra',
      body: Padding(
        padding: contentPadding,
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppColors.primary600,
                    borderRadius: BorderRadius.circular(AppRadius.sheet),
                  ),
                  alignment: Alignment.center,
                  child: SvgPicture.asset(
                    'assets/icons/hand_heart.svg',
                    width: 48,
                    height: 48,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Sentuhan profesional. Akses untuk semua.',
                  textAlign: TextAlign.center,
                  style: appText(28, weight: FontWeight.w700),
                ),
                const SizedBox(height: 24),
                Text(
                  'Pijat nyaman, bersama terapis terlatih.',
                  textAlign: TextAlign.center,
                  style: appText(16, color: AppColors.ink600),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent100,
                    border: Border.all(color: AppColors.highContrast),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/clock.svg',
                        width: 18,
                        height: 18,
                        colorFilter: const ColorFilter.mode(
                          AppColors.accent600,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Memuat aplikasi',
                        style: appText(
                          14,
                          weight: FontWeight.w600,
                          color: AppColors.accent600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Siap untuk pembaca layar dan panduan suara.',
                  textAlign: TextAlign.center,
                  style: appText(14, color: AppColors.ink600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
