"""Kontak pendamping mitra."""

import pytest
from fastapi.testclient import TestClient
from helpers import Headers, account
from httpx import Response

URL = "/mitra/pendamping"
RINA = {
    "name": "Rina",
    "relation": "Kakak",
    "phone": "081234567890",
}


def add(client: TestClient, mitra: Headers, **changes: object) -> Response:
    return client.post(URL, json=RINA | changes, headers=mitra)


def test_crud(client: TestClient, mitra: Headers) -> None:
    created = add(client, mitra)
    assert created.status_code == 201
    companion = created.json()
    assert companion == RINA | {"id": companion["id"]}
    url = f"{URL}/{companion['id']}"
    assert client.get(URL, headers=mitra).json() == [companion]
    assert client.get(url, headers=mitra).json() == companion

    changed = RINA | {"name": "Bu Rina", "phone": "+62 812-0000-1111"}
    expected = companion | {"name": "Bu Rina", "phone": "+6281200001111"}
    assert client.put(url, json=changed, headers=mitra).json() == expected
    assert client.get(url, headers=mitra).json() == expected

    assert client.delete(url, headers=mitra).status_code == 204
    assert client.get(url, headers=mitra).status_code == 404
    assert client.get(URL, headers=mitra).json() == []


def test_at_most_five(client: TestClient, mitra: Headers) -> None:
    for _ in range(5):
        assert add(client, mitra).status_code == 201
    response = add(client, mitra)
    assert response.status_code == 409
    assert response.json() == {
        "detail": "Pendamping paling banyak 5. Hapus salah satu dulu."
    }
    companions = client.get(URL, headers=mitra).json()
    assert len(companions) == 5
    # Setelah satu dihapus, bisa menambah lagi.
    client.delete(f"{URL}/{companions[0]['id']}", headers=mitra)
    assert add(client, mitra).status_code == 201


@pytest.mark.parametrize(
    "changes",
    [
        {"name": "  "},
        {"name": "a" * 101},
        {"relation": ""},
        {"relation": "a" * 51},
        {"phone": "0812"},
        {"phone": "0" * 16},
        {"phone": "0812abc4567"},
        {"phone": None},
    ],
)
def test_invalid(client: TestClient, mitra: Headers, changes: dict) -> None:
    assert add(client, mitra, **changes).status_code == 422


def test_only_the_owner(
    client: TestClient, mitra: Headers, customer: Headers
) -> None:
    url = f"{URL}/{add(client, mitra).json()['id']}"
    other = account(client, "sari", "mitra", "wanita")
    assert client.get(URL, headers=other).json() == []
    for headers, expected in [(other, 404), (customer, 403), ({}, 401)]:
        assert client.get(url, headers=headers).status_code == expected
        assert client.put(url, json=RINA, headers=headers).status_code == expected
        assert client.delete(url, headers=headers).status_code == expected
    assert client.get(url, headers=mitra).json()["name"] == "Rina"
