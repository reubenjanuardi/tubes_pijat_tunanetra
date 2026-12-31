import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart';

/// Cara bayar. Namanya sama dengan nilai `payment_method` di API.
enum PaymentMethod {
  tunai('Tunai', 'Bayar ke terapis setelah sesi'),
  ewallet('E-wallet', 'GoPay, OVO, DANA'),
  transfer('Transfer bank', 'BCA, BNI, Mandiri');

  const PaymentMethod(this.label, this.note);
  final String label;
  final String note;
}

/// Hari yang tampil di tab Jadwal: hari ini sampai 7 hari lagi, sejauh yang bisa
/// dipesan. Batasnya `MAX_DAYS_AHEAD` di `backend/app/pesanan/schemas.py`.
const scheduleDays = 8;

/// Status pesanan. Namanya sama dengan nilai `status` di API.
enum OrderStatus {
  menunggu,
  diterima,
  perjalanan,
  selesai,
  ditolak,
  dibatalkan,
}

/// Jenis layanan. Namanya sama dengan nilai `service` di API.
enum MassageService {
  tradisional('Pijat tradisional', 'Pulihkan tubuh, lepas pegal.'),
  refleksi('Refleksi', 'Rileks dari telapak kaki.'),
  relaksasi('Relaksasi', 'Sentuhan lembut menenangkan.'),
  olahraga('Pijat olahraga', 'Rawat otot setelah aktivitas.');

  const MassageService(this.label, this.description);
  final String label;
  final String description;
}

/// Satu pesanan dari API.
class Order {
  const Order({
    required this.id,
    required this.customerName,
    required this.service,
    required this.minutes,
    required this.scheduledAt,
    required this.total,
    required this.payment,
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
    total: json['total'] as int,
    payment: PaymentMethod.values.byName(json['payment_method'] as String),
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

  /// Yang dibayar pelanggan. [income] adalah bagian mitra.
  final int total;
  final PaymentMethod payment;
  final int income;
  final OrderStatus status;

  /// Kapan ditandai selesai. Pendapatan dihitung dari waktu ini.
  final DateTime? completedAt;

  /// Hanya terisi dari halaman detail.
  final String? address;

  /// "Refleksi, 60 menit"
  String get title => '${service.label}, $minutes menit';

  /// Server menolak berangkat lebih awal dari ini.
  bool get canDepart =>
      DateTime.now().isAfter(scheduledAt.subtract(const Duration(hours: 3)));

  /// Server menolak selesai sebelum jadwalnya mulai.
  bool get canFinish => !DateTime.now().isBefore(scheduledAt);

  /// Waktunya sudah habis.
  bool get overdue =>
      scheduledAt.add(Duration(minutes: minutes)).isBefore(DateTime.now());
}

/// Orang yang bisa dihubungi mitra saat butuh bantuan.
class Companion {
  const Companion({
    this.id,
    required this.name,
    required this.relation,
    required this.phone,
  });

  factory Companion.fromJson(Map<String, dynamic> json) => Companion(
    id: json['id'] as int,
    name: json['name'] as String,
    relation: json['relation'] as String,
    phone: json['phone'] as String,
  );

  /// null: belum disimpan.
  final int? id;
  final String name;
  final String relation;

  /// Hanya angka, bisa diawali tanda tambah.
  final String phone;

  Map<String, Object> toJson() => {
    'name': name,
    'relation': relation,
    'phone': phone,
  };
}

/// Batas dari server.
const maxCompanions = 5;

/// Menandai jawaban server yang basi: yang diminta sebelum aksi pengguna selesai
/// tidak boleh menimpa hasil aksi itu.
mixin UserChanges {
  /// Naik saat aksi mulai dan saat selesai.
  int changes = 0;

  Future<T> change<T>(Future<T> action) async {
    changes++;
    try {
      return await action;
    } finally {
      changes++;
    }
  }
}

/// Data kerja mitra yang sedang login, diambil dari API.
class MitraStore extends ChangeNotifier with UserChanges {
  bool loading = false;

  /// Pesan bila data gagal dimuat.
  String? error;

  /// null: belum pernah berhasil dimuat.
  List<Order>? _orders;
  bool online = true;

  /// Urut dari yang paling lama disimpan, sesuai urutan dari API.
  List<Companion> companions = const [];

  bool get loaded => _orders != null;

  /// Urut jadwal paling awal, sesuai urutan dari API.
  List<Order> withStatus(OrderStatus status) => [
    for (final o in _orders ?? const <Order>[])
      if (o.status == status) o,
  ];

  /// Pesanan yang harus dikerjakan, urut jadwal paling awal.
  List<Order> get accepted => [
    for (final o in _orders ?? const <Order>[])
      if (o.status == OrderStatus.diterima ||
          o.status == OrderStatus.perjalanan)
        o,
  ];

  /// Pesanan di [accepted] pada satu hari. Kunci 0 berarti hari ini, dan ikut memuat
  /// pesanan lama yang belum diselesaikan supaya tidak hilang.
  List<Order> scheduleOn(int day) {
    final start = dayFromNow(day);
    final end = dayFromNow(day + 1);
    return [
      for (final o in accepted)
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
    final before = changes;
    try {
      final (orders, isOnline, contacts) = await (
        fetchOrders(),
        fetchOnline(),
        fetchCompanions(),
      ).wait;
      if (before == changes) {
        _orders = orders;
        online = isOnline;
        companions = contacts;
      }
    } on ParallelWaitError<
      Object?,
      (AsyncError?, AsyncError?, AsyncError?)
    > catch (e) {
      error = '${(e.errors.$1 ?? e.errors.$2 ?? e.errors.$3)!.error}';
    } finally {
      loading = false;
      notifyListeners();
    }
    if (before != changes) await refresh();
  }

  /// Lempar [ApiException] bila gagal.
  Future<void> toggleOnline() async {
    final next = !online;
    await change(updateOnline(next));
    online = next;
    notifyListeners();
  }

  /// Lempar [ApiException] bila gagal.
  Future<Order> changeStatus(Order order, OrderStatus status) async =>
      _put(await change(updateOrder(order.id, status)));

  /// Ambil ulang satu pesanan. Lempar [ApiException] bila gagal.
  Future<Order> reload(int id) async {
    final before = changes;
    final order = await fetchOrder(id);
    return before == changes ? _put(order) : order;
  }

  Order _put(Order updated) {
    _orders = _orders?.map((o) => o.id == updated.id ? updated : o).toList();
    notifyListeners();
    return updated;
  }

  /// Lempar [ApiException] bila gagal.
  Future<void> remove(Order order) async {
    await change(deleteOrder(order.id));
    _orders = _orders?.where((o) => o.id != order.id).toList();
    notifyListeners();
  }

  /// Tambah atau ubah pendamping. Lempar [ApiException] bila gagal.
  Future<void> saveCompanion(Companion companion) async {
    if (companion.id == null) {
      companions = [...companions, await change(createCompanion(companion))];
    } else {
      final saved = await change(updateCompanion(companion));
      companions = [for (final c in companions) c.id == saved.id ? saved : c];
    }
    notifyListeners();
  }

  /// Lempar [ApiException] bila gagal.
  Future<void> removeCompanion(Companion companion) async {
    await change(deleteCompanion(companion.id!));
    companions = companions.where((c) => c.id != companion.id).toList();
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

/// Berapa hari [d] dari hari ini. Negatif bila sudah lewat.
int daysFromToday(DateTime d) {
  final now = DateTime.now();
  // UTC supaya selisihnya selalu kelipatan 24 jam.
  return DateTime.utc(
    d.year,
    d.month,
    d.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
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
