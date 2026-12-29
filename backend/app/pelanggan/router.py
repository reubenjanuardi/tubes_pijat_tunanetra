"""Endpoint pelanggan: harga, alamat, pesanan, dan ulasan."""

from collections.abc import Sequence
from typing import Annotated, get_args

from fastapi import APIRouter, Path, status

from app.auth.dependencies import CUSTOMER_ERRORS, CurrentCustomer
from app.core.database import DbSession
from app.core.schemas import ErrorResponse
from app.pelanggan import service
from app.pelanggan.schemas import (
    AddressUpdate,
    Catalog,
    CustomerOrder,
    CustomerOrderDetail,
    OrderCancel,
    Price,
    ReviewCreate,
    SavedAddress,
    ServicePrices,
)
from app.pesanan import service as orders
from app.pesanan.models import Order
from app.pesanan.schemas import Duration, OrderCreate

router = APIRouter(prefix="/pelanggan", tags=["Pelanggan"], responses=CUSTOMER_ERRORS)

OrderId = Annotated[int, Path(description="Id pesanan.", examples=[1])]

_NOT_FOUND = {
    404: {
        "model": ErrorResponse,
        "description": "Pesanan tidak ada, atau milik pelanggan lain",
    }
}


@router.get("/layanan", summary="Daftar layanan dan harganya")
def read_catalog(_: CurrentCustomer) -> Catalog:
    """Harga untuk setiap layanan dan durasi. Aplikasi tidak menghitung sendiri."""
    return Catalog(
        service_fee=orders.SERVICE_FEE,
        services=[
            ServicePrices(
                service=item,
                prices=[
                    Price(duration_minutes=m, price=orders.price_for(item, m))
                    for m in get_args(Duration)
                ],
            )
            for item in orders.RATES
        ],
    )


@router.get("/alamat", summary="Lihat alamat tersimpan")
def read_address(customer: CurrentCustomer, db: DbSession) -> SavedAddress:
    """Alamat yang dipakai aplikasi untuk mengisi pesanan baru."""
    return SavedAddress(address=service.get_address(db, customer.id))


@router.put("/alamat", summary="Simpan alamat")
def update_address(
    data: AddressUpdate, customer: CurrentCustomer, db: DbSession
) -> SavedAddress:
    """Menggantikan alamat lama. Pesanan yang sudah dibuat tidak ikut berubah."""
    service.save_address(db, customer.id, data.address)
    return SavedAddress(address=data.address)


@router.post(
    "/pesanan",
    status_code=status.HTTP_201_CREATED,
    response_model=CustomerOrder,
    summary="Buat pesanan",
    responses={
        409: {
            "model": ErrorResponse,
            "description": "Tidak ada mitra yang kosong, atau pelanggan sudah punya "
            "pesanan di jam itu",
        }
    },
)
def create_order(data: OrderCreate, customer: CurrentCustomer, db: DbSession) -> Order:
    """Server memilih mitra yang online, cocok, dan kosong di jam itu.

    Pesanan baru berstatus `menunggu` sampai dijawab mitra. Harganya dihitung server.
    """
    return orders.create(db, customer, data)


@router.get(
    "/pesanan", response_model=list[CustomerOrder], summary="Daftar pesanan saya"
)
def list_orders(customer: CurrentCustomer, db: DbSession) -> Sequence[Order]:
    """Semua pesanan pelanggan yang sedang masuk, urut jadwal paling awal."""
    return orders.list_for_customer(db, customer)


@router.get("/pesanan/{order_id}", summary="Detail pesanan saya", responses=_NOT_FOUND)
def read_order(
    order_id: OrderId, customer: CurrentCustomer, db: DbSession
) -> CustomerOrderDetail:
    """Sama seperti di daftar, ditambah nilai ulasan mitranya."""
    return _detail(db, orders.get_for_customer(db, customer, order_id))


@router.patch(
    "/pesanan/{order_id}",
    response_model=CustomerOrderDetail,
    summary="Batalkan pesanan",
    responses=_NOT_FOUND
    | {409: {"model": ErrorResponse, "description": "Sudah tidak bisa dibatalkan"}},
)
def cancel_order(
    order_id: OrderId, _: OrderCancel, customer: CurrentCustomer, db: DbSession
) -> CustomerOrderDetail:
    """Bisa selama mitra belum berangkat, tanpa biaya."""
    return _detail(db, orders.cancel(db, customer, order_id))


@router.post(
    "/pesanan/{order_id}/ulasan",
    status_code=status.HTTP_201_CREATED,
    response_model=CustomerOrderDetail,
    summary="Beri ulasan",
    responses=_NOT_FOUND
    | {409: {"model": ErrorResponse, "description": "Belum selesai, atau sudah diulas"}},
)
def create_review(
    order_id: OrderId, data: ReviewCreate, customer: CurrentCustomer, db: DbSession
) -> CustomerOrderDetail:
    """Satu ulasan untuk satu pesanan yang sudah `selesai`. Tidak bisa diubah."""
    order = orders.add_review(
        db,
        customer,
        order_id,
        rating=data.rating,
        tags=sorted(data.tags),
        comment=data.comment,
    )
    return _detail(db, order)


def _detail(db: DbSession, order: Order) -> CustomerOrderDetail:
    rating, count = orders.mitra_rating(db, order.mitra_id)
    return CustomerOrderDetail(
        **CustomerOrder.model_validate(order).model_dump(),
        mitra_rating=rating,
        mitra_review_count=count,
    )
