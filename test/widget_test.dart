import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tubes_pijat_tunanetra/api.dart';
import 'package:tubes_pijat_tunanetra/main.dart';
import 'package:tubes_pijat_tunanetra/screens/splash_screen.dart';

void main() {
  testWidgets('splash -> onboarding -> register -> login -> beranda', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Map<String, dynamic>? sent;
    Map<String, dynamic>? sentSignin;
    apiClient = MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      switch (req.url.toString()) {
        case 'https://inklusiva.id/api/go/api/v1/auth/signup':
          sent = body;
          return http.Response('{"message":"user created"}', 201);
        case 'https://inklusiva.id/api/go/api/v1/auth/signin':
          sentSignin = body;
          return http.Response(
            jsonEncode({
              'access_token': 'a',
              'refresh_token': 'r',
              'email': 'budi@example.com',
              'full_name': 'Budi Santoso',
              'roles': [
                {
                  'id_user_assignment': 1,
                  'id_user_role': 20,
                  'user_role': 'Mitra',
                },
              ],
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

    await tester.pump(SplashScreen.duration);
    await tester.pumpAndSettle();
    expect(find.text('Profesional, dekat Anda'), findsOneWidget);

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
    expect(find.text('Anda ingin mendaftar sebagai apa?'), findsOneWidget);
    await tester.tap(find.text('Mitra'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar sebagai mitra'), findsOneWidget);
    final daftar = find.widgetWithText(TextButton, 'Daftar');

    // Kirim kosong: validasi muncul, tidak ada request.
    await tester.tap(daftar);
    await tester.pumpAndSettle();
    expect(find.text('Wajib diisi.'), findsOneWidget);
    expect(find.text('Masukkan email yang valid.'), findsOneWidget);
    expect(find.text('Minimal 6 karakter.'), findsOneWidget);
    expect(sent, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Budi Santoso');
    await tester.enterText(fields.at(1), 'budi@example.com');
    await tester.enterText(fields.at(2), 'password123');
    await tester.enterText(fields.at(3), 'password12');
    await tester.tap(daftar);
    await tester.pumpAndSettle();
    expect(find.text('Password tidak sama.'), findsOneWidget);
    expect(sent, isNull);

    await tester.enterText(fields.at(3), 'password123');
    await tester.tap(daftar);
    await tester.pumpAndSettle();
    expect(sent, {
      'email': 'budi@example.com',
      'full_name': 'Budi Santoso',
      'master_password': 'password123',
      'id_user_role': 20,
    });

    expect(find.text('Pendaftaran berhasil. Silakan masuk.'), findsOneWidget);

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
      'master_password': 'password123',
    });
    expect(find.text('Halo, Budi'), findsOneWidget);

    // Beranda: toggle online/offline.
    expect(find.text('ONLINE'), findsOneWidget);
    await tester.tap(find.text('ONLINE'));
    await tester.pump();
    expect(find.text('OFFLINE'), findsOneWidget);
    expect(find.text('Anda tidak menerima pesanan baru.'), findsOneWidget);

    // Keluar lewat tab Profil.
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(session, isNull);
    expect(find.widgetWithText(TextButton, 'Masuk'), findsOneWidget);
  });
}
