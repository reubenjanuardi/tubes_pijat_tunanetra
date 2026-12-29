"""Pemesanan dari sisi pelanggan."""

from datetime import UTC, datetime, timedelta

import pytest
from fastapi.testclient import TestClient
from helpers import TOMORROW, Headers, account, book, cancel, move


def test_catalog_matches_what_is_charged(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    catalog = client.get("/pelanggan/layanan", headers=customer).json()
    starts = {s["service"]: s["prices"][0]["price"] for s in catalog["services"]}
    assert starts == {
        "tradisional": 120000,
        "refleksi": 80000,
        "relaksasi": 120000,
        "olahraga": 150000,
    }
    for item in catalog["services"]:
        for price in item["prices"]:
            minutes = price["duration_minutes"]
            order = book(
                client, customer, service=item["service"], duration_minutes=minutes
            ).json()
            assert order["price"] == price["price"]
            assert order["total"] == price["price"] + catalog["service_fee"]
            cancel(client, customer, order["id"])


def test_price_cannot_be_sent_by_the_app(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    order = book(client, customer, price=1, service_fee=0, total=1).json()
    assert (order["price"], order["service_fee"], order["total"]) == (
        80000,
        10000,
        90000,
    )


def test_saved_address(client: TestClient, customer: Headers) -> None:
    path = "/pelanggan/alamat"
    assert client.get(path, headers=customer).json() == {"address": None}
    for address in ["Jl. Lama 1", "  Jl. Baru 2  "]:
        saved = client.put(path, json={"address": address}, headers=customer)
        assert saved.json() == {"address": address.strip()}
    assert client.get(path, headers=customer).json() == {"address": "Jl. Baru 2"}
    assert (
        client.put(path, json={"address": "  "}, headers=customer).status_code == 422
    )


def test_book_then_read(client: TestClient, mitra: Headers, customer: Headers) -> None:
    created = book(client, customer, scheduled_at="2020-01-01T00:00:00Z")
    assert created.status_code == 422
    created = book(client, customer, payment_method="ewallet")
    assert created.status_code == 201
    order = created.json()
    assert order == {
        "id": order["id"],
        "mitra_name": "Helmi",
        "service": "refleksi",
        "duration_minutes": 60,
        "scheduled_at": TOMORROW.isoformat().replace("+00:00", "Z"),
        "address": "Jl. Sukapura No. 10",
        "price": 80000,
        "service_fee": 10000,
        "total": 90000,
        "payment_method": "ewallet",
        "status": "menunggu",
        "rating": None,
    }
    assert client.get("/pelanggan/pesanan", headers=customer).json() == [order]
    detail = client.get(f"/pelanggan/pesanan/{order['id']}", headers=customer).json()
    assert detail == order | {"mitra_rating": None, "mitra_review_count": 0}


def test_list_is_sorted_and_time_zone_is_kept(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    day = (TOMORROW + timedelta(days=1)).date()
    for time in [f"{day}T10:00:00+07:00", f"{day}T02:00:00Z"]:
        assert book(client, customer, scheduled_at=time).is_success
    orders = client.get("/pelanggan/pesanan", headers=customer).json()
    assert [o["scheduled_at"] for o in orders] == [
        f"{day}T02:00:00Z",
        f"{day}T03:00:00Z",
    ]


@pytest.mark.parametrize(
    "changes",
    [
        {"service": "lain"},
        {"duration_minutes": 45},
        {"address": "   "},
        {"payment_method": "utang"},
        {"therapist_gender": "lain"},
        {"scheduled_at": TOMORROW.replace(tzinfo=None).isoformat()},
        {"scheduled_at": (TOMORROW + timedelta(days=7)).isoformat()},
        {"scheduled_at": "9999-12-31T23:59:59-07:00"},
    ],
)
def test_book_rejects_invalid_data(
    client: TestClient, mitra: Headers, customer: Headers, changes: dict[str, object]
) -> None:
    assert book(client, customer, **changes).status_code == 422


def test_mitra_is_picked_by_gender_status_and_schedule(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    sari = account(client, "sari", "mitra", "wanita")
    other = account(client, "lain", "pelanggan")
    chosen = book(client, customer, therapist_gender="wanita").json()
    assert chosen["mitra_name"] == "Sari"
    # Sari sudah dipesan di jam itu, jadi yang bebas mendapat Helmi.
    busy = book(client, other, therapist_gender="wanita")
    assert busy.status_code == 409
    assert "terapis wanita" in busy.json()["detail"]
    assert "pilih terapis Bebas" in busy.json()["detail"]
    assert book(client, other).json()["mitra_name"] == "Helmi"

    client.put("/mitra/status", json={"is_online": False}, headers=sari)
    later = (TOMORROW + timedelta(hours=3)).isoformat()
    offline = book(client, customer, scheduled_at=later, therapist_gender="wanita")
    assert offline.status_code == 409


def test_work_is_spread_and_a_refusal_is_not_repeated(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    sari = account(client, "sari", "mitra", "wanita")
    first = book(client, customer).json()
    assert first["mitra_name"] == "Helmi"
    move(client, mitra, first["id"], "ditolak")
    client.delete(f"/pesanan/{first['id']}", headers=mitra)
    second = book(client, customer).json()
    assert second["mitra_name"] == "Sari"
    move(client, sari, second["id"], "ditolak")
    assert book(client, customer).status_code == 409


def test_a_travelling_mitra_does_not_get_orders_for_now(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    sari = account(client, "sari", "mitra", "wanita")
    others = [account(client, name, "pelanggan") for name in ("lain", "dewi")]
    # Sari punya lebih banyak pesanan, jadi biasanya Helmi yang didahulukan.
    for day in (2, 3):
        time = (TOMORROW + timedelta(days=day)).isoformat()
        order = book(client, customer, scheduled_at=time, therapist_gender="wanita")
        assert order.json()["mitra_name"] == "Sari"
    soon = (datetime.now(UTC) + timedelta(hours=2)).isoformat()
    trip = book(client, customer, scheduled_at=soon).json()
    assert trip["mitra_name"] == "Helmi"
    move(client, mitra, trip["id"], "diterima", "perjalanan")

    now = book(client, others[0], scheduled_at=None).json()
    assert now["mitra_name"] == "Sari"
    assert book(client, others[1]).json()["mitra_name"] == "Helmi"

    # Satu perjalanan dalam satu waktu.
    client.put("/mitra/status", json={"is_online": False}, headers=mitra)
    near = (datetime.now(UTC) + timedelta(minutes=90)).isoformat()
    second = book(client, others[1], scheduled_at=near).json()
    assert second["mitra_name"] == "Sari"
    move(client, sari, now["id"], "diterima", "perjalanan")
    refused = move(client, sari, second["id"], "diterima", "perjalanan")
    assert refused.status_code == 409
    assert "Selesaikan dulu" in refused.json()["detail"]


def test_no_double_booking_by_the_same_customer(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    account(client, "sari", "mitra", "wanita")
    order = book(client, customer).json()
    again = book(client, customer)
    assert again.status_code == 409
    assert "sudah punya pesanan" in again.json()["detail"]
    cancel(client, customer, order["id"])
    assert book(client, customer).status_code == 201


def test_cancel_until_the_mitra_leaves(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    order_id = book(client, customer).json()["id"]
    move(client, mitra, order_id, "diterima")
    assert cancel(client, customer, order_id).json()["status"] == "dibatalkan"
    assert cancel(client, customer, order_id).status_code == 409

    order_id = book(client, customer, scheduled_at=None).json()["id"]
    move(client, mitra, order_id, "diterima", "perjalanan")
    late = cancel(client, customer, order_id)
    assert late.status_code == 409
    assert late.json() == {"detail": "Terapis sudah dalam perjalanan."}
    wrong = client.patch(
        f"/pelanggan/pesanan/{order_id}", json={"status": "selesai"}, headers=customer
    )
    assert wrong.status_code == 422


def test_review(client: TestClient, mitra: Headers, customer: Headers) -> None:
    def finish(stars: int) -> dict[str, object]:
        order_id = book(client, customer, scheduled_at=None).json()["id"]
        path = f"/pelanggan/pesanan/{order_id}"
        review = {"rating": stars, "tags": ["ramah", "nyaman"], "comment": "Pas."}
        early = client.post(f"{path}/ulasan", json=review, headers=customer)
        assert early.status_code == 409
        assert move(
            client, mitra, order_id, "diterima", "perjalanan", "selesai"
        ).is_success
        sent = client.post(f"{path}/ulasan", json=review, headers=customer)
        assert sent.status_code == 201
        # Nilai mitra langsung ikut, supaya layar tidak menampilkan data lama.
        assert sent.json() == client.get(path, headers=customer).json()
        assert sent.json()["rating"] == stars
        again = client.post(f"{path}/ulasan", json=review, headers=customer)
        assert again.json() == {"detail": "Pesanan ini sudah diulas."}
        return sent.json()

    finish(5)
    detail = finish(4)
    assert (detail["mitra_rating"], detail["mitra_review_count"]) == (4.5, 2)
    order_id = book(client, customer).json()["id"]
    assert cancel(client, customer, order_id).json()["mitra_rating"] == 4.5

    path = f"/pelanggan/pesanan/{detail['id']}/ulasan"
    for bad in [{}, {"rating": 0}, {"rating": 6}, {"rating": 5, "tags": ["lain"]}]:
        assert client.post(path, json=bad, headers=customer).status_code == 422


def test_other_accounts_cannot_touch_the_order(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    path = f"/pelanggan/pesanan/{book(client, customer).json()['id']}"
    other = account(client, "lain", "pelanggan")
    assert client.get("/pelanggan/pesanan", headers=other).json() == []
    for headers, expected in [(other, 404), (mitra, 403), ({}, 401)]:
        change = {"status": "dibatalkan"}
        review = {"rating": 1}
        assert client.get(path, headers=headers).status_code == expected
        assert client.patch(path, json=change, headers=headers).status_code == expected
        sent = client.post(f"{path}/ulasan", json=review, headers=headers)
        assert sent.status_code == expected
    assert book(client, mitra).status_code == 403
    assert client.get("/pelanggan/alamat", headers=mitra).status_code == 403
