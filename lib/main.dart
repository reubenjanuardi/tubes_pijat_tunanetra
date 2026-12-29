import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api.dart';
import 'screens/accessibility_screen.dart';
import 'screens/assistance_screen.dart';
import 'screens/customer_home_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/order_list_screen.dart';
import 'screens/order_screen.dart';
import 'screens/register_choice_screen.dart';
import 'screens/register_screen.dart';
import 'screens/splash_screen.dart';
import 'settings.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  // Di web, pohon semantics mati sampai diminta; pembaca layar butuh ini.
  if (kIsWeb) WidgetsBinding.instance.ensureSemantics();
  runApp(const PijatTunanetraApp());
}

/// Alur: splash -> onboarding -> pilih peran & register -> login -> beranda.
/// Mitra punya layar pesanan, bantuan dan aksesibilitas di atas beranda.
class PijatTunanetraApp extends StatefulWidget {
  const PijatTunanetraApp({super.key});

  @override
  State<PijatTunanetraApp> createState() => _PijatTunanetraAppState();
}

class _PijatTunanetraAppState extends State<PijatTunanetraApp> {
  @override
  void initState() {
    super.initState();
    settings.addListener(_applySettings);
  }

  @override
  void dispose() {
    settings.removeListener(_applySettings);
    super.dispose();
  }

  /// Token warna bukan InheritedWidget, jadi semua widget dibangun ulang,
  /// termasuk layar yang sedang tertutup layar lain.
  void _applySettings() {
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    rebuild(context as Element);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pijat Tunanetra',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Kontras harus langsung berganti, tanpa warna campuran di tengahnya.
      themeAnimationDuration: Duration.zero,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: settings.scalerFrom(media.textScaler),
          ),
          child: child!,
        );
      },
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
        '/home': (context) => switch (session?.role) {
          Role.pelanggan => const CustomerHomeScreen(),
          // Argumen route (opsional): tab yang langsung dibuka.
          Role.mitra => HomeScreen(
            initialTab: ModalRoute.of(context)?.settings.arguments as int? ?? 0,
          ),
          null => const LoginScreen(),
        },
        '/mitra/pesanan': (_) => const OrderListScreen(),
        '/mitra/pesanan/detail': (context) =>
            OrderScreen(id: ModalRoute.of(context)!.settings.arguments! as int),
        '/mitra/bantuan': (_) => const AssistanceScreen(),
        '/mitra/aksesibilitas': (_) => const AccessibilityScreen(),
      },
    );
  }
}
