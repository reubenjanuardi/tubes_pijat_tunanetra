import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tubes_pijat_tunanetra/api.dart';

void main() {
  Future<String?> errorFor(Future<http.Response> Function() respond) async {
    apiClient = MockClient((_) => respond());
    try {
      await signUp(
        idUserRole: idUserRoleMitra,
        email: 'a@b.co',
        fullName: 'A',
        password: 'password123',
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  test('signUp memetakan status ke pesan', () async {
    expect(await errorFor(() async => http.Response('', 201)), isNull);
    expect(
      await errorFor(() async => http.Response('', 409)),
      'Email sudah terdaftar. Silakan masuk.',
    );
    expect(
      await errorFor(() async => http.Response('', 400)),
      'Data tidak valid. Periksa kembali isian Anda.',
    );
    expect(
      await errorFor(() async => http.Response('', 500)),
      'Pendaftaran gagal (kode 500).',
    );
    expect(
      await errorFor(() async => throw http.ClientException('down')),
      'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
    );
  });

  test('signIn memetakan status & cek role', () async {
    Future<String?> err(int code, String body) async {
      apiClient = MockClient((_) async => http.Response(body, code));
      try {
        await signIn(email: 'a@b.co', password: 'x');
        return null;
      } on ApiException catch (e) {
        return e.message;
      }
    }

    expect(
      await err(401, '{"error":"invalid email or password"}'),
      'Email atau password salah.',
    );
    expect(
      await err(429, 'You have reached maximum request limit.'),
      'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.',
    );
    expect(
      await err(200, '{"full_name":"A","roles":[{"id_user_role":99}]}'),
      'Akun ini bukan akun pelanggan atau mitra.',
    );
    expect(
      await err(200, '{"full_name":"A","roles":[{"id_user_role":10}]}'),
      isNull,
    );
    expect(
      await err(200, '{"full_name":"A","roles":[{"id_user_role":20}]}'),
      isNull,
    );
    expect(session?.fullName, 'A');
  });
}
