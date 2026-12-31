import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'customer.dart';
import 'mitra.dart';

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

/// Jenis kelamin terapis. Namanya sama dengan nilai `gender` di API.
enum Gender {
  pria('Pria'),
  wanita('Wanita');

  const Gender(this.label);
  final String label;
}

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

/// Dipanggil saat server menolak token, misalnya karena sudah kedaluwarsa.
/// Diisi oleh aplikasi untuk kembali ke halaman masuk.
void Function(String message)? onSessionExpired;

/// POST /auth/register. [gender] wajib untuk mitra. Lempar [ApiException] bila
/// gagal.
Future<void> signUp({
  required Role role,
  required String email,
  required String fullName,
  required String password,
  Gender? gender,
}) => _send('POST', '/auth/register', {
  'gender': ?gender?.name,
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
  final body = await _send('POST', '/auth/login', {
    'email': email.trim(),
    'password': password,
  });
  final result = _parse(
    body,
    (json) => Session.fromJson(json as Map<String, dynamic>),
  );
  session = result;
  return result;
}

/// GET /pesanan. Semua pesanan milik mitra yang sedang masuk.
Future<List<Order>> fetchOrders() async => _parse(
  await _send('GET', '/pesanan'),
  (json) => [
    for (final o in json as List) Order.fromJson(o as Map<String, dynamic>),
  ],
);

/// GET /pesanan/{id}. Detail satu pesanan, termasuk alamat.
Future<Order> fetchOrder(int id) async =>
    _parse(await _send('GET', '/pesanan/$id'), _order);

/// PATCH /pesanan/{id}. Terima, tolak, atau selesaikan pesanan.
Future<Order> updateOrder(int id, OrderStatus status) async => _parse(
  await _send('PATCH', '/pesanan/$id', {'status': status.name}),
  _order,
);

/// DELETE /pesanan/{id}. Hanya untuk pesanan yang sudah ditolak.
Future<void> deleteOrder(int id) => _send('DELETE', '/pesanan/$id');

/// GET /mitra/status.
Future<bool> fetchOnline() async => _parse(
  await _send('GET', '/mitra/status'),
  (json) => (json as Map)['is_online'] as bool,
);

/// PUT /mitra/status.
Future<void> updateOnline(bool online) =>
    _send('PUT', '/mitra/status', {'is_online': online});

/// GET /mitra/pendamping. Kontak milik mitra yang sedang masuk.
Future<List<Companion>> fetchCompanions() async => _parse(
  await _send('GET', '/mitra/pendamping'),
  (json) => [for (final c in json as List) _companion(c)],
);

/// GET /mitra/pendamping/{id}.
Future<Companion> fetchCompanion(int id) async =>
    _parse(await _send('GET', '/mitra/pendamping/$id'), _companion);

/// POST /mitra/pendamping.
Future<Companion> createCompanion(Companion companion) async => _parse(
  await _send('POST', '/mitra/pendamping', companion.toJson()),
  _companion,
);

/// PUT /mitra/pendamping/{id}.
Future<Companion> updateCompanion(Companion companion) async => _parse(
  await _send('PUT', '/mitra/pendamping/${companion.id}', companion.toJson()),
  _companion,
);

/// DELETE /mitra/pendamping/{id}.
Future<void> deleteCompanion(int id) =>
    _send('DELETE', '/mitra/pendamping/$id');

Companion _companion(Object? json) =>
    Companion.fromJson(json as Map<String, dynamic>);

Order _order(Object? json) => Order.fromJson(json as Map<String, dynamic>);

/// GET /pelanggan/layanan.
Future<Catalog> fetchCatalog() async => _parse(
  await _send('GET', '/pelanggan/layanan'),
  (json) => Catalog.fromJson(json as Map<String, dynamic>),
);

/// GET /pelanggan/alamat. null: belum pernah diisi.
Future<String?> fetchAddress() async => _parse(
  await _send('GET', '/pelanggan/alamat'),
  (json) => (json as Map)['address'] as String?,
);

/// PUT /pelanggan/alamat.
Future<void> updateAddress(String address) =>
    _send('PUT', '/pelanggan/alamat', {'address': address});

/// GET /pelanggan/pesanan. Semua pesanan pelanggan yang sedang masuk.
Future<List<Booking>> fetchBookings() async => _parse(
  await _send('GET', '/pelanggan/pesanan'),
  (json) => [for (final b in json as List) _booking(b)],
);

/// GET /pelanggan/pesanan/{id}. Detail, termasuk nilai ulasan terapisnya.
Future<Booking> fetchBooking(int id) async =>
    _parse(await _send('GET', '/pelanggan/pesanan/$id'), _booking);

/// POST /pelanggan/pesanan. Server yang memilih terapisnya.
Future<Booking> createBooking(
  BookingDraft draft, {
  required String address,
  required PaymentMethod payment,
}) async => _parse(
  await _send('POST', '/pelanggan/pesanan', {
    'service': draft.service.name,
    'duration_minutes': draft.minutes,
    'address': address,
    'payment_method': payment.name,
    'therapist_gender': ?draft.gender?.name,
    'scheduled_at': ?draft.scheduledAt?.toUtc().toIso8601String(),
  }),
  _booking,
);

/// PATCH /pelanggan/pesanan/{id}. Bisa selama terapis belum berangkat.
Future<Booking> cancelBooking(int id) async => _parse(
  await _send('PATCH', '/pelanggan/pesanan/$id', {
    'status': OrderStatus.dibatalkan.name,
  }),
  _booking,
);

/// POST /pelanggan/pesanan/{id}/ulasan.
/// Jarak antar pengecekan status di detail pesanan yang sedang dibuka.
const orderPollInterval = Duration(seconds: 15);

Future<Booking> sendReview(
  int id, {
  required int rating,
  required Iterable<ReviewTag> tags,
  required String comment,
}) async => _parse(
  await _send('POST', '/pelanggan/pesanan/$id/ulasan', {
    'rating': rating,
    'tags': [for (final t in tags) t.value],
    'comment': comment.trim(),
  }),
  _booking,
);

Booking _booking(Object? json) =>
    Booking.fromJson(json as Map<String, dynamic>);

T _parse<T>(String body, T Function(Object? json) convert) {
  try {
    return convert(jsonDecode(body));
  } catch (_) {
    throw const ApiException('Respons server tidak dikenali.');
  }
}

/// Isi respons bila sukses. Selain itu lempar [ApiException].
Future<String> _send(
  String method,
  String path, [
  Map<String, Object>? body,
]) async {
  final request = http.Request(method, Uri.parse('$apiBaseUrl$path'));
  final token = session?.accessToken;
  if (token != null) request.headers['Authorization'] = 'Bearer $token';
  if (body != null) {
    request.headers['Content-Type'] = 'application/json';
    request.body = jsonEncode(body);
  }
  final http.Response res;
  try {
    res = await apiClient
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 15));
  } catch (_) {
    throw const ApiException(
      'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
    );
  }
  final text = utf8.decode(res.bodyBytes, allowMalformed: true);
  if (res.statusCode >= 200 && res.statusCode < 300) return text;
  final message = _errorMessage(res.statusCode, text);
  // Hanya bila sesinya masih yang tadi: jawaban telat dari akun yang sudah
  // keluar tidak boleh mengeluarkan akun berikutnya.
  if (res.statusCode == 401 && token != null && token == session?.accessToken) {
    onSessionExpired?.call(message);
  }
  throw ApiException(message);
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
      [_, 'phone'] => 'Nomor HP harus 8 sampai 15 angka.',
      [_, 'address'] => 'Alamat harus diisi, maksimal 200 karakter.',
      [_, 'scheduled_at'] => 'Jam itu sudah lewat. Pilih jadwal lain.',
      _ => 'Data tidak valid. Periksa kembali isian Anda.',
    };
  } catch (_) {}
  return 'Server bermasalah (kode $statusCode). Coba lagi nanti.';
}
