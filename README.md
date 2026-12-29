# Pijat Tunanetra

Aplikasi pemesanan pijat dari terapis tunanetra, untuk pelanggan dan mitra.

| Bagian | Lokasi | Teknologi |
|---|---|---|
| Aplikasi | `lib/` | Flutter |
| Backend | `backend/` | FastAPI, SQLAlchemy, MySQL |
| Arah desain | `DESIGN.md` | |

## Menjalankan

1. Nyalakan MySQL dan backend. Langkahnya ada di [backend/README.md](backend/README.md).
2. Jalankan aplikasi:

   ```
   flutter pub get
   flutter run -d chrome
   ```

Aplikasi mencari backend di `http://localhost:8000` (emulator Android:
`http://10.0.2.2:8000`). Untuk HP fisik, jalankan backend dengan
`--host 0.0.0.0` dan pakai IP komputer:

```
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000
```

## Test

```
flutter test
```
