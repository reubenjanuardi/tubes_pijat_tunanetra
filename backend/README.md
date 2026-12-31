# Backend Pijat Tunanetra

FastAPI, SQLAlchemy, dan MySQL. Semua perintah dijalankan dari folder `backend/`
di PowerShell.

## Persiapan (sekali saja)

Butuh Python 3.11 atau lebih baru (cek dengan `python --version`).

1. Nyalakan MySQL (Laragon atau XAMPP), lalu buat database:

   ```sql
   CREATE DATABASE pijat_tunanetra CHARACTER SET utf8mb4;
   ```

2. Pasang dependency:

   ```powershell
   python -m venv .venv
   .venv\Scripts\python -m pip install -r requirements.txt
   ```

3. Salin `.env.example` menjadi `.env`, lalu isi `JWT_SECRET`. Sesuaikan
   `DATABASE_URL` bila MySQL Anda memakai password.

   ```powershell
   Copy-Item .env.example .env
   python -c "import secrets; print(secrets.token_hex(32))"
   ```

## Menjalankan

```powershell
.venv\Scripts\python -m fastapi dev app/main.py
```

Tabel dibuat otomatis saat server mulai. Dokumentasi API:

- Swagger: http://localhost:8000/docs
- ReDoc: http://localhost:8000/redoc

## Endpoint

| Endpoint | Fungsi | Login |
|---|---|---|
| `POST /auth/register` | Daftar sebagai `pelanggan` atau `mitra` | Tidak |
| `POST /auth/login` | Menukar email dan password dengan token | Tidak |
| `GET /auth/me` | Data akun yang sedang masuk | Ya |
| `GET /pelanggan/layanan` | Daftar layanan, harga, dan biaya layanan | Pelanggan |
| `GET /pelanggan/alamat` | Alamat tersimpan | Pelanggan |
| `PUT /pelanggan/alamat` | Menyimpan alamat | Pelanggan |
| `POST /pelanggan/pesanan` | Membuat pesanan, server yang memilih mitra | Pelanggan |
| `GET /pelanggan/pesanan` | Daftar pesanan saya | Pelanggan |
| `GET /pelanggan/pesanan/{id}` | Detail pesanan saya dan nilai mitranya | Pelanggan |
| `PATCH /pelanggan/pesanan/{id}` | Membatalkan pesanan | Pelanggan |
| `POST /pelanggan/pesanan/{id}/ulasan` | Memberi ulasan | Pelanggan |
| `GET /pesanan` | Daftar pesanan milik mitra | Mitra |
| `GET /pesanan/{id}` | Detail satu pesanan, termasuk alamat | Mitra |
| `PATCH /pesanan/{id}` | Menerima, menolak, berangkat, atau menyelesaikan | Mitra |
| `DELETE /pesanan/{id}` | Membuang pesanan yang ditolak atau dibatalkan dari daftar mitra | Mitra |
| `GET /mitra/status` | Melihat status online | Mitra |
| `PUT /mitra/status` | Mengubah status online | Mitra |
| `GET /mitra/pendamping` | Daftar pendamping | Mitra |
| `POST /mitra/pendamping` | Menambah pendamping | Mitra |
| `GET /mitra/pendamping/{id}` | Detail satu pendamping | Mitra |
| `PUT /mitra/pendamping/{id}` | Mengubah pendamping | Mitra |
| `DELETE /mitra/pendamping/{id}` | Menghapus pendamping | Mitra |
| `GET /health` | Cek server dan database, 503 bila database mati | Tidak |

## Aturan pesanan

```
menunggu -> diterima -> perjalanan -> selesai
menunggu -> ditolak                  (oleh mitra)
menunggu, diterima -> dibatalkan     (oleh pelanggan)
```

- Server memilih mitra yang online, cocok jenis kelaminnya, dan kosong di jam
  itu. Yang pesanannya paling sedikit didahulukan. Mitra yang sudah menolak di
  jam itu tidak dipilih lagi. Mitra yang sudah berangkat tidak menerima pesanan
  baru sampai sesinya habis, dan tidak menerima pesanan untuk sekarang sampai
  pesanannya ditandai selesai.
- Mitra tidak bisa menerima dua pesanan yang jamnya bentrok, atau pesanan yang
  jadwalnya sudah lewat.
- Mitra bisa berangkat mulai 3 jam sebelum jadwal, ke satu pesanan dalam satu
  waktu dan mulai dari yang paling awal, lalu menyelesaikan setelah jadwalnya
  mulai.
- Jadwal paling jauh 7 hari lagi.
- Harga dihitung server. Pelanggan membayar harga layanan ditambah biaya layanan
  Rp10.000. Bagian mitra 70% dari harga layanan.
- Metode pembayaran hanya dicatat. Belum ada pembayaran sungguhan.

## Aturan pendamping

Pendamping adalah kontak yang disimpan mitra, misalnya keluarga atau relawan.
Pendampingnya sendiri tidak punya akun.

Satu mitra punya paling banyak 5 pendamping, dan tidak bisa melihat milik mitra
lain.

Error dari endpoint dikirim sebagai `{"detail": "pesan"}` yang siap ditampilkan. Kecuali 422:
`detail` berisi daftar kesalahan per field.

## Struktur

```
app/
  main.py            Membuat app dan memasang router
  core/              Dipakai semua fitur: konfigurasi, database, keamanan
  auth/              Satu folder per fitur: auth, pelanggan, pesanan, mitra,
                     pendamping
    router.py        Endpoint HTTP
    service.py       Aturan bisnis, tidak tahu soal HTTP
    schemas.py       Bentuk request dan response
    models.py        Tabel
    dependencies.py  CurrentUser dan require_role untuk fitur lain
tests/
```

## Mencoba alur pesanan

1. Di aplikasi, daftar satu akun mitra dan satu akun pelanggan.
2. Masuk sebagai pelanggan, isi alamat, lalu pesan.
3. Masuk sebagai mitra di jendela lain. Pesanannya muncul di Beranda.

## Menambah fitur

1. Buat folder baru di `app/`, misalnya `app/ulasan/`, dengan susunan yang sama.
2. Pasang router-nya di `app/main.py`.
3. Lindungi endpoint dengan dependency dari `app/auth/dependencies.py`:

   ```python
   @router.get("/ulasan/saya")
   def list_reviews(user: CurrentUser): ...

   @router.get("/ulasan", responses=MITRA_ERRORS)
   def list_mitra_reviews(mitra: CurrentMitra): ...
   ```

Aturan bisnis yang menolak suatu aksi cukup melempar `NotAllowed("pesan")` atau
`NotFound("pesan")` dari `app/core/errors.py` di `service.py`. Jawabannya menjadi
409 atau 404 dengan pesan itu.

## Setelah kolom tabel berubah

Tabel yang sudah ada tidak ikut berubah saat modelnya diubah. Tandanya: semua
permintaan dijawab 503, dan log server menulis `Unknown column`. Selama belum ada
data penting, buat ulang databasenya lalu nyalakan ulang server. Semua akun dan
pesanan di komputer itu ikut terhapus.

```sql
DROP DATABASE pijat_tunanetra;
CREATE DATABASE pijat_tunanetra CHARACTER SET utf8mb4;
```

## Test

```powershell
.venv\Scripts\python -m pytest
```

Test memakai SQLite di memori, jadi tidak menyentuh MySQL atau `.env`.
