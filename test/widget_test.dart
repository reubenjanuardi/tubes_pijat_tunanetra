import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tubes_pijat_tunanetra/api.dart';
import 'package:tubes_pijat_tunanetra/main.dart';
import 'package:tubes_pijat_tunanetra/screens/register_screen.dart';
import 'package:tubes_pijat_tunanetra/screens/cover_screen.dart';
import 'package:tubes_pijat_tunanetra/theme.dart';
import 'package:tubes_pijat_tunanetra/widgets.dart';

import 'fake_api.dart';

void main() {
  testWidgets('cover, login, daftar, login, lalu beranda', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Map<String, dynamic>? sent;
    Map<String, dynamic>? sentSignin;
    final mitraApi = FakeApi();
    apiClient = MockClient((req) async {
      if (req.method == 'GET' || req.method == 'PUT') {
        return mitraApi.handle(req);
      }
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      switch (req.url.toString().replaceFirst('10.0.2.2', 'localhost')) {
        case 'http://localhost:8000/auth/register':
          sent = body;
          return http.Response('{}', 201);
        case 'http://localhost:8000/auth/login':
          sentSignin = body;
          return http.Response(
            jsonEncode({
              'access_token': 'a',
              'token_type': 'bearer',
              'user': {
                'id': 1,
                'email': 'budi@example.com',
                'full_name': 'Budi Santoso',
                'role': 'mitra',
              },
            }),
            200,
          );
      }
      return http.Response('', 404);
    });

    await tester.pumpWidget(const PijatTunanetraApp());
    expect(
      find.text('Sentuhan profesional. Akses untuk semua.'),
      findsOneWidget,
    );

    expect(
      Localizations.localeOf(tester.element(find.byType(CoverScreen))),
      const Locale('id'),
    );

    await tester.pumpAndSettle();
    // Cover menunggu pengguna, tidak berpindah sendiri.
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();
    expect(find.text('Untuk pelanggan dan mitra.'), findsOneWidget);
    expect(find.bySemanticsLabel('Kembali'), findsNothing);

    // Kembali dari pilih peran membuka halaman masuk lagi.
    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar sebagai siapa?'), findsOneWidget);
    expect(find.textContaining('Sudah punya akun'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Untuk pelanggan dan mitra.'), findsOneWidget);

    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mitra'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar sebagai mitra'), findsOneWidget);
    expect(find.textContaining('Sudah punya akun'), findsNothing);
    final daftar = find.widgetWithText(TextButton, 'Daftar');

    // Kirim kosong: validasi muncul, tidak ada request.
    await tester.ensureVisible(daftar);
    await tester.tap(daftar);
    await tester.pumpAndSettle();
    expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
    expect(find.text('Pilih jenis kelamin Anda.'), findsOneWidget);
    expect(find.text('Masukkan email yang valid.'), findsOneWidget);
    expect(find.text('Password minimal 6 karakter.'), findsOneWidget);
    expect(sent, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Budi Santoso');
    await tester.enterText(fields.at(1), 'budi@example.com');
    await tester.enterText(fields.at(2), 'password123');
    await tester.enterText(fields.at(3), 'password12');
    // Fokus pindah ke isian pertama yang salah, walaupun bukan kolom teks.
    await tester.ensureVisible(daftar);
    await tester.tap(daftar);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.widgetWithText(ChoiceTile, 'Pria'),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Focus &&
              w == FocusManager.instance.primaryFocus!.context!.widget,
        ),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Wanita'));
    await tester.tap(find.text('Wanita'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih jenis kelamin Anda.'), findsNothing);
    await tester.ensureVisible(daftar);
    await tester.tap(daftar);
    await tester.pumpAndSettle();
    expect(find.text('Password tidak sama.'), findsOneWidget);
    expect(sent, isNull);

    await tester.enterText(fields.at(3), 'password123');
    await tester.ensureVisible(daftar);
    await tester.tap(daftar);
    await tester.pumpAndSettle();
    expect(sent, {
      'email': 'budi@example.com',
      'full_name': 'Budi Santoso',
      'password': 'password123',
      'role': 'mitra',
      'gender': 'wanita',
    });

    expect(find.text('Pendaftaran berhasil. Silakan masuk.'), findsOneWidget);
    expect(find.bySemanticsLabel('Kembali'), findsNothing);

    // Login.
    expect(find.text('Masuk'), findsWidgets);
    final masuk = find.widgetWithText(TextButton, 'Masuk');
    await tester.tap(masuk);
    await tester.pumpAndSettle();
    expect(find.text('Masukkan email yang valid.'), findsOneWidget);
    expect(sentSignin, isNull);

    final loginFields = find.byType(TextFormField);
    await tester.enterText(loginFields.at(0), 'budi@example.com');
    await tester.enterText(loginFields.at(1), 'password123');
    await tester.tap(masuk);
    await tester.pumpAndSettle();
    expect(sentSignin, {
      'email': 'budi@example.com',
      'password': 'password123',
    });
    expect(find.text('Halo, Budi'), findsOneWidget);

    // Beranda: toggle online/offline.
    expect(find.text('Online'), findsOneWidget);
    await tester.tap(find.text('Online'));
    await tester.pumpAndSettle();
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Anda tidak menerima pesanan baru.'), findsOneWidget);

    // Keluar lewat tab Profil.
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(session, isNull);
    expect(find.widgetWithText(TextButton, 'Masuk'), findsOneWidget);
  });

  testWidgets('beranda mengikuti role di sesi', (tester) async {
    apiClient = FakeApi().client;
    addTearDown(() => session = null);
    for (final (role, text) in [
      (Role.pelanggan, 'Terapis datang ke alamat Anda'),
      (Role.mitra, 'Ruang kerja terapis'),
      (null, 'Untuk pelanggan dan mitra.'),
    ]) {
      session = role == null
          ? null
          : Session(
              accessToken: 't',
              email: 'a@b.co',
              fullName: 'A',
              role: role,
            );
      await tester.pumpWidget(PijatTunanetraApp(key: UniqueKey()));
      await tester.pumpAndSettle();
      tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/home');
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget, reason: '$role');
    }
  });

  testWidgets('refresh browser di /home mulai dari cover', (tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/home';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(const PijatTunanetraApp());
    expect(find.byType(CoverScreen), findsOneWidget);
    expect(find.text('Ruang kerja terapis'), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('error server terlihat walau dikirim dari keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    apiClient = MockClient(
      (_) async => http.Response('{"detail":"Email sudah terdaftar."}', 409),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const RegisterScreen(role: Role.mitra),
      ),
    );
    final fields = find.byType(TextFormField);
    await tester.tap(find.text('Pria'));
    await tester.enterText(fields.at(0), 'Budi');
    await tester.enterText(fields.at(1), 'budi@example.com');
    await tester.enterText(fields.at(2), 'password123');
    await tester.enterText(fields.at(3), 'password123');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final notice = tester.getRect(
      find.widgetWithText(Notice, 'Email sudah terdaftar.'),
    );
    expect(notice.top, greaterThanOrEqualTo(0));
    expect(notice.bottom, lessThanOrEqualTo(640));
  });
}
