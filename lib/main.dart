import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api.dart';
import 'screens/customer_home_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/register_choice_screen.dart';
import 'screens/register_screen.dart';
import 'screens/splash_screen.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  // Di web, pohon semantics mati sampai diminta; pembaca layar butuh ini.
  if (kIsWeb) WidgetsBinding.instance.ensureSemantics();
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
      // Tanpa ini teks ditandai bahasa Inggris dan pembaca layar salah logat.
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Sesi hanya di memori, jadi refresh browser di /home pun mulai dari splash.
      onGenerateInitialRoutes: (_) => [
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/'),
          builder: (_) => const SplashScreen(),
        ),
      ],
      routes: {
        '/': (_) => const SplashScreen(),
        '/onboarding': (_) => const OnboardingScreen(),
        '/register': (_) => const RegisterChoiceScreen(),
        '/register/pelanggan': (_) =>
            const RegisterScreen(role: Role.pelanggan),
        '/register/mitra': (_) => const RegisterScreen(role: Role.mitra),
        '/login': (_) => const LoginScreen(),
        '/home': (_) => switch (session?.role) {
          Role.pelanggan => const CustomerHomeScreen(),
          Role.mitra => const HomeScreen(),
          null => const LoginScreen(),
        },
      },
    );
  }
}
