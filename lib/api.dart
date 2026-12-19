import 'dart:convert';

import 'package:http/http.dart' as http;

/// Base URL server INKLUSIVA (environment `baseUrl`). Ganti environment lain:
/// `flutter run --dart-define=API_BASE_URL=https://...`
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://inklusiva.id/api/go',
);

/// Kode role signup: 20 = mitra, 10 = pelanggan.
// shortcut: 10 untuk pelanggan ditebak dari test lama, konfirmasi ke backend INKLUSIVA.
const idUserRoleMitra = 20;
const idUserRolePelanggan = 10;

/// Diganti di test dengan `MockClient`.
http.Client apiClient = http.Client();

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Hasil signin yang dipakai app.
class Session {
  const Session({
    required this.accessToken,
    required this.refreshToken,
    required this.email,
    required this.fullName,
  });
  final String accessToken;
  final String refreshToken;
  final String email;
  final String fullName;
}

/// Sesi login aktif.
// shortcut: hanya di memori, hilang saat app ditutup. Simpan di
// flutter_secure_storage saat butuh tetap login.
Session? session;

/// POST /api/v1/auth/signup untuk [idUserRole]. Lempar [ApiException] bila gagal.
Future<void> signUp({
  required int idUserRole,
  required String email,
  required String fullName,
  required String password,
}) async {
  final res = await _post('/api/v1/auth/signup', {
    'email': email.trim(),
    'full_name': fullName.trim(),
    'master_password': password,
    'id_user_role': idUserRole,
  });
  if (_ok(res)) return;
  throw ApiException(switch (res.statusCode) {
    409 => 'Email sudah terdaftar. Silakan masuk.',
    400 => 'Data tidak valid. Periksa kembali isian Anda.',
    _ => _gagal('Pendaftaran', res),
  });
}

/// POST /api/v1/auth/signin. Mengisi [session] bila berhasil.
Future<Session> signIn({
  required String email,
  required String password,
}) async {
  final res = await _post('/api/v1/auth/signin', {
    'email': email.trim(),
    'master_password': password,
  });
  if (!_ok(res)) {
    throw ApiException(switch (res.statusCode) {
      401 => 'Email atau password salah.',
      400 => 'Data tidak valid. Periksa kembali isian Anda.',
      _ => _gagal('Masuk', res),
    });
  }
  final Map<String, dynamic> json;
  try {
    json = jsonDecode(res.body) as Map<String, dynamic>;
  } catch (_) {
    throw const ApiException('Respons server tidak dikenali.');
  }
  final roles = json['roles'];
  if (roles is List &&
      roles.isNotEmpty &&
      !roles.any(
        (r) =>
            r is Map &&
            (r['id_user_role'] == idUserRoleMitra ||
                r['id_user_role'] == idUserRolePelanggan),
      )) {
    throw const ApiException('Akun ini bukan akun pelanggan atau mitra.');
  }
  return session = Session(
    accessToken: json['access_token'] as String? ?? '',
    refreshToken: json['refresh_token'] as String? ?? '',
    email: json['email'] as String? ?? email.trim(),
    fullName: json['full_name'] as String? ?? '',
  );
}

Future<http.Response> _post(String path, Map<String, Object> body) async {
  try {
    return await apiClient
        .post(
          Uri.parse('$apiBaseUrl$path'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));
  } catch (_) {
    throw const ApiException(
      'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
    );
  }
}

bool _ok(http.Response res) => res.statusCode >= 200 && res.statusCode < 300;

String _gagal(String aksi, http.Response res) => res.statusCode == 429
    ? 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.'
    : '$aksi gagal (kode ${res.statusCode}). ${_serverError(res.body)}'.trim();

/// Server mengirim `{"error": "...", "details": "..."}` saat gagal.
String _serverError(String body) {
  try {
    final json = jsonDecode(body);
    if (json is Map && json['error'] is String) return json['error'] as String;
  } catch (_) {}
  return '';
}
