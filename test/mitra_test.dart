import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:tubes_pijat_tunanetra/api.dart';
import 'package:tubes_pijat_tunanetra/mitra.dart';
import 'package:tubes_pijat_tunanetra/phone.dart';
import 'package:tubes_pijat_tunanetra/settings.dart';
import 'package:tubes_pijat_tunanetra/theme.dart';
import 'package:tubes_pijat_tunanetra/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import 'fake_api.dart';
import 'fonts.dart';
import 'open_app.dart';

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
      final api = FakeApi();
      await openHome(tester, Role.mitra, api, size: size, scale: scale);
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

      // Berangkat, selesaikan, lalu pendapatan bertambah.
      await tapText(tester, 'Refleksi, 60 menit');
      expect(find.text('Tandai selesai'), findsNothing);
      // Yang harus ditagih, termasuk biaya layanan.
      expect(find.text('Rp90.000'), findsOneWidget);
      expect(find.text('Tunai ke Anda'), findsOneWidget);
      await tapText(tester, 'Berangkat sekarang');
      expect(api.orders.first['status'], 'perjalanan');
      await tapText(tester, 'Tandai selesai');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Pesanan selesai'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapText(tester, 'Pendapatan');
      expect(find.text('1 pesanan selesai'), findsOneWidget);
      expect(find.text('Rp56.000'), findsWidgets);
      expect(find.text('Rp34.000'), findsOneWidget);
      await tapText(tester, 'Mingguan');
      expect(find.text('7 hari terakhir'), findsOneWidget);
    });
  }

  testWidgets('tolak lalu hapus pesanan, dengan konfirmasi', (tester) async {
    final api = FakeApi();
    await openHome(tester, Role.mitra, api);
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
    final api = FakeApi()..down = true;
    await openHome(tester, Role.mitra, api);
    const message = 'Server sedang bermasalah. Coba lagi nanti.';
    expect(find.text(message), findsOneWidget);
    expect(find.text('Belum ada jadwal'), findsNothing);
    // Status sebenarnya belum diketahui.
    expect(find.text('Online'), findsNothing);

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

  testWidgets('lihat jadwal membuka hari pesanannya, sampai 7 hari lagi', (
    tester,
  ) async {
    final api = FakeApi();
    api.orders.single['scheduled_at'] = dayFromNow(7)
        .add(const Duration(hours: 9))
        .toUtc()
        .toIso8601String();
    await openHome(tester, Role.mitra, api);
    await tapText(tester, 'Cek pesanan masuk, 1 baru');
    await tapText(tester, 'Refleksi, 60 menit');
    await tapText(tester, 'Terima pesanan');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Berangkat sekarang'), findsNothing);
    await tapText(tester, 'Lihat jadwal');
    expect(find.text(DayPicker.longName(7)), findsOneWidget);
    expect(find.text('Refleksi, 60 menit'), findsOneWidget);
  });

  testWidgets('pesanan yang dibatalkan pelanggan diberitahukan', (
    tester,
  ) async {
    final api = FakeApi(statuses: ['dibatalkan']);
    await openHome(tester, Role.mitra, api);
    expect(
      find.textContaining('Sultan membatalkan Refleksi, 60 menit'),
      findsOneWidget,
    );
    await tapText(tester, 'Cek pesanan masuk');
    expect(find.text('Dibatalkan pelanggan'), findsOneWidget);
    await tapText(tester, 'Refleksi, 60 menit');
    await tapText(tester, 'Hapus pesanan');
    await tapText(tester, 'Ya, hapus');
    expect(api.orders, isEmpty);
  });

  testWidgets('pembatalan terlihat tanpa keluar dari aplikasi', (tester) async {
    final api = FakeApi(statuses: ['diterima']);
    await openHome(tester, Role.mitra, api);
    api.orders.single['status'] = 'dibatalkan';
    await tapText(tester, 'Jadwal');
    expect(find.text('Belum ada jadwal'), findsOneWidget);
    await tapText(tester, 'Beranda');
    expect(find.textContaining('Sultan membatalkan'), findsOneWidget);

    // Juga saat detailnya sedang terbuka.
    api.orders.single['status'] = 'diterima';
    await tapText(tester, 'Jadwal');
    await tapText(tester, 'Refleksi, 60 menit');
    expect(find.text('Rp56.000'), findsOneWidget);
    api.orders.single['status'] = 'dibatalkan';
    await tester.pump(orderPollInterval);
    await tester.pumpAndSettle();
    expect(find.text('Pelanggan membatalkan pesanan ini.'), findsOneWidget);
    // Tidak ada yang dibayar.
    expect(find.text('Rp56.000'), findsNothing);
    expect(find.text('Tunai ke Anda'), findsNothing);
  });

  testWidgets('tombol yang pasti ditolak server tidak ditampilkan', (
    tester,
  ) async {
    String at(Duration fromNow) =>
        DateTime.now().add(fromNow).toUtc().toIso8601String();
    final api = FakeApi(statuses: ['menunggu', 'perjalanan']);
    api.orders[0]['scheduled_at'] = at(const Duration(hours: -2));
    api.orders[1]['scheduled_at'] = at(const Duration(hours: 2));
    api.orders[1]['service'] = 'olahraga';
    await openHome(tester, Role.mitra, api);
    // Yang sudah lewat tidak dihitung sebagai pesanan baru.
    await tapText(tester, 'Cek pesanan masuk');
    await tapText(tester, 'Refleksi, 60 menit');
    expect(find.text('Terima pesanan'), findsNothing);
    expect(find.text('Tolak pesanan'), findsOneWidget);
    expect(find.textContaining('sudah lewat'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    // Kunjungannya bisa jatuh di besok bila test berjalan larut malam.
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed('/mitra/pesanan/detail', arguments: 2);
    await tester.pumpAndSettle();
    expect(find.text('Tandai selesai'), findsNothing);
    expect(find.textContaining('Tombol selesai muncul'), findsOneWidget);
  });

  test(
    'jawaban server yang terlambat tidak menimpa perubahan terbaru',
    () async {
      final api = FakeApi();
      apiClient = api.client;
      final store = MitraStore();
      await store.refresh();
      Completer<void>? slow;
      apiClient = MockClient((req) async {
        final response = await api.handle(req);
        if (req.method == 'GET') await slow?.future;
        return response;
      });

      slow = Completer();
      var refresh = store.refresh();
      var reload = store.reload(1);
      await store.toggleOnline();
      await store.changeStatus(
        store.withStatus(OrderStatus.menunggu).single,
        OrderStatus.diterima,
      );
      slow.complete();
      await Future.wait([refresh, reload]);
      expect(store.online, isFalse);
      expect(store.withStatus(OrderStatus.diterima), hasLength(1));

      // Membuka detail selama memuat tidak membuang pesanan yang baru masuk.
      slow = Completer();
      api.orders.add({...api.orders.first, 'id': 2, 'status': 'menunggu'});
      refresh = store.refresh();
      reload = store.reload(1);
      slow.complete();
      await Future.wait([reload, refresh]);
      expect(store.withStatus(OrderStatus.menunggu), hasLength(1));
    },
  );

  testWidgets('fokus tidak pindah ke tombol yang baru muncul', (tester) async {
    final api = FakeApi(statuses: ['perjalanan']);
    api.orders.single['scheduled_at'] = DateTime.now()
        .add(const Duration(hours: 1))
        .toUtc()
        .toIso8601String();
    await openHome(tester, Role.mitra, api);
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed('/mitra/pesanan/detail', arguments: 1);
    await tester.pumpAndSettle();
    Focus.of(tester.element(find.text('Lihat jadwal'))).requestFocus();
    await tester.pump();
    api.orders.single['scheduled_at'] = DateTime.now()
        .toUtc()
        .toIso8601String();
    await tester.pump(orderPollInterval);
    await tester.pumpAndSettle();
    expect(find.text('Tandai selesai'), findsOneWidget);
    expect(
      Focus.of(tester.element(find.text('Lihat jadwal'))).hasPrimaryFocus,
      isTrue,
    );
  });

  testWidgets('hapus selesai saat layar lain terbuka', (tester) async {
    final api = FakeApi(statuses: ['ditolak']);
    await openHome(tester, Role.mitra, api);
    await tapText(tester, 'Cek pesanan masuk');
    await tapText(tester, 'Refleksi, 60 menit');
    await tapText(tester, 'Hapus pesanan');
    api.hold = Completer();
    await tester.ensureVisible(find.text('Ya, hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, hapus'));
    await tester.pump();
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed('/mitra/aksesibilitas');
    await tester.pump(const Duration(seconds: 1));
    api.hold!.complete();
    api.hold = null;
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Pesanan masuk'), findsOneWidget);
    expect(find.text('Refleksi, 60 menit'), findsNothing);
  });

  testWidgets('status online disimpan ke server', (tester) async {
    final api = FakeApi();
    await openHome(tester, Role.mitra, api);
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

  test('nomor HP dikelompokkan, dan dibacakan per angka', () {
    expect(phoneGroups('081234567890'), '0812 3456 7890');
    expect(phoneGroups('08123456'), '0812 3456');
    expect(spokenPhone('0812'), '0 8 1 2');
  });

  testWidgets('tambah, ubah, lalu hapus pendamping', (tester) async {
    final api = FakeApi();
    await openHome(tester, Role.mitra, api);
    await tapText(tester, 'Profil');
    await tapText(tester, 'Kelola pendamping');
    expect(find.text('Belum ada pendamping'), findsOneWidget);

    Future<void> add(String name, String phone) async {
      await tapText(tester, 'Tambah pendamping');
      await tester.enterText(find.byType(EditableText).at(0), name);
      await tester.enterText(find.byType(EditableText).at(1), 'Kakak');
      await tester.enterText(find.byType(EditableText).at(2), phone);
      await tester.pumpAndSettle();
    }

    // Isian yang salah tidak dikirim.
    await add('Rina', '0812');
    await tapText(tester, 'Simpan pendamping');
    expect(find.text('Nomor HP harus 8 sampai 15 angka.'), findsOneWidget);
    expect(api.companions, isEmpty);
    await tester.enterText(find.byType(EditableText).at(2), '081234567890');
    // Gagal: pesannya terlihat dan isian tidak hilang.
    api.failure = (409, 'Pendamping paling banyak 5.');
    await tapText(tester, 'Simpan pendamping');
    expect(find.text('Pendamping paling banyak 5.'), findsOneWidget);
    api.failure = null;
    await tapText(tester, 'Simpan pendamping');
    expect(find.text('Rina disimpan.'), findsOneWidget);

    await add('Dedi', '081300001111');
    await tapText(tester, 'Simpan pendamping');
    expect(find.text('Rina'), findsOneWidget);

    await tapText(tester, 'Dedi');
    await tester.enterText(find.byType(EditableText).at(0), 'Pak Dedi');
    await tapText(tester, 'Simpan pendamping');
    expect(api.companions.last['name'], 'Pak Dedi');

    await tapText(tester, 'Pak Dedi');
    await tapText(tester, 'Hapus pendamping');
    await tapText(tester, 'Batal');
    expect(api.companions, hasLength(2));
    await tapText(tester, 'Hapus pendamping');
    await tapText(tester, 'Ya, hapus');
    expect(find.text('Pak Dedi dihapus.'), findsOneWidget);
    expect(mitra.companions.single.name, 'Rina');
  });

  testWidgets('bantuan pendamping: tambah dari sana, lalu telepon', (
    tester,
  ) async {
    final opened = <Uri>[];
    var available = true;
    openUrl = (url) async {
      opened.add(url);
      return available;
    };
    addTearDown(() => openUrl = launchUrl);
    final api = FakeApi();
    await openHome(tester, Role.mitra, api);
    await tapText(tester, 'Bantuan pendamping');
    await tapText(tester, 'Tambah pendamping');
    await tester.enterText(find.byType(EditableText).at(0), 'Rina');
    await tester.enterText(find.byType(EditableText).at(1), 'Kakak');
    await tester.enterText(find.byType(EditableText).at(2), '081234567890');
    await tapText(tester, 'Simpan pendamping');

    // Kontak yang sudah dimuat tetap bisa dipakai saat server mati.
    api.down = true;
    expect(find.text('0812 3456 7890'), findsOneWidget);
    await tapText(tester, 'Hubungi');
    expect(opened.single.toString(), 'tel:081234567890');
    final button = tester.getSemantics(find.text('Hubungi'));
    expect(button.getSemanticsData().label, 'Rina\nHubungi');
    expect(find.textContaining('tidak bisa dibuka'), findsNothing);
    available = false;
    await tapText(tester, 'Hubungi');
    expect(find.textContaining('tidak bisa dibuka'), findsOneWidget);
  });

  testWidgets('tombol bantuan hanya di tempat yang dibutuhkan', (tester) async {
    const statuses = ['menunggu', 'diterima', 'perjalanan', 'ditolak'];
    await openHome(tester, Role.mitra, FakeApi(statuses: statuses));
    final help = find.text('Bantuan pendamping');
    expect(help, findsOneWidget);
    for (final tab in ['Jadwal', 'Pendapatan', 'Profil']) {
      await tapText(tester, tab);
      expect(help, findsNothing, reason: tab);
    }
    for (final (i, status) in statuses.indexed) {
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamed('/mitra/pesanan/detail', arguments: i + 1);
      await tester.pumpAndSettle();
      expect(
        help,
        status == 'diterima' || status == 'perjalanan'
            ? findsOneWidget
            : findsNothing,
        reason: status,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('pengaturan berlaku di semua layar dan hilang saat keluar', (
    tester,
  ) async {
    await openHome(tester, Role.mitra, FakeApi());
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
