import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'mitra.dart';

/// Pilihan cepat di ulasan. [value] sama dengan nilai `tags` di API.
enum ReviewTag {
  ramah('ramah', 'Ramah'),
  profesional('profesional', 'Profesional'),
  tepatWaktu('tepat_waktu', 'Tepat waktu'),
  nyaman('nyaman', 'Nyaman');

  const ReviewTag(this.value, this.label);
  final String value;
  final String label;
}

/// Harga dari API. Aplikasi tidak menghitung harga sendiri.
class Catalog {
  const Catalog({required this.serviceFee, required this.prices});

  factory Catalog.fromJson(Map<String, dynamic> json) => Catalog(
    serviceFee: json['service_fee'] as int,
    prices: {
      for (final s in json['services'] as List)
        MassageService.values.byName((s as Map)['service'] as String): {
          for (final p in s['prices'] as List)
            (p as Map)['duration_minutes'] as int: p['price'] as int,
        },
    },
  );

  /// Ditambahkan ke setiap pesanan.
  final int serviceFee;

  /// Harga per layanan, lalu per durasi dalam menit.
  final Map<MassageService, Map<int, int>> prices;

  List<int> get durations => prices.values.first.keys.toList();

  int priceOf(BookingDraft draft) => prices[draft.service]![draft.minutes]!;
}

/// Pilihan pelanggan sebelum pesanannya dikirim.
class BookingDraft {
  const BookingDraft({
    this.service = MassageService.tradisional,
    this.minutes = 60,
    this.gender,
    this.scheduledAt,
  });

  final MassageService service;
  final int minutes;

  /// null: terapis pria atau wanita sama saja.
  final Gender? gender;

  /// Waktu lokal HP. null: sekarang.
  final DateTime? scheduledAt;

  String get title => '${service.label}, $minutes menit';

  BookingDraft at(DateTime? time) => BookingDraft(
    service: service,
    minutes: minutes,
    gender: gender,
    scheduledAt: time,
  );
}

/// Satu pesanan dilihat dari sisi pelanggan.
class Booking {
  const Booking({
    required this.id,
    required this.mitraName,
    required this.service,
    required this.minutes,
    required this.scheduledAt,
    required this.address,
    required this.price,
    required this.serviceFee,
    required this.total,
    required this.payment,
    required this.status,
    this.rating,
    this.mitraRating,
    this.mitraReviewCount,
  });

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    id: json['id'] as int,
    mitraName: json['mitra_name'] as String,
    service: MassageService.values.byName(json['service'] as String),
    minutes: json['duration_minutes'] as int,
    scheduledAt: DateTime.parse(json['scheduled_at'] as String).toLocal(),
    address: json['address'] as String,
    price: json['price'] as int,
    serviceFee: json['service_fee'] as int,
    total: json['total'] as int,
    payment: PaymentMethod.values.byName(json['payment_method'] as String),
    status: OrderStatus.values.byName(json['status'] as String),
    rating: json['rating'] as int?,
    mitraRating: (json['mitra_rating'] as num?)?.toDouble(),
    mitraReviewCount: json['mitra_review_count'] as int?,
  );

  final int id;
  final String mitraName;
  final MassageService service;
  final int minutes;

  /// Waktu lokal HP.
  final DateTime scheduledAt;
  final String address;
  final int price;
  final int serviceFee;

  /// Yang dibayar: [price] ditambah [serviceFee].
  final int total;
  final PaymentMethod payment;
  final OrderStatus status;

  /// Bintang dari pelanggan ini. null: belum diulas.
  final int? rating;

  /// Nilai rata-rata terapis dan jumlah ulasannya. Hanya terisi dari halaman
  /// detail.
  final double? mitraRating;
  final int? mitraReviewCount;

  String get title => '${service.label}, $minutes menit';

  bool get active => switch (status) {
    OrderStatus.menunggu ||
    OrderStatus.diterima ||
    OrderStatus.perjalanan => true,
    _ => false,
  };

  /// Waktunya sudah habis.
  bool get overdue =>
      scheduledAt.add(Duration(minutes: minutes)).isBefore(DateTime.now());
}

/// Data pelanggan yang sedang login, diambil dari API.
class CustomerStore extends ChangeNotifier with UserChanges {
  bool loading = false;

  /// Pesan bila data gagal dimuat.
  String? error;

  /// null: belum pernah berhasil dimuat.
  Catalog? catalog;
  String? address;
  List<Booking> _bookings = const [];

  bool get loaded => catalog != null;

  /// Urut jadwal paling awal, sesuai urutan dari API.
  List<Booking> get active => _bookings.where((b) => b.active).toList();

  /// Terbaru lebih dulu.
  List<Booking> get history =>
      _bookings.reversed.where((b) => !b.active).toList();

  /// Ambil ulang semua data. Kegagalan masuk ke [error].
  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    error = null;
    notifyListeners();
    final before = changes;
    try {
      final (prices, saved, bookings) = await (
        fetchCatalog(),
        fetchAddress(),
        fetchBookings(),
      ).wait;
      if (before == changes) {
        catalog = prices;
        address = saved;
        _bookings = bookings;
      }
    } on ParallelWaitError<
      Object?,
      (AsyncError?, AsyncError?, AsyncError?)
    > catch (e) {
      final errors = e.errors;
      error = '${(errors.$1 ?? errors.$2 ?? errors.$3)!.error}';
    } finally {
      loading = false;
      notifyListeners();
    }
    if (before != changes) await refresh();
  }

  /// Lempar [ApiException] bila gagal. Berlaku juga untuk fungsi di bawah.
  Future<void> saveAddress(String value) async {
    final trimmed = value.trim();
    await change(updateAddress(trimmed));
    address = trimmed;
    notifyListeners();
  }

  Future<Booking> book(BookingDraft draft, PaymentMethod payment) async => _put(
    await change(createBooking(draft, address: address!, payment: payment)),
  );

  Future<Booking> reload(int id) async {
    final before = changes;
    final booking = await fetchBooking(id);
    return before == changes ? _put(booking) : booking;
  }

  Future<Booking> cancel(int id) async => _put(await change(cancelBooking(id)));

  Future<Booking> review(
    int id, {
    required int rating,
    required Iterable<ReviewTag> tags,
    required String comment,
  }) async => _put(
    await change(sendReview(id, rating: rating, tags: tags, comment: comment)),
  );

  /// Tambah atau ganti satu pesanan, tetap urut jadwal.
  Booking _put(Booking booking) {
    _bookings = [
      for (final b in _bookings)
        if (b.id != booking.id) b,
      booking,
    ]..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    notifyListeners();
    return booking;
  }
}

/// Diganti baru saat keluar, supaya akun berikutnya tidak melihat data lama.
CustomerStore customer = CustomerStore();
