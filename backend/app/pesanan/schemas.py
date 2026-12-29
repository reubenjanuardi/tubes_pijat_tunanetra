"""Bentuk request dan response pesanan."""

from datetime import UTC, datetime, timedelta
from typing import Annotated, Literal

from pydantic import (
    AfterValidator,
    AwareDatetime,
    BaseModel,
    ConfigDict,
    Field,
    StringConstraints,
)

from app.pesanan.models import OrderStatus, Service


def _in_future(value: datetime) -> datetime:
    if value <= datetime.now(UTC):
        raise ValueError("jadwal harus di masa depan")
    return value


Address = Annotated[
    str, StringConstraints(strip_whitespace=True, min_length=1, max_length=200)
]
FutureTime = Annotated[AwareDatetime, AfterValidator(_in_future)]

# Dihitung saat server mulai, supaya contoh di Swagger bisa langsung dikirim.
_EXAMPLE_TIME = (datetime.now(UTC) + timedelta(days=1)).replace(
    hour=3, minute=30, second=0, microsecond=0
)


class OrderCreate(BaseModel):
    mitra_id: int = Field(description="Id akun mitra yang dipesan.", examples=[1])
    service: Service
    duration_minutes: Literal[60, 90, 120]
    address: Address = Field(examples=["Jl. Sukapura No. 10, Bandung"])
    scheduled_at: FutureTime = Field(
        description="Wajib memakai zona waktu, misalnya `Z` atau `+07:00`.",
        examples=[_EXAMPLE_TIME.isoformat()],
    )


class OrderUpdate(BaseModel):
    status: Literal[OrderStatus.DITERIMA, OrderStatus.DITOLAK, OrderStatus.SELESAI]


class OrderSummary(BaseModel):
    """Isi daftar pesanan. Alamat hanya ada di detail."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    customer_name: str
    service: Service
    duration_minutes: int
    scheduled_at: datetime = Field(description="Dalam UTC.")
    price: int = Field(description="Harga yang dibayar pelanggan, dalam rupiah.")
    mitra_income: int = Field(description="Bagian mitra (70%), dalam rupiah.")
    status: OrderStatus
    completed_at: datetime | None = Field(
        description="Kapan ditandai `selesai`, dalam UTC. Dasar hitungan pendapatan."
    )


class OrderDetail(OrderSummary):
    address: str
