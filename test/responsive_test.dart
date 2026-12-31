import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tubes_pijat_tunanetra/api.dart';
import 'package:tubes_pijat_tunanetra/customer.dart';
import 'package:tubes_pijat_tunanetra/mitra.dart';
import 'package:tubes_pijat_tunanetra/screens/accessibility_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/address_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/assistance_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/booking_confirm_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/booking_schedule_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/booking_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/companion_list_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/companion_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/cover_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/customer_home_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/home_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/login_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/order_list_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/order_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/register_choice_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/register_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/review_screen.dart';
import 'package:tubes_pijat_tunanetra/theme.dart';
import 'package:tubes_pijat_tunanetra/widgets.dart';

import 'fake_api.dart';
import 'fonts.dart';

const sizes = [
  Size(320, 568),
  Size(360, 800),
  Size(800, 360),
  Size(700, 1000),
  Size(1024, 700),
  Size(1440, 900),
];

const statuses = [
  'menunggu',
  'diterima',
  'perjalanan',
  'selesai',
  'ditolak',
  'dibatalkan',
];

late Booking booking;
late FakeApi api;

final screens = <String, Widget Function()>{
  'cover': () => const CoverScreen(),
  'pilih peran': () => const RegisterChoiceScreen(),
  'register mitra': () => const RegisterScreen(role: Role.mitra),
  'register pelanggan': () => const RegisterScreen(role: Role.pelanggan),
  'login': () => const LoginScreen(),
  'beranda': () => const HomeScreen(),
  'beranda pelanggan': () => const CustomerHomeScreen(),
  'pesanan pelanggan': () => const CustomerHomeScreen(initialTab: 1),
  'riwayat': () => const CustomerHomeScreen(initialTab: 2),
  'profil pelanggan': () => const CustomerHomeScreen(initialTab: 3),
  'alamat': () => const AddressScreen(),
  'pilih jadwal': () => const BookingScheduleScreen(draft: BookingDraft()),
  'konfirmasi': () => const BookingConfirmScreen(draft: BookingDraft()),
  for (final (i, status) in statuses.indexed)
    'pantau $status': () => BookingScreen(id: i + 1),
  'ulasan': () => ReviewScreen(booking: booking),
  'daftar pesanan': () => const OrderListScreen(),
  for (final (i, status) in statuses.indexed)
    'pesanan $status': () => OrderScreen(id: i + 1),
  'pesanan tidak ada': () => const OrderScreen(id: 99),
  'bantuan pendamping': () => const AssistanceScreen(),
  'bantuan tanpa pendamping': () {
    api.companions.clear();
    return const AssistanceScreen();
  },
  'kelola pendamping': () => const CompanionListScreen(),
  'pendamping baru': () => const CompanionScreen(),
  'ubah pendamping': () => const CompanionScreen(id: 1),
  'aksesibilitas': () => const AccessibilityScreen(),
  'jadwal': () => const HomeScreen(initialTab: 1),
  'pendapatan': () => const HomeScreen(initialTab: 2),
  'profil': () => const HomeScreen(initialTab: 3),
};

/// [back]: layar dibuka di atas layar lain, jadi tombol kembali ikut tampil.
Future<void> open(
  WidgetTester tester,
  Widget screen,
  Size size,
  double scale, {
  bool back = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  final nav = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      navigatorKey: nav,
      theme: buildTheme(),
      home: const SizedBox(),
    ),
  );
  final route = MaterialPageRoute<void>(builder: (_) => screen);
  back
      ? nav.currentState!.push(route)
      : nav.currentState!.pushReplacement(route);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1500));
}

/// Buang layar supaya tidak ada timer yang tertinggal.
Future<void> close(WidgetTester tester) => tester.pumpWidget(const SizedBox());

void main() {
  setUpAll(loadAppFonts);
  setUp(() async {
    mitra = MitraStore();
    api = FakeApi(
      statuses: statuses,
      address:
          'Jl. Mengger Hilir No. 18, RT 04/RW 03, Sukapura. Pagar cokelat, '
          'dekat musala.',
    );
    for (var i = 1; i <= maxCompanions; i++) {
      api.companions.add({
        'id': i,
        'name': 'Rina Kusumawardhani',
        'relation': 'Kakak',
        'phone': '081234567890',
      });
    }
    apiClient = api.client;
    // Layar pemesanan dibuka dari beranda, jadi harganya sudah dimuat.
    customer = CustomerStore();
    await customer.refresh();
    booking = customer.history.first;
  });

  for (final MapEntry(key: name, value: build) in screens.entries) {
    testWidgets('$name muat di semua ukuran dan teks 200%', (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final size in sizes) {
        for (final scale in [1.0, 2.0]) {
          for (final back in [true, false]) {
            await open(tester, build(), size, scale, back: back);
            expect(tester.takeException(), isNull, reason: '$size x$scale');
          }
        }
      }
      await close(tester);
    });

    testWidgets('$name: target sentuh dan label', (tester) async {
      addTearDown(tester.view.reset);
      final handle = tester.ensureSemantics();
      await open(tester, build(), const Size(360, 800), 1);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await close(tester);
      handle.dispose();
    });
  }

  testWidgets('judul dan label tombol tidak terpotong di tengah kata', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final MapEntry(key: name, value: build) in screens.entries) {
      for (final size in [...sizes, const Size(840, 700)]) {
        for (final scale in [1.0, 1.5, 2.0]) {
          await open(tester, build(), size, scale);
          for (final e in [
            ...find.byType(DisplayTitle).evaluate(),
            ...find.byType(AppButton).evaluate(),
          ]) {
            final text = find.descendant(
              of: find.byWidget(e.widget),
              matching: find.byType(RichText),
            );
            final box = tester.renderObject<RenderParagraph>(text);
            // Lebar minimum = kata terpanjang.
            expect(
              box.getMinIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(box.constraints.maxWidth),
              reason: '$name $size x$scale: ${box.text.toPlainText()}',
            );
          }
        }
      }
    }
    await close(tester);
  });

  testWidgets('Tab mengikuti urutan isian, tidak meloncat ke tombol', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    await open(
      tester,
      const RegisterScreen(role: Role.mitra),
      const Size(360, 800),
      1,
    );
    await tester.tap(find.byType(TextFormField).at(2));
    await tester.pump();
    // Password, tombol tampilkan, lalu ulangi password.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final ulangi = tester.widget<EditableText>(find.byType(EditableText).at(3));
    expect(ulangi.focusNode.hasFocus, isTrue);
  });

  testWidgets('bar sistem tidak dihitung dua kali', (tester) async {
    addTearDown(tester.view.reset);
    for (final name in ['login', 'beranda']) {
      await open(tester, screens[name]!(), const Size(360, 800), 1);
      final before = tester.getSize(find.byType(PlumHeader)).height;
      tester.view.padding = const FakeViewPadding(top: 40, bottom: 48);
      await tester.pump();
      expect(tester.getSize(find.byType(PlumHeader)).height, before);
      expect(tester.getTopLeft(find.byType(PlumHeader)).dy, 40);
      tester.view.resetPadding();
    }
  });

  testWidgets('submit salah memindahkan fokus ke isian pertama yang salah', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    await open(tester, const LoginScreen(), const Size(360, 800), 1);
    await tester.tap(find.widgetWithText(TextButton, 'Masuk'));
    await tester.pump();
    final email = tester.widget<EditableText>(find.byType(EditableText).first);
    expect(email.focusNode.hasFocus, isTrue);

    // Error hilang setelah diperbaiki, tanpa submit ulang.
    expect(find.text('Masukkan email yang valid.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, 'a@b.co');
    await tester.pumpAndSettle();
    expect(find.text('Masukkan email yang valid.'), findsNothing);
    expect(find.text('Password wajib diisi.'), findsOneWidget);
  });

  // Dihitung dari token, bukan piksel: textContrastGuideline salah menilai
  // teks kecil karena mengukur tepi huruf yang di-antialias.
  test('pasangan warna lolos WCAG AA', () {
    double contrast(Color a, Color b) {
      final l = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (l[1] + 0.05) / (l[0] + 0.05);
    }

    addTearDown(() => AppColors.highContrast = false);
    for (final highContrast in [false, true]) {
      AppColors.highContrast = highContrast;
      final text = [
        (AppColors.ink, AppColors.background),
        (AppColors.ink, AppColors.plum50),
        (AppColors.onKunyit, AppColors.kunyit),
        (AppColors.inkMuted, AppColors.background),
        (AppColors.inkMuted, AppColors.surface),
        (AppColors.inkMuted, AppColors.plum50),
        (AppColors.plum, AppColors.background),
        (AppColors.plum, AppColors.plum50),
        (AppColors.onPlum, AppColors.plum),
        (AppColors.onPlum, AppColors.plumDark),
        (AppColors.plum, AppColors.surface),
        (AppColors.ink, AppColors.surface),
        (Colors.white, AppColors.header),
        (AppColors.plum100, AppColors.header),
        (AppColors.kunyit, AppColors.header),
        (AppColors.error, AppColors.background),
        (AppColors.error, AppColors.errorSoft),
      ];
      final nonText = [
        (AppColors.line, AppColors.background),
        (AppColors.line, AppColors.surface),
        (AppColors.line, AppColors.plum50),
        (AppColors.plum300, AppColors.header),
        (AppColors.focusOnPlum, AppColors.plum),
      ];
      for (final (fg, bg) in text) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '$fg $bg');
      }
      for (final (fg, bg) in nonText) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(3), reason: '$fg $bg');
      }
    }
  });
}
