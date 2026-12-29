"""Aturan bisnis auth. Tidak tahu soal HTTP."""

from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.auth.models import User
from app.auth.schemas import LoginRequest, RegisterRequest
from app.core.security import hash_password, verify_password


class EmailAlreadyRegistered(Exception):
    """Email sudah dipakai akun lain."""


def register(db: Session, data: RegisterRequest) -> User:
    user = User(
        email=data.email,
        full_name=data.full_name,
        password_hash=hash_password(data.password),
        role=data.role,
        gender=data.gender,
    )
    db.add(user)
    try:
        db.commit()
    except IntegrityError as error:
        # Mengandalkan UNIQUE di database, bukan cek dulu lalu simpan: dua
        # pendaftaran bersamaan tetap tidak bisa lolos dua-duanya.
        db.rollback()
        raise EmailAlreadyRegistered from error
    return user


def authenticate(db: Session, data: LoginRequest) -> User | None:
    """User yang cocok, atau None bila email atau password salah."""
    user = db.scalar(select(User).where(User.email == data.email))
    matches = verify_password(data.password, user.password_hash if user else None)
    return user if matches else None
