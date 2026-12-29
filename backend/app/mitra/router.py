"""Endpoint status mitra."""

from fastapi import APIRouter

from app.auth.dependencies import MITRA_ERRORS, CurrentMitra
from app.core.database import DbSession
from app.mitra import service
from app.mitra.schemas import OnlineStatus

router = APIRouter(prefix="/mitra", tags=["Mitra"], responses=MITRA_ERRORS)


@router.get("/status", summary="Lihat status online")
def read_status(mitra: CurrentMitra, db: DbSession) -> OnlineStatus:
    """Mitra baru langsung online."""
    return OnlineStatus(is_online=service.is_online(db, mitra.id))


@router.put("/status", summary="Ubah status online")
def update_status(
    data: OnlineStatus, mitra: CurrentMitra, db: DbSession
) -> OnlineStatus:
    """Saat offline, pelanggan tidak bisa membuat pesanan baru untuk mitra ini.

    Pesanan yang sudah masuk tetap bisa dijawab.
    """
    service.set_online(db, mitra.id, data.is_online)
    return data
