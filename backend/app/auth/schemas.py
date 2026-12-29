"""Bentuk request dan response auth."""

from typing import Annotated, Literal

from pydantic import (
    AfterValidator,
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    StringConstraints,
)

from app.auth.models import Role

# Email disimpan huruf kecil supaya Budi@... dan budi@... tidak jadi dua akun.
Email = Annotated[EmailStr, Field(max_length=254), AfterValidator(str.lower)]
FullName = Annotated[
    str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)
]


class RegisterRequest(BaseModel):
    email: Email = Field(examples=["budi@example.com"])
    full_name: FullName = Field(examples=["Budi Santoso"])
    password: str = Field(min_length=6, max_length=128, examples=["rahasia123"])
    role: Role = Field(description="Tidak bisa diubah setelah mendaftar.")


class LoginRequest(BaseModel):
    email: Email = Field(examples=["budi@example.com"])
    password: str = Field(max_length=128, examples=["rahasia123"])


class UserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    email: str
    full_name: str
    role: Role


class LoginResponse(BaseModel):
    access_token: str = Field(description="Kirim di header `Authorization: Bearer`.")
    token_type: Literal["bearer"] = "bearer"
    user: UserResponse
