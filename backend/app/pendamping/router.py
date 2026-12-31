"""Endpoint kontak pendamping mitra."""

from collections.abc import Sequence
from typing import Annotated

from fastapi import APIRouter, Path, status

from app.auth.dependencies import MITRA_ERRORS, CurrentMitra
from app.core.database import DbSession
from app.core.schemas import ErrorResponse
from app.pendamping import service
from app.pendamping.models import Companion
from app.pendamping.schemas import CompanionInput, CompanionResponse

router = APIRouter(
    prefix="/mitra/pendamping", tags=["Pendamping"], responses=MITRA_ERRORS
)

CompanionId = Annotated[int, Path(description="Id pendamping.", examples=[1])]

_NOT_FOUND = {
    404: {
        "model": ErrorResponse,
        "description": "Pendamping tidak ada, atau milik mitra lain",
    }
}


@router.get("", response_model=list[CompanionResponse], summary="Daftar pendamping")
def list_companions(mitra: CurrentMitra, db: DbSession) -> Sequence[Companion]:
    """Urut dari yang paling lama disimpan."""
    return service.list_companions(db, mitra.id)


@router.post(
    "",
    status_code=status.HTTP_201_CREATED,
    response_model=CompanionResponse,
    summary="Tambah pendamping",
    responses={409: {"model": ErrorResponse, "description": "Sudah ada 5 pendamping"}},
)
def create_companion(
    data: CompanionInput, mitra: CurrentMitra, db: DbSession
) -> Companion:
    """Satu mitra bisa menyimpan paling banyak 5 pendamping."""
    return service.create_companion(db, mitra.id, data)


@router.get(
    "/{companion_id}",
    response_model=CompanionResponse,
    summary="Detail satu pendamping",
    responses=_NOT_FOUND,
)
def read_companion(
    companion_id: CompanionId, mitra: CurrentMitra, db: DbSession
) -> Companion:
    """Isinya sama seperti di daftar."""
    return service.get_companion(db, mitra.id, companion_id)


@router.put(
    "/{companion_id}",
    response_model=CompanionResponse,
    summary="Ubah pendamping",
    responses=_NOT_FOUND,
)
def update_companion(
    companion_id: CompanionId, data: CompanionInput, mitra: CurrentMitra, db: DbSession
) -> Companion:
    """Semua isian wajib dikirim, juga yang tidak berubah."""
    return service.update_companion(db, mitra.id, companion_id, data)


@router.delete(
    "/{companion_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Hapus pendamping",
    responses=_NOT_FOUND,
)
def delete_companion(
    companion_id: CompanionId, mitra: CurrentMitra, db: DbSession
) -> None:
    """Kontaknya hilang permanen."""
    service.delete_companion(db, mitra.id, companion_id)
