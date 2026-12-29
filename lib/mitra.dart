import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart';

/// Status pesanan. Namanya sama dengan nilai `status` di API.
enum OrderStatus { menunggu, diterima, ditolak, selesai }

/// Jenis layanan. Namanya sama dengan nilai `service` di API.
enum MassageService {
  refleksi('Refleksi'),
  tradisional('Pijat tradisional');

  const MassageService(this.label);
  final String label;
}

/// Satu pesanan dari API.
class Order {
  const Order({
    required this.id,
    required this.customerName,
    required this.service,
    required this.minutes,
    required this.scheduledAt,
    required this.price,
    required this.income,
    required this.status,
    this.completedAt,
    this.address,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'] as int,
    customerName: json['customer_name'] as String,
    service: MassageService.values.byName(json['service'] as String),
    minutes: json['duration_minutes'] as int,
    scheduledAt: DateTime.parse(json['scheduled_at'] as String).toLocal(),
    price: json['price'] as int,
    income: json['mitra_income'] as int,
    status: OrderStatus.values.byName(json['status'] as String),
    completedAt: switch (json['completed_at']) {
      final String time => DateTime.parse(time).toLocal(),
      _ => null,
    },
    address: json['address'] as String?,
  );

  final int id;
  final String customerName;
  final MassageService service;
  final int minutes;

  /// Waktu lokal HP.
  final DateTime scheduledAt;

  /// Harga yang dibayar pelanggan. [income] adalah bagian mitra.
  final int price;
  final int income;
  final OrderStatus status;

  /// Kapan ditandai selesai. Pendapatan dihitung dari waktu ini.
  final DateTime? completedAt;

  /// Hanya terisi dari halaman detail.
  final String? address;

  /// "Refleksi, 60 menit"
  String get title => '${service.label}, $minutes menit';
}

/// Data kerja mitra yang sedang login, diambil dari API.
class MitraStore extends ChangeNotifier {
  bool loading = false;

  /// Pesan bila data gagal dimuat.
  String? error;

  /// null: belum pernah berhasil dimuat.
  List<Order>? _orders;
  bool online = true;

  // shortcut: hanya di HP. Sambungkan saat backend punya akun pendamping.
  bool helpRequested = false;

  bool get loaded => _orders != null;

  /// Urut jadwal paling awal, sesuai urutan dari API.
  List<Order> withStatus(OrderStatus status) => [
    for (final o in _orders ?? const <Order>[])
      if (o.status == status) o,
  ];

  /// Pesanan diterima pada satu hari. Kunci 0 berarti hari ini, dan ikut memuat
  /// pesanan lama yang belum diselesaikan supaya tidak hilang.
  List<Order> scheduleOn(int day) {
    final start = dayFromNow(day);
    final end = dayFromNow(day + 1);
    return [
      for (final o in withStatus(OrderStatus.diterima))
        if (o.scheduledAt.isBefore(end) &&
            (day == 0 || !o.scheduledAt.isBefore(start)))
          o,
    ];
  }

  /// Pesanan yang diselesaikan sejak [start], terbaru lebih dulu.
  List<Order> doneSince(DateTime start) => [
    for (final o in withStatus(OrderStatus.selesai))
      if (!o.completedAt!.isBefore(start)) o,
  ]..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));

  /// Ambil ulang semua data. Kegagalan masuk ke [error].
  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final (orders, isOnline) = await (fetchOrders(), fetchOnline()).wait;
      _orders = orders;
      online = isOnline;
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (e) {
      error = '${(e.errors.$1 ?? e.errors.$2)!.error}';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Lempar [ApiException] bila gagal.
  Future<void> toggleOnline() async {
    final next = !online;
    await updateOnline(next);
    online = next;
    notifyListeners();
  }

  /// Lempar [ApiException] bila gagal.
  Future<Order> changeStatus(Order order, OrderStatus status) async {
    final updated = await updateOrder(order.id, status);
    _orders = [
      for (final o in _orders ?? const <Order>[])
        o.id == order.id ? updated : o,
    ];
    notifyListeners();
    return updated;
  }

  /// Lempar [ApiException] bila gagal.
  Future<void> remove(Order order) async {
    await deleteOrder(order.id);
    _orders = _orders?.where((o) => o.id != order.id).toList();
    notifyListeners();
  }

  void toggleHelp() {
    helpRequested = !helpRequested;
    notifyListeners();
  }
}

/// Diganti baru saat keluar, supaya akun berikutnya tidak melihat data lama.
MitraStore mitra = MitraStore();

/// Total bagian mitra dari [orders].
int totalIncome(Iterable<Order> orders) =>
    orders.fold(0, (sum, o) => sum + o.income);

/// 840000 menjadi "Rp840.000".
String rupiah(int amount) {
  final digits = '$amount'.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => '.',
  );
  return 'Rp$digits';
}

const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String dayName(DateTime d) => _days[d.weekday - 1];
String monthName(DateTime d) => _months[d.month - 1];

/// Tanggal [offset] hari dari sekarang.
DateTime dayFromNow(int offset) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + offset);
}

DateTime startOfMonth() {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
}

/// "10.30"
String clock(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';

/// "Hari ini, 10.30" atau "Rabu 30 Desember, 10.30"
String dayAndClock(DateTime d) {
  final today = dayFromNow(0);
  final isToday =
      d.year == today.year && d.month == today.month && d.day == today.day;
  final day = isToday ? 'Hari ini' : '${dayName(d)} ${d.day} ${monthName(d)}';
  return '$day, ${clock(d)}';
}
