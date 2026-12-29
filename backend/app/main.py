"""Titik masuk API Pijat Tunanetra."""

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.auth.router import router as auth_router
from app.core.config import get_settings
from app.core.database import Base, get_engine
from app.core.errors import add_error_handlers
from app.core.schemas import ErrorResponse

DESCRIPTION = """
Backend aplikasi Pijat Tunanetra untuk pelanggan dan mitra terapis.

**Mencoba endpoint yang butuh login**

1. Buat akun lewat `POST /auth/register`.
2. Masuk lewat `POST /auth/login`, lalu salin `access_token`.
3. Klik **Authorize** dan tempel tokennya.
"""

TAGS = [{"name": "Auth", "description": "Daftar, masuk, dan data akun."}]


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
