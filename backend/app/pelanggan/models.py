"""Tabel `customer_addresses`: alamat tersimpan pelanggan."""

from sqlalchemy import ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class CustomerAddress(Base):
    """Satu pelanggan punya satu alamat."""

    __tablename__ = "customer_addresses"

    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), primary_key=True)
    address: Mapped[str] = mapped_column(String(200))
