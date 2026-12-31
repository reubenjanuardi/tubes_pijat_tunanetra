"""Titik masuk API Pijat Tunanetra."""

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.auth.router import router as auth_router
from app.core.config import get_settings
from app.core.database import Base, get_engine
from app.core.errors import add_error_handlers
from app.core.health import router as health_router
from app.core.schemas import ErrorResponse
from app.mitra.router import router as mitra_router
from app.pelanggan.router import router as pelanggan_router
from app.pendamping.router import router as pendamping_router
from app.pesanan.router import router as pesanan_router

DESCRIPTION = """
Backend aplikasi Pijat Tunanetra untuk pelanggan dan mitra terapis.

**Mencoba endpoint yang butuh login**

1. Buat akun lewat `POST /auth/register`.
2. Masuk lewat `POST /auth/login`, lalu salin `access_token`.
3. Klik **Authorize** dan tempel tokennya.

**Mencoba alur pesanan**

1. Buat satu akun `mitra` dan satu akun `pelanggan`.
2. Masuk sebagai pelanggan, lalu buat pesanan lewat `POST /pelanggan/pesanan`.
   Server yang memilih mitranya.
3. Masuk sebagai mitra, lalu jawab pesanannya lewat `PATCH /pesanan/{order_id}`.
4. Setelah `selesai`, pelanggan bisa mengirim ulasan.
"""

TAGS = [
    {"name": "Auth", "description": "Daftar, masuk, dan data akun."},
    {"name": "Pelanggan", "description": "Memesan pijat, membatalkan, dan mengulas."},
    {"name": "Pesanan", "description": "Pesanan yang masuk ke mitra."},
    {"name": "Mitra", "description": "Status kerja mitra."},
    {"name": "Pendamping", "description": "Kontak yang bisa membantu mitra."},
    {"name": "Health", "description": "Kondisi server dan database."},
]


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    # shortcut: hanya membuat tabel yang belum ada, tidak mengubah tabel lama.
    # Ganti ke Alembic saat kolom tabel yang sudah berisi data perlu diubah.
    Base.metadata.create_all(get_engine())
    yield


app = FastAPI(
    title="Pijat Tunanetra API",
    description=DESCRIPTION,
    version="0.1.0",
    openapi_tags=TAGS,
    lifespan=lifespan,
    responses={503: {"model": ErrorResponse, "description": "Database tidak bisa dihubungi"}},
)
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=get_settings().cors_origin_regex,
    allow_methods=["*"],
    allow_headers=["*"],
)
add_error_handlers(app)
app.include_router(auth_router)
app.include_router(pelanggan_router)
app.include_router(pesanan_router)
app.include_router(mitra_router)
app.include_router(pendamping_router)
app.include_router(health_router)
