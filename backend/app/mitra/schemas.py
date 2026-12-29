"""Bentuk request dan response mitra."""

from pydantic import BaseModel, Field


class OnlineStatus(BaseModel):
    is_online: bool = Field(description="`false`: tidak menerima pesanan baru.")
