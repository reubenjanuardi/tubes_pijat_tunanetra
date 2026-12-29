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

Error dari endpoint dikirim sebagai `{"detail": "pesan"}` yang siap ditampilkan. Kecuali 422:
`detail` berisi daftar kesalahan per field.

## Struktur

```
app/
  main.py            Membuat app dan memasang router
  core/              Dipakai semua fitur: konfigurasi, database, keamanan
  auth/              Satu folder per fitur
    router.py        Endpoint HTTP
    service.py       Aturan bisnis, tidak tahu soal HTTP
    schemas.py       Bentuk request dan response
    models.py        Tabel
    dependencies.py  CurrentUser dan require_role untuk fitur lain
tests/
```

## Menambah fitur

1. Buat folder baru di `app/`, misalnya `app/pesanan/`, dengan susunan yang sama.
2. Pasang router-nya di `app/main.py`.
3. Lindungi endpoint dengan dependency dari `app/auth/dependencies.py`:

   ```python
   @router.get("/pesanan/saya")
   def pesanan_saya(user: CurrentUser): ...

   @router.get("/pesanan/masuk")
   def pesanan_masuk(mitra: Annotated[User, Depends(require_role(Role.MITRA))]): ...
   ```

Tabel yang sudah ada tidak ikut berubah saat modelnya diubah. Selama belum ada
data penting, hapus tabelnya lalu nyalakan ulang server.

## Test

```powershell
.venv\Scripts\python -m pytest
```

Test memakai SQLite di memori, jadi tidak menyentuh MySQL atau `.env`.
