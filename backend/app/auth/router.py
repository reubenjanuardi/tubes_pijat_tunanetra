"""Endpoint auth."""

from fastapi import APIRouter, HTTPException, status

from app.auth import service
from app.auth.dependencies import CurrentUser
from app.auth.models import User
from app.auth.schemas import (
    LoginRequest,
    LoginResponse,
    RegisterRequest,
    UserResponse,
)
from app.core.database import DbSession
from app.core.schemas import ErrorResponse
from app.core.security import create_access_token

router = APIRouter(prefix="/auth", tags=["Auth"])


@router.post(
    "/register",
    status_code=status.HTTP_201_CREATED,
    response_model=UserResponse,
    summary="Daftar akun baru",
    responses={409: {"model": ErrorResponse, "description": "Email sudah terdaftar"}},
)
def register(data: RegisterRequest, db: DbSession) -> User:
    """Mendaftarkan akun sebagai `pelanggan` atau `mitra`.

    Tidak mengembalikan token. Lanjutkan dengan `POST /auth/login`.
    """
    try:
        return service.register(db, data)
    except service.EmailAlreadyRegistered:
        raise HTTPException(
            status.HTTP_409_CONFLICT, "Email sudah terdaftar. Silakan masuk."
        ) from None


# shortcut: belum ada batas percobaan login, tambahkan sebelum dipasang di internet.
@router.post(
    "/login",
    response_model=LoginResponse,
    summary="Masuk",
    responses={
        401: {"model": ErrorResponse, "description": "Email atau password salah"}
    },
)
def login(data: LoginRequest, db: DbSession) -> dict[str, object]:
    """Menukar email dan password dengan token akses.

    Pesan gagalnya sama untuk email yang tidak terdaftar dan password yang salah.
    """
    user = service.authenticate(db, data)
    if user is None:
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED, "Email atau password salah."
        )
    return {"access_token": create_access_token(user.id), "user": user}


@router.get(
    "/me",
    response_model=UserResponse,
    summary="Akun yang sedang masuk",
    responses={
        401: {"model": ErrorResponse, "description": "Token tidak ada atau tidak valid"}
    },
)
def me(user: CurrentUser) -> User:
    """Data akun pemilik token."""
    return user
