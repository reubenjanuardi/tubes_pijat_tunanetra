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

from app.auth.models import Gender
from app.pesanan.models import OrderStatus, PaymentMethod, Service

# Jadwal mitra di aplikasi menampilkan hari ini sampai 7 hari lagi. Ubah
# keduanya bersamaan.
MAX_DAYS_AHEAD = 7


def _bookable(value: datetime) -> datetime:
    now = datetime.now(UTC)
    if value <= now:
        raise ValueError("jadwal harus di masa depan")
    if value > now + timedelta(days=MAX_DAYS_AHEAD):
        raise ValueError(f"jadwal paling jauh {MAX_DAYS_AHEAD} hari lagi")
    return value.replace(microsecond=0)


Address = Annotated[
    str, StringConstraints(strip_whitespace=True, min_length=1, max_length=200)
]
Duration = Literal[60, 90, 120]
BookingTime = Annotated[AwareDatetime, AfterValidator(_bookable)]

# Dihitung saat server mulai, supaya contoh di Swagger bisa langsung dikirim.
_EXAMPLE_TIME = (datetime.now(UTC) + timedelta(days=1)).replace(
    hour=3, minute=30, second=0, microsecond=0
)


class OrderCreate(BaseModel):
    service: Service
    duration_minutes: Duration
    address: Address = Field(examples=["Jl. Sukapura No. 10, Bandung"])
    payment_method: PaymentMethod = Field(
        description="Hanya dicatat. Belum ada pembayaran sungguhan."
    )
    therapist_gender: Gender | None = Field(
        default=None, description="Kosongkan bila bebas."
    )
    scheduled_at: BookingTime | None = Field(
        default=None,
        description=(
            "Kosongkan untuk sekarang. Bila diisi, wajib memakai zona waktu, "
            f"misalnya `Z` atau `+07:00`, dan paling jauh {MAX_DAYS_AHEAD} hari lagi."
        ),
        examples=[_EXAMPLE_TIME.isoformat()],
    )


class OrderUpdate(BaseModel):
    """Status yang boleh diisi mitra."""

    status: Literal[
        OrderStatus.DITERIMA,
        OrderStatus.DITOLAK,
        OrderStatus.PERJALANAN,
        OrderStatus.SELESAI,
    ]


class OrderBase(BaseModel):
    """Isi yang sama untuk mitra dan pelanggan."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    service: Service
    duration_minutes: int
    scheduled_at: datetime = Field(description="Dalam UTC.")
    price: int = Field(description="Harga layanan dalam rupiah, tanpa biaya layanan.")
    total: int = Field(
        description="Yang dibayar pelanggan: `price` ditambah biaya layanan."
    )
    payment_method: PaymentMethod
    status: OrderStatus


class OrderSummary(OrderBase):
    """Isi daftar pesanan mitra. Alamat hanya ada di detail."""

    customer_name: str
    mitra_income: int = Field(description="Bagian mitra (70%), dalam rupiah.")
    completed_at: datetime | None = Field(
        description="Kapan ditandai `selesai`, dalam UTC. Dasar hitungan pendapatan."
    )


class OrderDetail(OrderSummary):
    address: str
