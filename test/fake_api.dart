import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Backend tiruan. Pesanannya disimpan di memori, dan dipakai bersama oleh sisi
/// mitra (`/pesanan`) dan pelanggan (`/pelanggan/pesanan`).
class FakeApi {
  FakeApi({List<String> statuses = const ['menunggu'], this.address}) {
    final now = DateTime.now().toUtc().toIso8601String();
    for (final (i, status) in statuses.indexed) {
      orders.add({
        'id': i + 1,
        'customer_name': 'Sultan',
        'mitra_name': 'Helmi Afriza',
        'service': 'refleksi',
        'duration_minutes': 60,
        'scheduled_at': now,
        'price': 80000,
        'service_fee': 10000,
        'total': 90000,
        'mitra_income': 56000,
        'payment_method': 'tunai',
        'status': status,
        'completed_at': status == 'selesai' ? now : null,
        'rating': null,
      });
    }
  }

  final orders = <Map<String, Object?>>[];
  bool online = true;
  final companions = <Map<String, Object?>>[];

  /// Alamat tersimpan pelanggan.
  String? address;

  /// Isi `POST /pelanggan/pesanan` dan ulasan yang terakhir diterima.
  Map<String, dynamic>? sent;

  /// Bila diisi, semua request dijawab dengan kode dan pesan ini.
  (int, String)? failure;
  set down(bool value) => failure = value
      ? (503, 'Server sedang bermasalah. Coba lagi nanti.')
      : null;

  /// Bila diisi, jawaban ditahan sampai ini selesai, seperti jaringan lambat.
  Completer<void>? hold;

  late final client = MockClient((req) async {
    final response = await handle(req);
    await hold?.future;
    return response;
  });

  Future<http.Response> handle(http.Request req) async {
    if (failure case (final code, final detail)) {
      return _json({'detail': detail}, code);
    }
    final path = req.url.path;
    final body = req.body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(req.body) as Map<String, dynamic>;
    switch (path) {
      case '/mitra/status':
        if (req.method == 'PUT') online = body['is_online'] as bool;
        return _json({'is_online': online});
      case '/mitra/pendamping':
        if (req.method == 'GET') return _json(companions);
        companions.add({...body, 'id': companions.length + 1});
        return _json(companions.last, 201);
      case '/pelanggan/layanan':
        return _json(_catalog);
      case '/pelanggan/alamat':
        if (req.method == 'PUT') address = body['address'] as String;
        return _json({'address': address});
      case '/pelanggan/pesanan' when req.method == 'POST':
        sent = body;
        orders.add({
          ...body,
          'id': orders.length + 1,
          'customer_name': 'Sultan',
          'mitra_name': 'Helmi Afriza',
          'scheduled_at':
              body['scheduled_at'] ?? DateTime.now().toUtc().toIso8601String(),
          'price': 120000,
          'service_fee': 10000,
          'total': 130000,
          'mitra_income': 84000,
          'status': 'menunggu',
          'completed_at': null,
          'rating': null,
        });
        return _json(orders.last, 201);
      case '/pesanan':
        return _json(orders);
      case '/pelanggan/pesanan':
        return _json([for (final o in orders) _detail(o)]);
    }

    final id = req.url.pathSegments.map(int.tryParse).nonNulls.first;
    if (path.startsWith('/mitra/pendamping/')) {
      final companion = companions.where((c) => c['id'] == id).firstOrNull;
      if (companion == null) {
        return _json({'detail': 'Pendamping tidak ditemukan.'}, 404);
      }
      switch (req.method) {
        case 'PUT':
          companion.addAll(body);
        case 'DELETE':
          companions.remove(companion);
          return http.Response('', 204);
      }
      return _json(companion);
    }
    final order = orders.where((o) => o['id'] == id).firstOrNull;
    if (order == null) {
      return _json({'detail': 'Pesanan tidak ditemukan.'}, 404);
    }
    switch (req.method) {
      case 'POST':
        sent = body;
        order['rating'] = body['rating'];
      case 'PATCH':
        order['status'] = body['status'];
        if (order['status'] == 'selesai') {
          order['completed_at'] = DateTime.now().toUtc().toIso8601String();
        }
      case 'DELETE':
        orders.remove(order);
        return http.Response('', 204);
    }
    return _json(_detail(order));
  }

  static Map<String, Object?> _detail(Map<String, Object?> order) => {
    'address': 'Jl. Sukapura No. 10',
    ...order,
    'mitra_rating': 4.9,
    'mitra_review_count': 128,
  };

  static final _catalog = {
    'service_fee': 10000,
    'services': [
      for (final (service, hourly) in [
        ('tradisional', 120000),
        ('refleksi', 80000),
        ('relaksasi', 120000),
        ('olahraga', 150000),
      ])
        {
          'service': service,
          'prices': [
            for (final minutes in [60, 90, 120])
              {'duration_minutes': minutes, 'price': hourly * minutes ~/ 60},
          ],
        },
    ],
  };

  http.Response _json(Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status);
}
