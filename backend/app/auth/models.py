"""Tabel `users`: akun pelanggan dan mitra."""

from datetime import datetime
from enum import StrEnum

from sqlalchemy import Enum, String, func
from sqlalchemy.dialects.mysql import VARCHAR
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class Role(StrEnum):
    PELANGGAN = "pelanggan"
    MITRA = "mitra"


class Gender(StrEnum):
    PRIA = "pria"
    WANITA = "wanita"


class User(Base):
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(primary_key=True)
    # Collation bawaan MySQL menganggap jose@ dan josé@ sama.
    email: Mapped[str] = mapped_column(
        String(254).with_variant(VARCHAR(254, collation="utf8mb4_bin"), "mysql"),
        unique=True,
    )
    full_name: Mapped[str] = mapped_column(String(100))
    password_hash: Mapped[str] = mapped_column(String(255))
    role: Mapped[Role] = mapped_column(
        Enum(Role, values_callable=lambda roles: [role.value for role in roles])
    )
    # Dipakai saat pelanggan meminta terapis pria atau wanita. Pelanggan sendiri
    # tidak ditanya.
    gender: Mapped[Gender | None] = mapped_column(
        Enum(Gender, values_callable=lambda items: [item.value for item in items])
    )
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
