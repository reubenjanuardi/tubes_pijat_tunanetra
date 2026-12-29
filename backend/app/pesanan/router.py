"""Endpoint pesanan untuk mitra. Sisi pelanggan ada di `app/pelanggan/`."""

from collections.abc import Sequence
from typing import Annotated

from fastapi import APIRouter, Path, status

from app.auth.dependencies import MITRA_ERRORS, CurrentMitra
from app.core.database import DbSession
from app.core.schemas import ErrorResponse
from app.pesanan import service
from app.pesanan.models import Order
from app.pesanan.schemas import OrderDetail, OrderSummary, OrderUpdate

router = APIRouter(prefix="/pesanan", tags=["Pesanan"], responses=MITRA_ERRORS)

OrderId = Annotated[int, Path(description="Id pesanan.", examples=[1])]

_NOT_FOUND = {
    404: {
        "model": ErrorResponse,
        "description": "Pesanan tidak ada, atau milik mitra lain",
    }
}


@router.get("", response_model=list[OrderSummary], summary="Daftar pesanan mitra")
def list_orders(mitra: CurrentMitra, db: DbSession) -> Sequence[Order]:
    """Semua pesanan milik mitra yang sedang masuk, urut jadwal paling awal."""
    return service.list_for_mitra(db, mitra)


@router.get(
    "/{order_id}",
    response_model=OrderDetail,
    summary="Detail satu pesanan",
    responses=_NOT_FOUND,
)
def read_order(order_id: OrderId, mitra: CurrentMitra, db: DbSession) -> Order:
    """Sama seperti di daftar, ditambah alamat pelanggan."""
    return service.get_for_mitra(db, mitra, order_id)


@router.patch(
    "/{order_id}",
    response_model=OrderDetail,
    summary="Terima, tolak, berangkat, atau selesaikan pesanan",
    responses=_NOT_FOUND
    | {
        409: {
            "model": ErrorResponse,
            "description": "Urutan status, jam, atau jadwalnya tidak mengizinkan",
        }
    },
)
def update_order(
    order_id: OrderId, data: OrderUpdate, mitra: CurrentMitra, db: DbSession
) -> Order:
    """Urutan status yang diizinkan:

    - `menunggu` ke `diterima` atau `ditolak`. Tidak bisa menerima dua pesanan
      yang jamnya bentrok, atau pesanan yang jadwalnya sudah lewat.
    - `diterima` ke `perjalanan`, mulai 3 jam sebelum jadwal. Hanya satu pesanan
      dalam satu waktu, mulai dari yang jadwalnya paling awal.
    - `perjalanan` ke `selesai`, setelah jadwalnya mulai.
    """
    return service.change_status(db, mitra, order_id, data.status)


@router.delete(
    "/{order_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Hapus pesanan dari daftar mitra",
    responses=_NOT_FOUND
    | {
        409: {
            "model": ErrorResponse,
            "description": "Pesanan belum ditolak atau dibatalkan",
        }
    },
)
def delete_order(order_id: OrderId, mitra: CurrentMitra, db: DbSession) -> None:
    """Hanya untuk pesanan yang `ditolak` atau `dibatalkan`.

    Pesanannya hilang dari daftar mitra, tapi tetap ada di riwayat pelanggan.
    """
    service.hide(db, mitra, order_id)
