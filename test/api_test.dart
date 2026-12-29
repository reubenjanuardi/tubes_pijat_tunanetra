import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tubes_pijat_tunanetra/api.dart';

void main() {
  Future<String?> errorOf(
    Future<void> Function() call,
    Future<http.Response> Function() respond,
  ) async {
    apiClient = MockClient((_) => respond());
    try {
      await call();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<void> register() => signUp(
    role: Role.pelanggan,
    email: 'a@b.co',
    fullName: 'A',
    password: 'password123',
  );
  Future<void> login() => signIn(email: 'a@b.co', password: 'x');

  test('pesan error dari server ditampilkan apa adanya', () async {
    expect(await errorOf(register, () async => http.Response('{}', 201)), null);
    expect(
      await errorOf(
        register,
        () async => http.Response('{"detail":"Email sudah terdaftar."}', 409),
      ),
      'Email sudah terdaftar.',
    );
    expect(
      await errorOf(
        register,
        () async => http.Response('{"detail":[{"loc":["body"]}]}', 422),
      ),
      'Data tidak valid. Periksa kembali isian Anda.',
    );
    expect(
      await errorOf(
        register,
        () async => http.Response('{"detail":[{"loc":["body","email"]}]}', 422),
      ),
      'Email tidak valid. Periksa kembali email Anda.',
    );
    expect(
      await errorOf(register, () async => http.Response('<html>', 500)),
      'Server bermasalah (kode 500). Coba lagi nanti.',
    );
    expect(
      await errorOf(register, () async => throw http.ClientException('down')),
      'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
    );
  });

  test('signIn mengisi session dengan role', () async {
    session = null;
    expect(
      await errorOf(login, () async => http.Response('{"user":{}}', 200)),
      'Respons server tidak dikenali.',
    );
    expect(session, isNull);
    const body =
        '{"access_token":"t","token_type":"bearer","user":{"id":1,'
        '"email":"a@b.co","full_name":"A","role":"pelanggan"}}';
    expect(await errorOf(login, () async => http.Response(body, 200)), isNull);
    expect(session?.role, Role.pelanggan);
    expect(session?.accessToken, 't');
  });
}
