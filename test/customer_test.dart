import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tubes_pijat_tunanetra/api.dart';
import 'package:tubes_pijat_tunanetra/mitra.dart';

import 'fake_api.dart';
import 'fonts.dart';
import 'open_app.dart';

String dayLabel(int day) =>
    '${dayName(dayFromNow(day)).substring(0, 3)}\n${dayFromNow(day).day}';

void main() {
  setUpAll(loadAppFonts);

  for (final (size, scale) in [
    (const Size(360, 800), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(1024, 700), 1.0),
  ]) {
    testWidgets('pesan sekarang sampai memberi ulasan, $size x$scale', (
      tester,
    ) async {
      final api = FakeApi(statuses: []);
      await openHome(tester, Role.pelanggan, api, size: size, scale: scale);

      // Alamat ditanyakan dulu, lalu langsung lanjut.
      await tapText(tester, 'Pesan sekarang');
      expect(find.text('Alamat kunjungan'), findsOneWidget);
      await tapText(tester, 'Simpan alamat');
      expect(find.text('Alamat wajib diisi.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), ' Jl. Mengger 18 ');
      await tapText(tester, 'Simpan alamat');
      expect(api.address, 'Jl. Mengger 18');

      expect(find.text('Konfirmasi dan bayar'), findsOneWidget);
      expect(find.text('Rp130.000'), findsOneWidget);
      expect(find.text('Sekarang'), findsOneWidget);
      expect(find.textContaining('simulasi'), findsNothing);
      await tapText(tester, 'E-wallet');
      expect(find.textContaining('simulasi'), findsOneWidget);
      await tapText(tester, 'Kirim pesanan');
      expect(api.sent, {
        'service': 'tradisional',
        'duration_minutes': 60,
        'address': 'Jl. Mengger 18',
        'payment_method': 'ewallet',
      });

      // Status diperbarui sendiri.
      expect(find.text('Menunggu terapis'), findsOneWidget);
      expect(find.text('Nilai 4,9 dari 5, 128 ulasan'), findsOneWidget);
      Future<void> mitraMoves(String status) async {
        api.orders.single['status'] = status;
        await tester.pump(orderPollInterval);
        await tester.pumpAndSettle();
      }

      await mitraMoves('diterima');
      expect(find.text('Pesanan diterima'), findsOneWidget);
      expect(find.text('Batalkan pesanan'), findsOneWidget);
      await mitraMoves('perjalanan');
      expect(find.text('Batalkan pesanan'), findsNothing);
      await mitraMoves('selesai');

      await tapText(tester, 'Beri ulasan');
      await tapText(tester, 'Kirim ulasan');
      expect(find.text('Pilih jumlah bintang dulu.'), findsOneWidget);
      final star = find.byIcon(Icons.star_outline_rounded).at(3);
      await tester.ensureVisible(star);
      await tester.pumpAndSettle();
      await tester.tap(star);
      await tester.pumpAndSettle();
      expect(find.text('4 dari 5, Puas'), findsOneWidget);
      await tapText(tester, 'Tepat waktu');
      await tapText(tester, 'Nyaman');
      await tapText(tester, 'Nyaman');
      await tester.enterText(find.byType(TextFormField), 'Pas.');
      await tapText(tester, 'Kirim ulasan');
      expect(api.sent, {
        'rating': 4,
        'tags': ['tepat_waktu'],
        'comment': 'Pas.',
      });
      expect(
        find.text('Terima kasih. Anda memberi 4 dari 5 bintang.'),
        findsOneWidget,
      );
      expect(find.text('Beri ulasan'), findsNothing);

      // Kembali langsung ke beranda, dan pesanannya pindah ke riwayat.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapText(tester, 'Riwayat');
      expect(find.text('Pijat tradisional, 60 menit'), findsOneWidget);
      await tapText(tester, 'Pesanan');
      expect(find.text('Belum ada pesanan'), findsOneWidget);
    });
  }

  testWidgets('pilihan dan jadwal terkirim, harganya ikut durasi', (
    tester,
  ) async {
    final api = FakeApi(statuses: [], address: 'Jl. Mengger 18');
    await openHome(tester, Role.pelanggan, api);
    await tapText(tester, 'Pijat olahraga');
    await tapText(tester, '90 menit');
    expect(find.text('Rp225.000'), findsOneWidget);
    await tapText(tester, 'Pria');
    await tapText(tester, 'Wanita');

    // Pilihan bertahan saat pindah tab.
    await tapText(tester, 'Profil');
    expect(find.text('Jl. Mengger 18'), findsOneWidget);
    await tapText(tester, 'Beranda');
    await tapText(tester, 'Pilih jadwal');
    await tapText(tester, dayLabel(1));
    await tapText(tester, '15.00');
    await tapText(tester, dayLabel(2));
    await tapText(tester, 'Lanjut');
    expect(find.text('Rp235.000'), findsOneWidget);
    await tapText(tester, 'Kirim pesanan');

    final day = dayFromNow(2);
    expect(api.sent, {
      'service': 'olahraga',
      'duration_minutes': 90,
      'address': 'Jl. Mengger 18',
      'payment_method': 'tunai',
      'therapist_gender': 'wanita',
      'scheduled_at': DateTime(
        day.year,
        day.month,
        day.day,
        15,
      ).toUtc().toIso8601String(),
    });
  });

  testWidgets('batal perlu konfirmasi, lalu masuk riwayat', (tester) async {
    final api = FakeApi(statuses: ['diterima'], address: 'Jl. A');
    await openHome(tester, Role.pelanggan, api);
    await tapText(tester, 'Pesanan');
    await tapText(tester, 'Refleksi, 60 menit');
    await tapText(tester, 'Batalkan pesanan');
    await tapText(tester, 'Tidak jadi');
    expect(api.orders.single['status'], 'diterima');
    await tapText(tester, 'Batalkan pesanan');
    await tapText(tester, 'Ya, batalkan');
    expect(api.orders.single['status'], 'dibatalkan');
    expect(find.text('Pesanan dibatalkan'), findsOneWidget);
    await tapText(tester, 'Pesan lagi');
    expect(find.text('Pilih layanan'), findsOneWidget);
    await tapText(tester, 'Riwayat');
    expect(find.text('Anda batalkan'), findsOneWidget);
  });

  testWidgets('tidak ada terapis: pesan terlihat dan jadwal bisa diganti', (
    tester,
  ) async {
    final api = FakeApi(statuses: [], address: 'Jl. A');
    await openHome(tester, Role.pelanggan, api);
    await tapText(tester, 'Pesan sekarang');
    const message =
        'Belum ada terapis yang tersedia di jam itu. Coba jam lain.';
    api.failure = (409, message);
    await tapText(tester, 'Kirim pesanan');
    expect(find.text(message), findsOneWidget);
    await tapText(tester, 'Pilih jadwal lain');
    expect(find.text('Tanggal'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Pilih layanan'), findsOneWidget);
  });

  testWidgets('jaringan lambat: layar tidak bisa ditinggal saat memesan', (
    tester,
  ) async {
    final api = FakeApi(statuses: [], address: 'Jl. A');
    await openHome(tester, Role.pelanggan, api);
    await tapText(tester, 'Pesan sekarang');
    api.hold = Completer();
    await tester.ensureVisible(find.text('Kirim pesanan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim pesanan'));
    await tester.pump();
    await tester.ensureVisible(find.text('Pilih jadwal lain'));
    await tester.pump();
    await tester.tap(find.text('Pilih jadwal lain'));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Konfirmasi dan bayar'), findsOneWidget);
    api.hold!.complete();
    api.hold = null;
    await tester.pumpAndSettle();
    expect(find.text('Menunggu terapis'), findsOneWidget);
    expect(api.orders, hasLength(1));
  });

  testWidgets('kembali saat alamat sedang disimpan tidak menutup beranda', (
    tester,
  ) async {
    final api = FakeApi(address: 'Jl. A');
    await openHome(tester, Role.pelanggan, api);
    await tapText(tester, 'Ubah alamat');
    api.hold = Completer();
    await tester.tap(find.text('Simpan alamat'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    // Jawabannya datang saat layarnya sedang menutup.
    await tester.pump(const Duration(milliseconds: 50));
    api.hold!.complete();
    api.hold = null;
    await tester.pumpAndSettle();
    expect(find.text('Pilih layanan'), findsOneWidget);
  });

  testWidgets('sesi habis di konfirmasi tidak membuat layar error', (
    tester,
  ) async {
    final api = FakeApi(statuses: [], address: 'Jl. A');
    await openHome(tester, Role.pelanggan, api);
    await tapText(tester, 'Pesan sekarang');
    api.failure = (401, 'Silakan masuk lagi.');
    await tapText(tester, 'Kirim pesanan');
    expect(tester.takeException(), isNull);
    expect(find.text('Silakan masuk lagi.'), findsOneWidget);
  });

  testWidgets('gagal batal: alasannya hilang setelah statusnya berubah', (
    tester,
  ) async {
    final api = FakeApi(statuses: ['diterima'], address: 'Jl. A');
    await openHome(tester, Role.pelanggan, api);
    await tapText(tester, 'Pesanan');
    await tapText(tester, 'Refleksi, 60 menit');
    await tapText(tester, 'Batalkan pesanan');
    const message = 'Terapis sudah dalam perjalanan.';
    api
      ..failure = (409, message)
      ..hold = Completer();
    await tester.ensureVisible(find.text('Ya, batalkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, batalkan'));
    await tester.pump();
    api
      ..failure = null
      ..hold!.complete()
      ..hold = null
      ..orders.single['status'] = 'perjalanan';
    await tester.pumpAndSettle();
    expect(find.text('Terapis di perjalanan'), findsWidgets);
    expect(find.text(message), findsOneWidget);
    api.orders.single['status'] = 'selesai';
    await tester.pump(orderPollInterval);
    await tester.pumpAndSettle();
    expect(find.text('Pesanan selesai'), findsOneWidget);
    expect(find.text(message), findsNothing);
  });

  testWidgets('ulasan tersimpan walaupun jawabannya hilang', (tester) async {
    final api = FakeApi(statuses: ['selesai'], address: 'Jl. A');
    await openHome(tester, Role.pelanggan, api);
    await tapText(tester, 'Riwayat');
    await tapText(tester, 'Refleksi, 60 menit');
    await tapText(tester, 'Beri ulasan');
    api.orders.single['rating'] = 4;
    await tapText(tester, 'Lewati');
    expect(find.text('Beri ulasan'), findsNothing);
    expect(find.textContaining('Anda memberi 4'), findsOneWidget);
  });

  testWidgets('terapis tidak berangkat sampai jadwalnya lewat', (tester) async {
    final api = FakeApi(statuses: ['diterima'], address: 'Jl. A');
    api.orders.single['scheduled_at'] = DateTime.now()
        .subtract(const Duration(hours: 2))
        .toUtc()
        .toIso8601String();
    await openHome(tester, Role.pelanggan, api);
    await tapText(tester, 'Pesanan');
    expect(find.text('Jadwalnya sudah lewat'), findsOneWidget);
    await tapText(tester, 'Refleksi, 60 menit');
    expect(find.textContaining('belum berangkat'), findsOneWidget);
    expect(find.textContaining('akan datang'), findsNothing);
    expect(find.text('Batalkan pesanan'), findsOneWidget);
  });

  testWidgets('masuk dengan akun lain tidak menampilkan data akun lama', (
    tester,
  ) async {
    final api = FakeApi(address: 'Jl. Rahasia');
    await openHome(tester, Role.pelanggan, api);
    expect(find.text('Jl. Rahasia'), findsOneWidget);
    // Alamat halaman masuk diketik di browser, tanpa keluar dulu.
    await tester.binding.handlePushRoute('/login');
    await tester.pumpAndSettle();
    apiClient = MockClient(
      (req) async => req.url.path == '/auth/login'
          ? http.Response(
              jsonEncode({
                'access_token': 'b',
                'user': {
                  'email': 'budi@example.com',
                  'full_name': 'Budi',
                  'role': 'pelanggan',
                },
              }),
              200,
            )
          : http.Response('{"detail": "Server sedang bermasalah."}', 503),
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'budi@example.com');
    await tester.enterText(fields.at(1), 'rahasia123');
    await tester.tap(find.text('Masuk').last);
    // Halaman masuk ditutup sebelum jawabannya datang.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Halo, Budi'), findsOneWidget);
    expect(find.text('Server sedang bermasalah.'), findsOneWidget);
    expect(find.text('Jl. Rahasia'), findsNothing);
  });

  testWidgets('sesi habis kembali ke halaman masuk', (tester) async {
    final api = FakeApi(address: 'Jl. A');
    await openHome(tester, Role.pelanggan, api);
    const message = 'Sesi tidak valid atau sudah berakhir. Silakan masuk lagi.';
    api.failure = (401, message);
    await tapText(tester, 'Pesanan');
    expect(session, isNull);
    expect(find.text(message), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Masuk'), findsOneWidget);
  });

  testWidgets('alamat layar yang diketik di browser membuka beranda', (
    tester,
  ) async {
    await openHome(tester, Role.pelanggan, FakeApi(address: 'Jl. A'));
    for (final path in ['pesanan', 'jadwal', 'konfirmasi', 'ulasan']) {
      await tester.binding.handlePushRoute('/pelanggan/$path');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Pilih layanan'), findsOneWidget, reason: path);
    }
  });
}
