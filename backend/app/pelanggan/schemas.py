"""Bentuk request dan response pelanggan."""

from enum import StrEnum
from typing import Annotated, Literal

from pydantic import BaseModel, Field, StringConstraints

from app.pesanan.models import OrderStatus, Service
from app.pesanan.schemas import Address, OrderBase


class Price(BaseModel):
    duration_minutes: int
    price: int = Field(description="Dalam rupiah, belum termasuk biaya layanan.")


class ServicePrices(BaseModel):
    service: Service
    prices: list[Price]


class Catalog(BaseModel):
    service_fee: int = Field(description="Ditambahkan ke setiap pesanan, dalam rupiah.")
    services: list[ServicePrices]


class AddressUpdate(BaseModel):
    address: Address = Field(
        description="Sertakan patokan supaya mudah ditemukan.",
        examples=["Jl. Sukapura No. 10, Bandung. Pagar cokelat, dekat musala."],
    )


class SavedAddress(BaseModel):
    address: str | None = Field(description="`null` bila belum pernah diisi.")


class CustomerOrder(OrderBase):
    mitra_name: str
    address: str
    service_fee: int
    rating: int | None = Field(
        description="Bintang dari pelanggan ini. `null` bila belum diulas."
    )


class CustomerOrderDetail(CustomerOrder):
    mitra_rating: float | None = Field(
        description="Rata-rata bintang mitra. `null` bila belum ada ulasan."
    )
    mitra_review_count: int


class OrderCancel(BaseModel):
    status: Literal[OrderStatus.DIBATALKAN]


class ReviewTag(StrEnum):
    RAMAH = "ramah"
    PROFESIONAL = "profesional"
    TEPAT_WAKTU = "tepat_waktu"
    NYAMAN = "nyaman"


class ReviewCreate(BaseModel):
    rating: int = Field(ge=1, le=5, examples=[5])
    tags: set[ReviewTag] = Field(default_factory=set, examples=[["ramah"]])
    comment: Annotated[
        str, StringConstraints(strip_whitespace=True, max_length=500)
    ] = Field(default="", examples=["Tekanannya pas."])
