"""Tabel `mitra_status`: apakah mitra sedang menerima pesanan."""

from sqlalchemy import ForeignKey
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class MitraStatus(Base):
    """Mitra yang belum punya baris di sini dianggap online."""

    __tablename__ = "mitra_status"

    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), primary_key=True)
    is_online: Mapped[bool]
