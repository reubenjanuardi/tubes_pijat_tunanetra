import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tubes_pijat_tunanetra/api.dart';
import 'package:tubes_pijat_tunanetra/customer.dart';
import 'package:tubes_pijat_tunanetra/main.dart';
import 'package:tubes_pijat_tunanetra/mitra.dart';
import 'package:tubes_pijat_tunanetra/screens/splash_screen.dart';
import 'package:tubes_pijat_tunanetra/settings.dart';

import 'fake_api.dart';

/// Buka beranda sebagai [role] yang sudah masuk.
Future<void> openHome(
  WidgetTester tester,
  Role role,
  FakeApi api, {
  Size size = const Size(360, 800),
  double scale = 1,
}) async {
  apiClient = api.client;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  addTearDown(() => session = null);
  mitra = MitraStore();
  customer = CustomerStore();
  settings.reset();
  session = Session(
    accessToken: 't',
    email: '${role.name}@example.com',
    fullName: role == Role.mitra ? 'Helmi Afriza' : 'Sultan Zamzami',
    role: role,
  );
  await tester.pumpWidget(PijatTunanetraApp(key: UniqueKey()));
  await tester.pump(SplashScreen.duration);
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .pushNamedAndRemoveUntil('/home', (_) => false);
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}
