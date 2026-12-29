import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tubes_pijat_tunanetra/api.dart';
import 'package:tubes_pijat_tunanetra/main.dart';
import 'package:tubes_pijat_tunanetra/mitra.dart';
import 'package:tubes_pijat_tunanetra/screens/splash_screen.dart';
import 'package:tubes_pijat_tunanetra/settings.dart';
import 'package:tubes_pijat_tunanetra/theme.dart';
import 'package:tubes_pijat_tunanetra/widgets.dart';

import 'fake_api.dart';
import 'fonts.dart';

/// Buka aplikasi sebagai mitra yang sudah masuk.
Future<FakeApi> openHome(
  WidgetTester tester,
  Size size,
  double scale, {
  bool down = false,
}) async {
  final api = FakeApi()..down = down;
  apiClient = api.client;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  addTearDown(() => session = null);
  mitra = MitraStore();
  settings.reset();
  session = const Session(
    accessToken: 't',
    email: 'helmi@example.com',
    fullName: 'Helmi Afriza',
    role: Role.mitra,
  );
  await tester.pumpWidget(PijatTunanetraApp(key: UniqueKey()));
  await tester.pump(SplashScreen.duration);
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .pushNamedAndRemoveUntil('/home', (_) => false);
  await tester.pumpAndSettle();
  return api;
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  test('rupiah memakai titik ribuan', () {
    expect(rupiah(0), 'Rp0');
    expect(rupiah(840), 'Rp840');
    expect(rupiah(56000), 'Rp56.000');
    expect(rupiah(1200000), 'Rp1.200.000');
  });

  test('ukuran teks dibatasi 200%, tapi tidak mengecilkan pilihan HP', () {
    addTearDown(settings.reset);
    double at(double system) =>
        settings.scalerFrom(TextScaler.linear(system)).scale(10);
    expect(at(1.3), closeTo(13, 0.01));
    settings.setTextScale(1.6);
    expect(at(1), closeTo(16, 0.01));
    expect(at(1.5), closeTo(20, 0.01));
    expect(at(2.5), closeTo(25, 0.01));
  });

  for (final (size, scale) in [
    (const Size(360, 800), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(1024, 700), 1.0),
  ]) {
    testWidgets('terima pesanan lalu masuk jadwal, $size x$scale', (
      tester,
    ) async {
      final haptics = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final api = await openHome(tester, size, scale);
      expect(find.text('Belum ada jadwal'), findsOneWidget);

      // Daftar, lalu detail. Alamat hanya ada di detail.
      await tapText(tester, 'Cek pesanan masuk, 1 baru');
      expect(find.text('Jl. Sukapura No. 10'), findsNothing);
      await tapText(tester, 'Refleksi, 60 menit');
      expect(find.text('Jl. Sukapura No. 10'), findsOneWidget);
      expect(find.text('Rp56.000'), findsOneWidget);

      await tapText(tester, 'Terima pesanan');
      await tester.pump(const Duration(milliseconds: 300));
      expect(api.orders.first['status'], 'diterima');
      expect(haptics, hasLength(2));
      // Hasil tampil dari atas.
      expect(
        tester.getTopLeft(find.text('Pesanan diterima')).dy,
        greaterThanOrEqualTo(0),
      );

      await tapText(tester, 'Lihat jadwal');
      expect(find.text('Refleksi, 60 menit'), findsOneWidget);
      // Hari lain belum punya pesanan.
      await tapText(
        tester,
        '${dayName(dayFromNow(1)).substring(0, 3)}\n${dayFromNow(1).day}',
      );
      expect(find.text('Belum ada jadwal'), findsOneWidget);
      await tapText(
        tester,
        '${dayName(dayFromNow(0)).substring(0, 3)}\n${dayFromNow(0).day}',
      );

      // Selesaikan, lalu pendapatan bertambah.
      await tapText(tester, 'Refleksi, 60 menit');
      await tapText(tester, 'Tandai selesai');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Pesanan selesai'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapText(tester, 'Pendapatan');
      expect(find.text('1 pesanan selesai'), findsOneWidget);
      expect(find.text('Rp56.000'), findsWidgets);
      expect(find.text('Rp24.000'), findsOneWidget);
      await tapText(tester, 'Mingguan');
      expect(find.text('7 hari terakhir'), findsOneWidget);
    });
  }

  testWidgets('tolak lalu hapus pesanan, dengan konfirmasi', (tester) async {
    final api = await openHome(tester, const Size(360, 800), 1);
    await tapText(tester, 'Cek pesanan masuk, 1 baru');
    await tapText(tester, 'Refleksi, 60 menit');
    await tapText(tester, 'Tolak pesanan');
    expect(api.orders.first['status'], 'ditolak');

    await tapText(tester, 'Hapus pesanan');
    await tapText(tester, 'Batal');
    expect(api.orders, hasLength(1));
    await tapText(tester, 'Hapus pesanan');
    await tapText(tester, 'Ya, hapus');
    expect(api.orders, isEmpty);
    expect(find.text('Belum ada pesanan baru'), findsOneWidget);
  });

  testWidgets('server mati: pesan terlihat dan bisa dicoba lagi', (
    tester,
  ) async {
    final api = await openHome(tester, const Size(360, 800), 1, down: true);
    const message = 'Server sedang bermasalah. Coba lagi nanti.';
    expect(find.text(message), findsOneWidget);
    expect(find.text('Belum ada jadwal'), findsNothing);

    api.down = false;
    await tapText(tester, 'Coba lagi');
    expect(find.text(message), findsNothing);
    expect(find.text('Belum ada jadwal'), findsOneWidget);

    // Aksi yang gagal tidak mengubah tampilan status.
    await tapText(tester, 'Cek pesanan masuk, 1 baru');
    await tapText(tester, 'Refleksi, 60 menit');
    api.down = true;
    await tapText(tester, 'Terima pesanan');
    expect(find.text(message), findsOneWidget);
    expect(find.text('Terima pesanan'), findsOneWidget);
  });

  testWidgets('status online disimpan ke server', (tester) async {
    final api = await openHome(tester, const Size(360, 800), 1);
    await tapText(tester, 'Online');
    expect(api.online, isFalse);
    expect(find.text('Offline'), findsOneWidget);
    api.down = true;
    await tapText(tester, 'Offline');
    expect(find.text('Offline'), findsOneWidget);
    expect(
      find.text('Server sedang bermasalah. Coba lagi nanti.'),
      findsOneWidget,
    );
  });

  testWidgets('bantuan bisa diminta dan dibatalkan', (tester) async {
    await openHome(tester, const Size(360, 800), 1);
    await tapText(tester, 'Bantuan pendamping');
    await tapText(tester, 'Hubungi pendamping');
    expect(find.text('Stevy R. J.'), findsOneWidget);
    await tapText(tester, 'Batalkan permintaan');
    expect(find.text('Stevy R. J.'), findsNothing);
  });

  testWidgets('pengaturan berlaku di semua layar dan hilang saat keluar', (
    tester,
  ) async {
    await openHome(tester, const Size(360, 800), 1);
    await tapText(tester, 'Pengaturan aksesibilitas');
    final before = tester.getSize(find.text('Getaran')).height;

    // Geser slider ke ujung kanan.
    await tester.drag(find.byType(Slider), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(settings.textScale, 1.6);
    expect(tester.getSize(find.text('Getaran')).height, greaterThan(before));

    await tapText(tester, 'Kontras tinggi');
    await tapText(tester, 'Panduan suara');
    await tapText(tester, 'Getaran');
    expect(settings.voice, isFalse);
    expect(settings.vibration, isFalse);

    // Layar di bawahnya ikut berganti warna, juga isi yang const.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final header = tester.widget<ColoredBox>(
      find
          .descendant(
            of: find.byType(PlumHeader),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(header.color, const Color(0xFF000000));
    final label = tester.widget<Text>(find.text('Jadwal hari ini'));
    expect(label.style!.color, AppColors.inkMuted);
    expect(
      Theme.of(tester.element(find.text('Jadwal hari ini')))
          .scaffoldBackgroundColor,
      const Color(0xFF000000),
    );

    await tapText(tester, 'Profil');
    await tapText(tester, 'Keluar');
    expect(settings.textScale, 1);
    expect(settings.highContrast, isFalse);
    expect(session, isNull);
  });
}
