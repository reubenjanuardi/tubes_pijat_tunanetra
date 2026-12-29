"""Endpoint pesanan."""

from collections.abc import Sequence
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Path, status

from app.auth.dependencies import MITRA_ERRORS, CurrentMitra, require_role
from app.auth.models import Role, User
from app.core.database import DbSession
from app.core.schemas import ErrorResponse
from app.pesanan import service
from app.pesanan.models import Order, OrderStatus
from app.pesanan.schemas import OrderCreate, OrderDetail, OrderSummary, OrderUpdate

router = APIRouter(prefix="/pesanan", tags=["Pesanan"])

OrderId = Annotated[int, Path(description="Id pesanan.", examples=[1])]

_NOT_FOUND = {
    404: {
        "model": ErrorResponse,
        "description": "Pesanan tidak ada, atau milik mitra lain",
    }
}


def _not_found() -> HTTPException:
    return HTTPException(status.HTTP_404_NOT_FOUND, "Pesanan tidak ditemukan.")


@router.post(
    "",
    status_code=status.HTTP_201_CREATED,
    response_model=OrderDetail,
    summary="Buat pesanan (pelanggan)",
    responses={
        401: MITRA_ERRORS[401],
        403: {"model": ErrorResponse, "description": "Bukan akun pelanggan"},
        404: {"model": ErrorResponse, "description": "Mitra tidak ditemukan"},
        409: {"model": ErrorResponse, "description": "Mitra sedang offline"},
    },
)
def create_order(
    data: OrderCreate,
    customer: Annotated[User, Depends(require_role(Role.PELANGGAN))],
    db: DbSession,
) -> Order:
    """Pesanan baru berstatus `menunggu` sampai dijawab mitra.

    Harga dihitung server: refleksi Rp80.000 dan tradisional Rp120.000 per 60 menit.
    """
    try:
        return service.create(db, customer, data)
    except service.MitraNotFound:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, "Mitra tidak ditemukan."
        ) from None
    except service.MitraOffline:
        raise HTTPException(
            status.HTTP_409_CONFLICT, "Mitra sedang tidak menerima pesanan."
        ) from None


@router.get(
    "",
    response_model=list[OrderSummary],
    summary="Daftar pesanan mitra",
    responses=MITRA_ERRORS,
)
def list_orders(mitra: CurrentMitra, db: DbSession) -> Sequence[Order]:
    """Semua pesanan milik mitra yang sedang masuk, urut jadwal paling awal."""
    return service.list_for_mitra(db, mitra)


@router.get(
    "/{order_id}",
    response_model=OrderDetail,
    summary="Detail satu pesanan",
    responses=MITRA_ERRORS | _NOT_FOUND,
)
def read_order(order_id: OrderId, mitra: CurrentMitra, db: DbSession) -> Order:
    """Sama seperti di daftar, ditambah alamat pelanggan."""
    try:
        return service.get_for_mitra(db, mitra, order_id)
    except service.OrderNotFound:
        raise _not_found() from None


@router.patch(
    "/{order_id}",
    response_model=OrderDetail,
    summary="Terima, tolak, atau selesaikan pesanan",
    responses=MITRA_ERRORS
    | _NOT_FOUND
    | {409: {"model": ErrorResponse, "description": "Urutan status tidak sesuai"}},
)
def update_order(
    order_id: OrderId, data: OrderUpdate, mitra: CurrentMitra, db: DbSession
) -> Order:
    """Urutan status yang diizinkan:

    - `menunggu` ke `diterima` atau `ditolak`
    - `diterima` ke `selesai`
    """
    try:
        return service.change_status(db, mitra, order_id, data.status)
    except service.OrderNotFound:
        raise _not_found() from None
    except service.InvalidStatus as error:
        if error.current == OrderStatus.MENUNGGU:
            detail = "Terima pesanan ini dulu sebelum menyelesaikannya."
        else:
            detail = f"Pesanan sudah berstatus {error.current.value}."
        raise HTTPException(status.HTTP_409_CONFLICT, detail) from None


@router.delete(
    "/{order_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Hapus pesanan yang ditolak",
    responses=MITRA_ERRORS
    | _NOT_FOUND
    | {409: {"model": ErrorResponse, "description": "Pesanan belum ditolak"}},
)
def delete_order(order_id: OrderId, mitra: CurrentMitra, db: DbSession) -> None:
    """Dihapus permanen. Pesanan yang diterima atau selesai tidak bisa dihapus."""
    try:
        service.remove(db, mitra, order_id)
    except service.OrderNotFound:
        raise _not_found() from None
    except service.InvalidStatus:
        raise HTTPException(
            status.HTTP_409_CONFLICT, "Hanya pesanan yang ditolak yang bisa dihapus."
        ) from None
