"""Pesanan dari sisi mitra."""

from datetime import UTC, datetime, timedelta

import pytest
from fastapi.testclient import TestClient
from helpers import TOMORROW, Headers, account, book, cancel, move

from app.pesanan import service


@pytest.fixture
def order(client: TestClient, mitra: Headers, customer: Headers) -> int:
    """Id satu pesanan untuk sekarang yang masih menunggu."""
    return book(client, customer, scheduled_at=None).json()["id"]


def test_mitra_reads_the_order(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    order_id = book(client, customer).json()["id"]
    detail = client.get(f"/pesanan/{order_id}", headers=mitra).json()
    assert detail == {
        "id": order_id,
        "customer_name": "Sultan",
        "service": "refleksi",
        "duration_minutes": 60,
        "scheduled_at": TOMORROW.isoformat().replace("+00:00", "Z"),
        "price": 80000,
        "total": 90000,
        "payment_method": "tunai",
        "mitra_income": 56000,
        "status": "menunggu",
        "completed_at": None,
        "address": "Jl. Sukapura No. 10",
    }
    del detail["address"]
    assert client.get("/pesanan", headers=mitra).json() == [detail]


@pytest.mark.parametrize(
    ("steps", "last_code"),
    [
        (["diterima", "perjalanan", "selesai"], 200),
        (["ditolak"], 200),
        (["perjalanan"], 409),
        (["selesai"], 409),
        (["diterima", "diterima"], 409),
        (["diterima", "ditolak"], 409),
        (["diterima", "selesai"], 409),
        (["ditolak", "diterima"], 409),
        (["diterima", "perjalanan", "selesai", "ditolak"], 409),
        (["menunggu"], 422),
        (["dibatalkan"], 422),
    ],
)
def test_status_order(
    client: TestClient, mitra: Headers, order: int, steps: list[str], last_code: int
) -> None:
    *before, last = steps
    if before:
        assert move(client, mitra, order, *before).is_success
    assert move(client, mitra, order, last).status_code == last_code
    detail = client.get(f"/pesanan/{order}", headers=mitra).json()
    assert (detail["completed_at"] is not None) == (detail["status"] == "selesai")
    assert detail["status"] == (last if last_code == 200 else ["menunggu", *before][-1])


def test_cannot_leave_or_finish_too_early(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    tomorrow = book(client, customer).json()["id"]
    response = move(client, mitra, tomorrow, "diterima", "perjalanan")
    assert response.status_code == 409
    assert "3 jam" in response.json()["detail"]

    # Dua jam lagi: sudah boleh berangkat, belum boleh selesai.
    soon = datetime.now(TOMORROW.tzinfo) + timedelta(hours=2)
    order_id = book(client, customer, scheduled_at=soon.isoformat()).json()["id"]
    assert move(client, mitra, order_id, "diterima", "perjalanan").is_success
    assert move(client, mitra, order_id, "selesai").status_code == 409


def test_departs_for_the_earliest_order_first(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    def at(minutes: int) -> str:
        return (datetime.now(UTC) + timedelta(minutes=minutes)).isoformat()

    later = book(client, customer, scheduled_at=at(150)).json()["id"]
    sooner = book(client, customer, scheduled_at=at(30)).json()["id"]
    move(client, mitra, sooner, "diterima")
    # Salah ketuk: tidak boleh mengunci mitra dari pesanan yang lebih awal.
    wrong = move(client, mitra, later, "diterima", "perjalanan")
    assert wrong.status_code == 409
    assert "Datangi dulu pesanan Sultan" in wrong.json()["detail"]
    assert move(client, mitra, sooner, "perjalanan").is_success


def test_no_new_order_before_the_trip_in_progress_ends(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    def at(minutes: int) -> str:
        return (datetime.now(UTC) + timedelta(minutes=minutes)).isoformat()

    trip = book(client, customer, scheduled_at=at(170)).json()["id"]
    waiting = book(client, customer, scheduled_at=at(30)).json()["id"]
    move(client, mitra, trip, "diterima", "perjalanan")
    # Sudah menunggu sebelum mitra berangkat ke pesanan yang belakangan.
    assert move(client, mitra, waiting, "diterima").status_code == 409
    cancel(client, customer, waiting)
    assert book(client, customer, scheduled_at=at(40)).status_code == 409
    assert book(client, customer, scheduled_at=at(300)).status_code == 201


def test_cannot_accept_an_order_that_has_passed(
    client: TestClient, mitra: Headers, order: int, monkeypatch: pytest.MonkeyPatch
) -> None:
    class Later(datetime):
        @classmethod
        def now(cls, tz=None):
            return datetime.now(tz) + timedelta(minutes=61)

    monkeypatch.setattr(service, "datetime", Later)
    response = move(client, mitra, order, "diterima")
    assert response.status_code == 409
    assert response.json() == {"detail": "Jadwal pesanan ini sudah lewat."}
    assert move(client, mitra, order, "ditolak").is_success


def test_cannot_accept_overlapping_orders(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    # Mitra kedua menampung pesanan kedua, lalu dipindah ke mitra pertama supaya
    # keduanya menunggu di jam yang sama.
    account(client, "sari", "mitra", "wanita")
    other = account(client, "lain", "pelanggan")
    first = book(client, customer).json()["id"]
    second = book(client, other).json()["id"]
    _give_to_same_mitra(client, first, second)

    assert move(client, mitra, first, "diterima").is_success
    response = move(client, mitra, second, "diterima")
    assert response.status_code == 409
    assert response.json() == {"detail": "Anda sudah punya pesanan lain di jam itu."}
    # Yang bersebelahan tidak bentrok.
    after = (TOMORROW + timedelta(minutes=60)).isoformat()
    third = book(client, customer, scheduled_at=after, therapist_gender="pria")
    assert move(client, mitra, third.json()["id"], "diterima").is_success


def _give_to_same_mitra(client: TestClient, first: int, second: int) -> None:
    from app.core.database import get_db
    from app.pesanan.models import Order

    for db in client.app.dependency_overrides[get_db]():
        db.get(Order, second).mitra = db.get(Order, first).mitra
        db.commit()


def test_deleting_only_hides_the_order_from_the_mitra(
    client: TestClient, mitra: Headers, customer: Headers, order: int
) -> None:
    path = f"/pesanan/{order}"
    assert client.delete(path, headers=mitra).status_code == 409
    move(client, mitra, order, "ditolak")
    assert client.delete(path, headers=mitra).status_code == 204
    assert client.get(path, headers=mitra).status_code == 404
    assert client.delete(path, headers=mitra).status_code == 404
    assert client.get("/pesanan", headers=mitra).json() == []

    [mine] = client.get("/pelanggan/pesanan", headers=customer).json()
    assert (mine["id"], mine["status"]) == (order, "ditolak")


def test_cancelled_orders_stay_until_the_mitra_deletes_them(
    client: TestClient, mitra: Headers, customer: Headers, order: int
) -> None:
    move(client, mitra, order, "diterima")
    assert cancel(client, customer, order).is_success
    [seen] = client.get("/pesanan", headers=mitra).json()
    assert seen["status"] == "dibatalkan"
    assert client.delete(f"/pesanan/{order}", headers=mitra).status_code == 204


def test_other_accounts_cannot_touch_the_order(
    client: TestClient, order: int, customer: Headers
) -> None:
    path = f"/pesanan/{order}"
    other_mitra = account(client, "lain", "mitra", "pria")
    assert client.get("/pesanan", headers=other_mitra).json() == []
    for headers, expected in [(other_mitra, 404), (customer, 403), ({}, 401)]:
        change = {"status": "diterima"}
        assert client.get(path, headers=headers).status_code == expected
        assert client.patch(path, json=change, headers=headers).status_code == expected
        assert client.delete(path, headers=headers).status_code == expected
    assert client.get("/mitra/status", headers=customer).status_code == 403


def test_every_endpoint_is_documented(client: TestClient) -> None:
    paths = client.get("/openapi.json").json()["paths"]
    for path, operations in paths.items():
        for method, operation in operations.items():
            assert operation.get("description"), f"{method} {path}"
            assert operation["tags"], f"{method} {path}"
