import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api.dart';
import 'customer.dart';
import 'screens/accessibility_screen.dart';
import 'screens/address_screen.dart';
import 'screens/assistance_screen.dart';
import 'screens/booking_confirm_screen.dart';
import 'screens/booking_schedule_screen.dart';
import 'screens/booking_screen.dart';
import 'screens/companion_list_screen.dart';
import 'screens/companion_screen.dart';
import 'screens/cover_screen.dart';
import 'screens/customer_home_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/order_list_screen.dart';
import 'screens/order_screen.dart';
import 'screens/register_choice_screen.dart';
import 'screens/register_screen.dart';
import 'screens/review_screen.dart';
import 'settings.dart';
import 'theme.dart';
import 'widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  // Di web, pohon semantics mati sampai diminta; pembaca layar butuh ini.
  if (kIsWeb) WidgetsBinding.instance.ensureSemantics();
  runApp(const PijatTunanetraApp());
}

/// Alur: cover, login, lalu beranda. Daftar akun dibuka dari login.
/// Di atas beranda, pelanggan punya layar pemesanan dan ulasan. Mitra punya layar
/// pesanan, pendamping dan aksesibilitas.
class PijatTunanetraApp extends StatefulWidget {
  const PijatTunanetraApp({super.key});

  @override
  State<PijatTunanetraApp> createState() => _PijatTunanetraAppState();
}

class _PijatTunanetraAppState extends State<PijatTunanetraApp> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    settings.addListener(_applySettings);
    onSessionExpired = (message) =>
        signOut(_navigator.currentContext!, message: message);
  }

  @override
  void dispose() {
    settings.removeListener(_applySettings);
    onSessionExpired = null;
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
      navigatorKey: _navigator,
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
      // Sesi hanya di memori, jadi refresh browser di /home pun mulai dari cover.
      onGenerateInitialRoutes: (_) => [
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/'),
          builder: (_) => const CoverScreen(),
        ),
      ],
      routes: {
        '/': (_) => const CoverScreen(),
        '/register': (_) => const RegisterChoiceScreen(),
        '/register/pelanggan': (_) =>
            const RegisterScreen(role: Role.pelanggan),
        '/register/mitra': (_) => const RegisterScreen(role: Role.mitra),
        '/login': (_) => const LoginScreen(),
        '/home': _home,
        '/pelanggan/alamat': (_) => const AddressScreen(),
        '/pelanggan/jadwal': _withArgument<BookingDraft>(
          (draft) => BookingScheduleScreen(draft: draft),
        ),
        '/pelanggan/konfirmasi': _withArgument<BookingDraft>(
          (draft) => BookingConfirmScreen(draft: draft),
        ),
        '/pelanggan/pesanan': _withArgument<int>((id) => BookingScreen(id: id)),
        '/pelanggan/ulasan': _withArgument<Booking>(
          (booking) => ReviewScreen(booking: booking),
        ),
        '/mitra/pesanan': (_) => const OrderListScreen(),
        '/mitra/pesanan/detail': _withArgument<int>(
          (id) => OrderScreen(id: id),
        ),
        '/mitra/bantuan': (_) => const AssistanceScreen(),
        '/mitra/pendamping': (_) => const CompanionListScreen(),
        '/mitra/pendamping/baru': (_) => const CompanionScreen(),
        '/mitra/pendamping/ubah': _withArgument<int>(
          (id) => CompanionScreen(id: id),
        ),
        '/mitra/aksesibilitas': (_) => const AccessibilityScreen(),
      },
    );
  }
}

/// Beranda sesuai peran. Argumen route (opsional): tab yang langsung dibuka,
/// dan hari di tab Jadwal mitra.
Widget _home(BuildContext context) {
  final (tab, day) = switch (ModalRoute.of(context)?.settings.arguments) {
    (final int tab, final int day) => (tab, day),
    _ => (0, 0),
  };
  return switch (session?.role) {
    Role.pelanggan => CustomerHomeScreen(initialTab: tab),
    Role.mitra => HomeScreen(initialTab: tab, initialDay: day),
    null => const LoginScreen(),
  };
}

/// Layar yang butuh argumen. Tanpa argumen, misalnya karena alamatnya diketik
/// di browser, beranda yang dibuka.
WidgetBuilder _withArgument<T>(Widget Function(T argument) build) =>
    (context) => switch (ModalRoute.of(context)?.settings.arguments) {
      final T argument => build(argument),
      _ => _home(context),
    };
