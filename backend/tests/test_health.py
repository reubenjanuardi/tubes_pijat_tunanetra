"""Health check."""

from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.main import app


def test_health(client: TestClient) -> None:
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok", "database": "ok"}


def test_health_when_database_is_down(client: TestClient) -> None:
    broken = create_engine("sqlite:///folder-yang-tidak-ada/test.db")
    app.dependency_overrides[get_db] = lambda: Session(broken)
    response = client.get("/health")
    assert response.status_code == 503
    assert response.json() == {"detail": "Server sedang bermasalah. Coba lagi nanti."}
