"""Tabel `companions`: orang yang bisa dihubungi mitra saat butuh bantuan."""

from sqlalchemy import ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class Companion(Base):
    """Kontak milik satu mitra. Pendampingnya sendiri tidak punya akun."""

    __tablename__ = "companions"

    id: Mapped[int] = mapped_column(primary_key=True)
    mitra_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    name: Mapped[str] = mapped_column(String(100))
    relation: Mapped[str] = mapped_column(String(50))
    phone: Mapped[str] = mapped_column(String(16))
