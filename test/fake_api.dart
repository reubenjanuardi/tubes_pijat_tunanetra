import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Backend tiruan untuk sisi mitra. Pesanannya disimpan di memori.
class FakeApi {
  FakeApi({List<String> statuses = const ['menunggu']}) {
    final now = DateTime.now().toUtc().toIso8601String();
    for (final (i, status) in statuses.indexed) {
      orders.add({
        'id': i + 1,
        'customer_name': 'Sultan',
        'service': 'refleksi',
        'duration_minutes': 60,
        'scheduled_at': now,
        'price': 80000,
        'mitra_income': 56000,
        'status': status,
        'completed_at': status == 'selesai' ? now : null,
      });
    }
  }

  final orders = <Map<String, Object?>>[];
  bool online = true;

  /// Semua request dijawab 503.
  bool down = false;

  late final client = MockClient(handle);

  Future<http.Response> handle(http.Request req) async {
    if (down) {
      return _json({
        'detail': 'Server sedang bermasalah. Coba lagi nanti.',
      }, 503);
    }
    if (req.url.path == '/mitra/status') {
      if (req.method == 'PUT') {
        online = (jsonDecode(req.body) as Map)['is_online'] as bool;
      }
      return _json({'is_online': online});
    }
    if (req.url.path == '/pesanan') return _json(orders);

    final id = int.parse(req.url.pathSegments.last);
    final order = orders.where((o) => o['id'] == id).firstOrNull;
    if (order == null) {
      return _json({'detail': 'Pesanan tidak ditemukan.'}, 404);
    }
    switch (req.method) {
      case 'PATCH':
        order['status'] = (jsonDecode(req.body) as Map)['status'];
        if (order['status'] == 'selesai') {
          order['completed_at'] = DateTime.now().toUtc().toIso8601String();
        }
      case 'DELETE':
        orders.remove(order);
        return http.Response('', 204);
    }
    return _json({...order, 'address': 'Jl. Sukapura No. 10'});
  }

  http.Response _json(Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status);
}
