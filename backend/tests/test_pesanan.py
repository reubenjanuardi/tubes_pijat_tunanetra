from datetime import UTC, datetime, timedelta

import pytest
from fastapi.testclient import TestClient

Headers = dict[str, str]

TOMORROW = (datetime.now(UTC) + timedelta(days=1)).replace(microsecond=0)


def account(client: TestClient, name: str, role: str) -> tuple[int, Headers]:
    """Id dan header login untuk akun baru."""
    body = {
        "email": f"{name}@example.com",
        "full_name": name.title(),
        "password": "rahasia123",
        "role": role,
    }
    user = client.post("/auth/register", json=body).json()
    token = client.post("/auth/login", json=body).json()["access_token"]
    return user["id"], {"Authorization": f"Bearer {token}"}


@pytest.fixture
def mitra(client: TestClient) -> tuple[int, Headers]:
    return account(client, "helmi", "mitra")


@pytest.fixture
def customer(client: TestClient) -> Headers:
    return account(client, "sultan", "pelanggan")[1]


def body(mitra_id: int, **changes: object) -> dict[str, object]:
    return {
        "mitra_id": mitra_id,
        "service": "refleksi",
        "duration_minutes": 60,
        "address": "Jl. Sukapura No. 10",
        "scheduled_at": TOMORROW.isoformat(),
    } | changes


@pytest.fixture
def order(client: TestClient, mitra: tuple[int, Headers], customer: Headers) -> str:
    """Path satu pesanan yang masih menunggu."""
    created = client.post("/pesanan", json=body(mitra[0]), headers=customer)
    assert created.status_code == 201
    return f"/pesanan/{created.json()['id']}"


def test_create_then_read(
    client: TestClient, mitra: tuple[int, Headers], order: str
) -> None:
    detail = client.get(order, headers=mitra[1]).json()
    assert detail == {
        "id": detail["id"],
        "customer_name": "Sultan",
        "service": "refleksi",
        "duration_minutes": 60,
        "scheduled_at": TOMORROW.isoformat().replace("+00:00", "Z"),
        "price": 80000,
        "mitra_income": 56000,
        "status": "menunggu",
        "completed_at": None,
        "address": "Jl. Sukapura No. 10",
    }
    del detail["address"]
    assert client.get("/pesanan", headers=mitra[1]).json() == [detail]


def test_price_comes_from_the_server(
    client: TestClient, mitra: tuple[int, Headers], customer: Headers
) -> None:
    data = body(mitra[0], service="tradisional", duration_minutes=90, price=1)
    created = client.post("/pesanan", json=data, headers=customer).json()
    assert (created["price"], created["mitra_income"]) == (180000, 126000)


def test_list_is_sorted_and_time_zone_is_kept(
    client: TestClient, mitra: tuple[int, Headers], customer: Headers
) -> None:
    for time in ["2099-01-02T10:00:00+07:00", "2099-01-02T02:00:00Z"]:
        data = body(mitra[0], scheduled_at=time)
        assert client.post("/pesanan", json=data, headers=customer).is_success
    times = [o["scheduled_at"] for o in client.get("/pesanan", headers=mitra[1]).json()]
    assert times == ["2099-01-02T02:00:00Z", "2099-01-02T03:00:00Z"]


@pytest.mark.parametrize(
    "changes",
    [
        {"service": "lain"},
        {"duration_minutes": 45},
        {"address": "   "},
        {"scheduled_at": "2020-01-01T10:00:00Z"},
        {"scheduled_at": "2099-01-01T10:00:00"},
    ],
)
def test_create_rejects_invalid_data(
    client: TestClient,
    mitra: tuple[int, Headers],
    customer: Headers,
    changes: dict[str, object],
) -> None:
    data = body(mitra[0], **changes)
    assert client.post("/pesanan", json=data, headers=customer).status_code == 422


def test_create_needs_an_online_mitra(
    client: TestClient, mitra: tuple[int, Headers], customer: Headers
) -> None:
    mitra_id, headers = mitra
    customer_id = client.get("/auth/me", headers=customer).json()["id"]
    for wrong_id in [999, customer_id]:
        response = client.post("/pesanan", json=body(wrong_id), headers=customer)
        assert response.status_code == 404

    assert client.get("/mitra/status", headers=headers).json() == {"is_online": True}
    for online, expected in [(False, 409), (True, 201)]:
        status = {"is_online": online}
        updated = client.put("/mitra/status", json=status, headers=headers)
        assert updated.json() == status
        assert client.get("/mitra/status", headers=headers).json() == status
        response = client.post("/pesanan", json=body(mitra_id), headers=customer)
        assert response.status_code == expected


@pytest.mark.parametrize(
    ("steps", "last_code"),
    [
        (["diterima", "selesai"], 200),
        (["ditolak"], 200),
        (["selesai"], 409),
        (["diterima", "diterima"], 409),
        (["diterima", "ditolak"], 409),
        (["ditolak", "diterima"], 409),
        (["diterima", "selesai", "ditolak"], 409),
        (["menunggu"], 422),
    ],
)
def test_status_order(
    client: TestClient,
    mitra: tuple[int, Headers],
    order: str,
    steps: list[str],
    last_code: int,
) -> None:
    *before, last = steps
    for status in before:
        assert client.patch(
            order, json={"status": status}, headers=mitra[1]
        ).is_success
    response = client.patch(order, json={"status": last}, headers=mitra[1])
    assert response.status_code == last_code
    detail = client.get(order, headers=mitra[1]).json()
    assert (detail["completed_at"] is not None) == (detail["status"] == "selesai")
    assert detail["status"] == (last if last_code == 200 else (["menunggu"] + before)[-1])


def test_only_rejected_orders_can_be_deleted(
    client: TestClient, mitra: tuple[int, Headers], order: str
) -> None:
    headers = mitra[1]
    assert client.delete(order, headers=headers).status_code == 409
    client.patch(order, json={"status": "ditolak"}, headers=headers)
    assert client.delete(order, headers=headers).status_code == 204
    assert client.get(order, headers=headers).status_code == 404
    assert client.delete(order, headers=headers).status_code == 404


def test_other_accounts_cannot_touch_the_order(
    client: TestClient, order: str, customer: Headers
) -> None:
    other_mitra = account(client, "lain", "mitra")[1]
    assert client.get("/pesanan", headers=other_mitra).json() == []
    for headers, expected in [(other_mitra, 404), (customer, 403), ({}, 401)]:
        change = {"status": "diterima"}
        assert client.get(order, headers=headers).status_code == expected
        assert client.patch(order, json=change, headers=headers).status_code == expected
        assert client.delete(order, headers=headers).status_code == expected
    assert client.get("/mitra/status", headers=customer).status_code == 403


def test_mitra_cannot_create_orders(
    client: TestClient, mitra: tuple[int, Headers]
) -> None:
    response = client.post("/pesanan", json=body(mitra[0]), headers=mitra[1])
    assert response.status_code == 403


def test_every_endpoint_is_documented(client: TestClient) -> None:
    paths = client.get("/openapi.json").json()["paths"]
    for path, operations in paths.items():
        for method, operation in operations.items():
            assert operation.get("description"), f"{method} {path}"
            assert operation["tags"], f"{method} {path}"
