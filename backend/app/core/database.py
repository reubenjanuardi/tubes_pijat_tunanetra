"""Koneksi database dan sesi per request."""

from collections.abc import Iterator
from datetime import UTC, datetime
from functools import lru_cache
from typing import Annotated

from fastapi import Depends
from sqlalchemy import DateTime, Dialect, Engine, TypeDecorator, create_engine
from sqlalchemy.orm import DeclarativeBase, Session

from app.core.config import get_settings


class Base(DeclarativeBase):
    """Induk semua model tabel."""


class UtcDateTime(TypeDecorator[datetime]):
    """Waktu dengan zona. MySQL membuang zonanya, jadi disimpan sebagai UTC."""

    impl = DateTime
    cache_ok = True

    def process_bind_param(
        self, value: datetime | None, dialect: Dialect
    ) -> datetime | None:
        return value and value.astimezone(UTC).replace(tzinfo=None)

    def process_result_value(
        self, value: datetime | None, dialect: Dialect
    ) -> datetime | None:
        return value and value.replace(tzinfo=UTC)


@lru_cache
def get_engine() -> Engine:
    # pool_pre_ping: MySQL memutus koneksi yang lama menganggur.
    # shortcut: paling banyak 15 koneksi. Lebih dari sekitar 40 request bersamaan
    # akan antre lalu gagal; lepas koneksi lebih awal sebelum dipakai seramai itu.
    return create_engine(get_settings().database_url, pool_pre_ping=True)


def get_db() -> Iterator[Session]:
    with Session(get_engine()) as session:
        yield session


DbSession = Annotated[Session, Depends(get_db)]
