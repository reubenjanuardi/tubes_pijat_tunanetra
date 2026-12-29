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
| `POST /pesanan` | Membuat pesanan | Pelanggan |
| `GET /pesanan` | Daftar pesanan milik mitra | Mitra |
| `GET /pesanan/{id}` | Detail satu pesanan, termasuk alamat | Mitra |
| `PATCH /pesanan/{id}` | Menerima, menolak, atau menyelesaikan pesanan | Mitra |
| `DELETE /pesanan/{id}` | Menghapus pesanan yang ditolak | Mitra |
| `GET /mitra/status` | Melihat status online | Mitra |
| `PUT /mitra/status` | Mengubah status online | Mitra |

Status pesanan: `menunggu` menjadi `diterima` atau `ditolak`, lalu `diterima`
menjadi `selesai`. Harga dihitung server, dan bagian mitra 70%.

Error dari endpoint dikirim sebagai `{"detail": "pesan"}` yang siap ditampilkan. Kecuali 422:
`detail` berisi daftar kesalahan per field.

## Struktur

```
app/
  main.py            Membuat app dan memasang router
  core/              Dipakai semua fitur: konfigurasi, database, keamanan
  auth/              Satu folder per fitur: auth, pesanan, mitra
    router.py        Endpoint HTTP
    service.py       Aturan bisnis, tidak tahu soal HTTP
    schemas.py       Bentuk request dan response
    models.py        Tabel
    dependencies.py  CurrentUser dan require_role untuk fitur lain
tests/
```

## Membuat pesanan contoh

Layar pemesanan untuk pelanggan belum ada, jadi pesanan dibuat dari Swagger:

1. Daftar satu akun `mitra` dan satu akun `pelanggan` lewat `POST /auth/register`.
   Catat `id` mitranya.
2. Masuk sebagai pelanggan, lalu tempel tokennya lewat tombol **Authorize**.
3. Kirim `POST /pesanan` dengan `mitra_id` tadi.
4. Masuk ke aplikasi sebagai mitra. Pesanannya muncul di Beranda.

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

Tabel yang sudah ada tidak ikut berubah saat modelnya diubah. Selama belum ada
data penting, hapus tabelnya lalu nyalakan ulang server.

## Test

```powershell
.venv\Scripts\python -m pytest
```

Test memakai SQLite di memori, jadi tidak menyentuh MySQL atau `.env`.
