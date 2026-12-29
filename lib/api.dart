import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const _baseUrlOverride = String.fromEnvironment('API_BASE_URL');

/// Alamat backend di folder `backend/`. Emulator Android melihat komputer
/// sebagai 10.0.2.2. Untuk HP fisik, pakai IP komputer:
/// `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000`
String get apiBaseUrl {
  if (_baseUrlOverride.isNotEmpty) {
    return _baseUrlOverride.replaceFirst(RegExp(r'/+$'), '');
  }
  final androidEmulator =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  return androidEmulator ? 'http://10.0.2.2:8000' : 'http://localhost:8000';
}

/// Diganti di test dengan `MockClient`.
http.Client apiClient = http.Client();

/// Peran akun. Namanya sama dengan nilai `role` di API.
enum Role { pelanggan, mitra }

class ApiException implements Exception {
  const ApiException(this.message);

  /// Siap ditampilkan ke pengguna.
  final String message;
  @override
  String toString() => message;
}

/// Hasil login yang dipakai app.
class Session {
  const Session({
    required this.accessToken,
    required this.email,
    required this.fullName,
    required this.role,
  });

  factory Session.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    return Session(
      accessToken: json['access_token'] as String,
      email: user['email'] as String,
      fullName: user['full_name'] as String,
      role: Role.values.byName(user['role'] as String),
    );
  }

  final String accessToken;
  final String email;
  final String fullName;
  final Role role;
}

/// Sesi login aktif.
// shortcut: hanya di memori, hilang saat app ditutup. Simpan di
// flutter_secure_storage saat butuh tetap login.
Session? session;

/// POST /auth/register. Lempar [ApiException] bila gagal.
Future<void> signUp({
  required Role role,
  required String email,
  required String fullName,
  required String password,
}) => _post('/auth/register', {
  'email': email.trim(),
  'full_name': fullName.trim(),
  'password': password,
  'role': role.name,
});

/// POST /auth/login. Mengisi [session] bila berhasil.
Future<Session> signIn({
  required String email,
  required String password,
}) async {
  final body = await _post('/auth/login', {
    'email': email.trim(),
    'password': password,
  });
  try {
    return session = Session.fromJson(jsonDecode(body) as Map<String, dynamic>);
  } catch (_) {
    throw const ApiException('Respons server tidak dikenali.');
  }
}

/// Isi respons bila sukses. Selain itu lempar [ApiException].
Future<String> _post(String path, Map<String, Object> body) async {
  final http.Response res;
  try {
    res = await apiClient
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
  final text = utf8.decode(res.bodyBytes, allowMalformed: true);
  if (res.statusCode >= 200 && res.statusCode < 300) return text;
  throw ApiException(_errorMessage(res.statusCode, text));
}

/// API mengirim `{"detail": "..."}` berisi pesan siap tampil, kecuali 422 yang
/// berisi daftar kesalahan per field.
String _errorMessage(int statusCode, String body) {
  try {
    final detail = (jsonDecode(body) as Map)['detail'];
    if (detail is String) return detail;
    return switch (((detail as List).first as Map)['loc']) {
      [_, 'email'] => 'Email tidak valid. Periksa kembali email Anda.',
      [_, 'full_name'] => 'Nama lengkap maksimal 100 karakter.',
      [_, 'password'] => 'Password harus 6 sampai 128 karakter.',
      _ => 'Data tidak valid. Periksa kembali isian Anda.',
    };
  } catch (_) {}
  return 'Server bermasalah (kode $statusCode). Coba lagi nanti.';
}
