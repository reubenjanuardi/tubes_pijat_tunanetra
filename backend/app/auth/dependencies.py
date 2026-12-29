"""Dependency untuk endpoint yang butuh login.

    @router.get("/profil")
    def profil(user: CurrentUser): ...

    @router.get("/pesanan", responses=MITRA_ERRORS)
    def list_orders(mitra: CurrentMitra): ...
"""

from collections.abc import Callable
from typing import Annotated, Any

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.auth.models import Role, User
from app.core.database import DbSession
from app.core.schemas import ErrorResponse
from app.core.security import read_access_token

_bearer = HTTPBearer(
    auto_error=False, description="Tempel `access_token` dari `POST /auth/login`."
)


def get_current_user(
    db: DbSession,
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer)],
) -> User:
    user_id = read_access_token(credentials.credentials) if credentials else None
    user = db.get(User, user_id) if user_id is not None else None
    if user is None:
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED,
            "Sesi tidak valid atau sudah berakhir. Silakan masuk lagi.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return user


CurrentUser = Annotated[User, Depends(get_current_user)]


def require_role(role: Role) -> Callable[[User], User]:
    def check(user: CurrentUser) -> User:
        if user.role != role:
            raise HTTPException(
                status.HTTP_403_FORBIDDEN, f"Hanya untuk akun {role.value}."
            )
        return user

    return check


def _role_errors(role: Role) -> dict[int | str, dict[str, Any]]:
    return {
        401: {"model": ErrorResponse, "description": "Token tidak ada atau tidak valid"},
        403: {"model": ErrorResponse, "description": f"Bukan akun {role.value}"},
    }


CurrentMitra = Annotated[User, Depends(require_role(Role.MITRA))]
CurrentCustomer = Annotated[User, Depends(require_role(Role.PELANGGAN))]

# Untuk `responses=` di endpoint yang memakai dependency di atas.
MITRA_ERRORS = _role_errors(Role.MITRA)
CUSTOMER_ERRORS = _role_errors(Role.PELANGGAN)
