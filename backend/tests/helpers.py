"""Dipakai test pesanan dari sisi mitra dan pelanggan."""

from datetime import UTC, datetime, timedelta

from fastapi.testclient import TestClient
from httpx import Response

Headers = dict[str, str]

TOMORROW = (datetime.now(UTC) + timedelta(days=1)).replace(microsecond=0)


def account(
    client: TestClient, name: str, role: str, gender: str | None = None
) -> Headers:
    """Header login untuk akun baru."""
    body = {
        "email": f"{name}@example.com",
        "full_name": name.title(),
        "password": "rahasia123",
        "role": role,
        "gender": gender,
    }
    assert client.post("/auth/register", json=body).status_code == 201
    token = client.post("/auth/login", json=body).json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def book(client: TestClient, customer: Headers, **changes: object) -> Response:
    """Pesan untuk besok. `scheduled_at=None` berarti sekarang."""
    body = {
        "service": "refleksi",
        "duration_minutes": 60,
        "address": "Jl. Sukapura No. 10",
        "payment_method": "tunai",
        "scheduled_at": TOMORROW.isoformat(),
    } | changes
    return client.post("/pelanggan/pesanan", json=body, headers=customer)


def move(client: TestClient, mitra: Headers, order_id: int, *steps: str) -> Response:
    """Mitra mengubah status berurutan. Mengembalikan jawaban terakhir."""
    for status in steps:
        response = client.patch(
            f"/pesanan/{order_id}", json={"status": status}, headers=mitra
        )
    return response


def cancel(client: TestClient, customer: Headers, order_id: int) -> Response:
    return client.patch(
        f"/pelanggan/pesanan/{order_id}",
        json={"status": "dibatalkan"},
        headers=customer,
    )
