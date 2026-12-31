"""Health check: apakah server dan databasenya siap dipakai."""

from typing import Literal

from fastapi import APIRouter
from pydantic import BaseModel
from sqlalchemy import text

from app.core.database import DbSession

router = APIRouter(tags=["Health"])


class Health(BaseModel):
    status: Literal["ok"] = "ok"
    database: Literal["ok"] = "ok"


@router.get("/health", summary="Cek kondisi server")
def read_health(db: DbSession) -> Health:
    """Tidak perlu login. Dijawab 503 bila database tidak bisa dihubungi."""
    # Bila gagal, handler di `app/core/errors.py` yang menjawab 503.
    db.execute(text("SELECT 1"))
    return Health()
