"""Tabel `orders` dan `reviews`: pesanan pijat dan ulasannya."""

from datetime import datetime
from enum import StrEnum

from sqlalchemy import JSON, Enum, ForeignKey, Index, String, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.auth.models import User
from app.core.database import Base, UtcDateTime

MITRA_SHARE_PERCENT = 70


class Service(StrEnum):
    TRADISIONAL = "tradisional"
    REFLEKSI = "refleksi"
    RELAKSASI = "relaksasi"
    OLAHRAGA = "olahraga"


class OrderStatus(StrEnum):
    MENUNGGU = "menunggu"
    DITERIMA = "diterima"
    PERJALANAN = "perjalanan"
    SELESAI = "selesai"
    DITOLAK = "ditolak"
    DIBATALKAN = "dibatalkan"


class PaymentMethod(StrEnum):
    TUNAI = "tunai"
    EWALLET = "ewallet"
    TRANSFER = "transfer"


def _values(enum: type[StrEnum]) -> list[str]:
    return [item.value for item in enum]


class Order(Base):
    __tablename__ = "orders"
    __table_args__ = (Index("ix_orders_mitra_schedule", "mitra_id", "scheduled_at"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    customer_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    mitra_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    service: Mapped[Service] = mapped_column(Enum(Service, values_callable=_values))
    duration_minutes: Mapped[int]
    address: Mapped[str] = mapped_column(String(200))
    scheduled_at: Mapped[datetime] = mapped_column(UtcDateTime)
    # Disimpan supaya jadwal bentrok bisa dicari dengan query biasa.
    ends_at: Mapped[datetime] = mapped_column(UtcDateTime)
    price: Mapped[int]
    service_fee: Mapped[int]
    payment_method: Mapped[PaymentMethod] = mapped_column(
        Enum(PaymentMethod, values_callable=_values)
    )
    status: Mapped[OrderStatus] = mapped_column(
        Enum(OrderStatus, values_callable=_values), default=OrderStatus.MENUNGGU
    )
    completed_at: Mapped[datetime | None] = mapped_column(UtcDateTime)
    # Mitra membuangnya dari daftar. Pelanggan tetap melihat riwayatnya.
    hidden_by_mitra: Mapped[bool] = mapped_column(default=False)
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())

    customer: Mapped[User] = relationship(foreign_keys=customer_id, lazy="joined")
    mitra: Mapped[User] = relationship(foreign_keys=mitra_id, lazy="joined")
    review: Mapped["Review | None"] = relationship(lazy="joined")

    @property
    def customer_name(self) -> str:
        return self.customer.full_name

    @property
    def mitra_name(self) -> str:
        return self.mitra.full_name

    @property
    def mitra_income(self) -> int:
        """Bagian mitra dalam rupiah. Sisanya untuk organisasi."""
        return self.price * MITRA_SHARE_PERCENT // 100

    @property
    def total(self) -> int:
        """Yang dibayar pelanggan."""
        return self.price + self.service_fee

    @property
    def rating(self) -> int | None:
        return self.review and self.review.rating


class Review(Base):
    """Satu pesanan paling banyak punya satu ulasan."""

    __tablename__ = "reviews"

    order_id: Mapped[int] = mapped_column(ForeignKey("orders.id"), primary_key=True)
    rating: Mapped[int]
    tags: Mapped[list[str]] = mapped_column(JSON)
    comment: Mapped[str] = mapped_column(String(500))
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
