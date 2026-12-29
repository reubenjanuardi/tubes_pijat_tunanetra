"""Tabel `orders`: pesanan pijat dari pelanggan untuk satu mitra."""

from datetime import datetime
from enum import StrEnum

from sqlalchemy import Enum, ForeignKey, Index, String, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.auth.models import User
from app.core.database import Base, UtcDateTime

MITRA_SHARE_PERCENT = 70


class Service(StrEnum):
    REFLEKSI = "refleksi"
    TRADISIONAL = "tradisional"


class OrderStatus(StrEnum):
    MENUNGGU = "menunggu"
    DITERIMA = "diterima"
    DITOLAK = "ditolak"
    SELESAI = "selesai"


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
    price: Mapped[int]
    status: Mapped[OrderStatus] = mapped_column(
        Enum(OrderStatus, values_callable=_values), default=OrderStatus.MENUNGGU
    )
    completed_at: Mapped[datetime | None] = mapped_column(UtcDateTime)
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())

    customer: Mapped[User] = relationship(foreign_keys=customer_id, lazy="joined")

    @property
    def customer_name(self) -> str:
        return self.customer.full_name

    @property
    def mitra_income(self) -> int:
        """Bagian mitra dalam rupiah. Sisanya untuk organisasi."""
        return self.price * MITRA_SHARE_PERCENT // 100
