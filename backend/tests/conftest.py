"""Test berjalan di SQLite dalam memori, tidak menyentuh MySQL atau `.env`."""

import os
from collections.abc import Iterator

# Harus sebelum import app: konfigurasi dibaca saat app dibuat.
os.environ["DATABASE_URL"] = "sqlite://"
os.environ["JWT_SECRET"] = "kunci-khusus-test-minimal-32-karakter"

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session
from sqlalchemy.pool import StaticPool

from app.core.database import Base, get_db
from app.main import app
from helpers import Headers, account


@pytest.fixture
def client() -> Iterator[TestClient]:
    engine = create_engine(
        "sqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)

    def override() -> Iterator[Session]:
        with Session(engine) as session:
            yield session

    app.dependency_overrides[get_db] = override
    yield TestClient(app)
    app.dependency_overrides.clear()


@pytest.fixture
def mitra(client: TestClient) -> Headers:
    return account(client, "helmi", "mitra", "pria")


@pytest.fixture
def customer(client: TestClient) -> Headers:
    return account(client, "sultan", "pelanggan")
