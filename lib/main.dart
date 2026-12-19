import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/register_choice_screen.dart';
import 'screens/register_screen.dart';
import 'screens/splash_screen.dart';
import 'theme.dart';

void main() {
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  runApp(const PijatTunanetraApp());
}

/// Alur: splash -> onboarding -> pilih peran & register -> login -> beranda.
class PijatTunanetraApp extends StatelessWidget {
  const PijatTunanetraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pijat Tunanetra',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashScreen(),
        '/onboarding': (_) => const OnboardingScreen(),
        '/register': (_) => const RegisterChoiceScreen(),
        '/register/pelanggan': (_) => const RegisterScreen(mitra: false),
        '/register/mitra': (_) => const RegisterScreen(mitra: true),
        '/login': (_) => const LoginScreen(),
        '/home': (_) => const HomeScreen(),
      },
    );
  }
}
