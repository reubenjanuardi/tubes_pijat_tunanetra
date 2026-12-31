"""Bentuk request dan response pendamping."""

import re
from typing import Annotated

from pydantic import BaseModel, BeforeValidator, ConfigDict, Field, StringConstraints


def _without_separators(value: object) -> object:
    """0812-3456 7890 menjadi 081234567890."""
    return re.sub(r"[\s().-]", "", value) if isinstance(value, str) else value


Phone = Annotated[
    str, BeforeValidator(_without_separators), Field(pattern=r"^\+?[0-9]{8,15}$")
]


class CompanionInput(BaseModel):
    name: Annotated[
        str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)
    ] = Field(examples=["Rina"])
    relation: Annotated[
        str, StringConstraints(strip_whitespace=True, min_length=1, max_length=50)
    ] = Field(description="Hubungannya dengan mitra.", examples=["Kakak"])
    phone: Phone = Field(
        description="8 sampai 15 angka. Spasi dan tanda hubung dibuang.",
        examples=["081234567890"],
    )


class CompanionResponse(CompanionInput):
    model_config = ConfigDict(from_attributes=True)

    id: int
