from datetime import UTC, datetime, timedelta

import jwt
import pytest
from fastapi import HTTPException
from fastapi.testclient import TestClient
from httpx import Response
from sqlalchemy.exc import OperationalError

from app.auth.dependencies import require_role
from app.auth.models import Role, User
from app.core.config import get_settings
from app.core.database import get_db
from app.main import app

BUDI = {
    "email": "budi@example.com",
    "full_name": "Budi Santoso",
    "password": "rahasia123",
    "role": "mitra",
    "gender": "pria",
}


def register(client: TestClient, **changes: object) -> Response:
    return client.post("/auth/register", json=BUDI | changes)


def login(client: TestClient, **changes: object) -> Response:
    body = {"email": BUDI["email"], "password": BUDI["password"]} | changes
    return client.post("/auth/login", json=body)


def me(client: TestClient, token: str) -> Response:
    return client.get("/auth/me", headers={"Authorization": f"Bearer {token}"})


@pytest.mark.parametrize("role", ["pelanggan", "mitra"])
def test_register_login_me(client: TestClient, role: str) -> None:
    created = register(client, role=role)
    assert created.status_code == 201
    user = created.json()
    assert user == {
        "id": user["id"],
        "email": "budi@example.com",
        "full_name": "Budi Santoso",
        "role": role,
    }

    session = login(client)
    assert session.status_code == 200
    assert session.json()["user"] == user
    assert me(client, session.json()["access_token"]).json() == user


def test_email_is_case_insensitive(client: TestClient) -> None:
    register(client, email="Budi@Example.com")
    assert register(client).status_code == 409
    assert login(client, email="BUDI@example.com").status_code == 200


def test_duplicate_email(client: TestClient) -> None:
    register(client)
    response = register(client, role="pelanggan")
    assert response.status_code == 409
    assert response.json() == {"detail": "Email sudah terdaftar. Silakan masuk."}


@pytest.mark.parametrize(
    "changes",
    [
        {"email": "bukan-email"},
        {"full_name": "   "},
        {"password": "12345"},
        {"password": "x" * 129},
        {"role": "admin"},
        {"gender": None},
        {"gender": "lain"},
    ],
)
def test_register_rejects_invalid_data(
    client: TestClient, changes: dict[str, object]
) -> None:
    assert register(client, **changes).status_code == 422


def test_login_failure_does_not_reveal_which_part_is_wrong(client: TestClient) -> None:
    register(client)
    wrong_password = login(client, password="salah123")
    unknown_email = login(client, email="lain@example.com")
    assert wrong_password.status_code == unknown_email.status_code == 401
    assert wrong_password.json() == unknown_email.json()


def _token(**claims: object) -> str:
    payload = {"sub": "1", "exp": datetime.now(UTC) + timedelta(hours=1)} | claims
    return jwt.encode(payload, get_settings().jwt_secret, algorithm="HS256")


def test_me_rejects_bad_tokens(client: TestClient) -> None:
    register(client)
    assert me(client, _token()).status_code == 200  # pembanding: token ini sah

    expired = _token(exp=datetime.now(UTC) - timedelta(seconds=1))
    forged = jwt.encode(
        {"sub": "1", "exp": datetime.now(UTC) + timedelta(hours=1)},
        "kunci-orang-lain-yang-panjangnya-cukup",
        algorithm="HS256",
    )
    for token in [expired, forged, _token(sub="999"), _token(sub="abc"), "acak"]:
        assert me(client, token).status_code == 401
    assert client.get("/auth/me").status_code == 401


def test_password_never_leaves_the_server(client: TestClient) -> None:
    for response in [register(client), login(client)]:
        assert "password" not in response.text
        assert "argon2" not in response.text


def test_require_role() -> None:
    check = require_role(Role.MITRA)
    mitra = User(role=Role.MITRA)
    assert check(mitra) is mitra
    with pytest.raises(HTTPException) as error:
        check(User(role=Role.PELANGGAN))
    assert error.value.status_code == 403


def test_browser_origin(client: TestClient) -> None:
    def allowed(origin: str) -> bool:
        response = client.get("/openapi.json", headers={"Origin": origin})
        return response.headers.get("access-control-allow-origin") == origin

    assert allowed("http://localhost:53211")
    assert not allowed("http://localhost.jahat.com")
    assert not allowed("https://contoh.com")


def test_validation_errors_never_echo_the_input(client: TestClient) -> None:
    missing_role = {key: value for key, value in BUDI.items() if key != "role"}
    response = client.post("/auth/register", json=missing_role)
    assert response.status_code == 422
    assert response.json()["detail"][0]["loc"] == ["body", "role"]
    assert BUDI["password"] not in response.text

    # Separuh emoji: dulu membuat server gagal menyusun jawaban 422.
    broken = client.post(
        "/auth/login",
        content=b'{"email": "budi@example.com", "password": "abc\\ud83d"}',
        headers={"Content-Type": "application/json"},
    )
    assert broken.status_code == 422


def test_database_down_is_readable_from_the_browser(client: TestClient) -> None:
    def broken_db() -> None:
        raise OperationalError("SELECT 1", {}, Exception("koneksi ditolak"))

    app.dependency_overrides[get_db] = broken_db
    origin = "http://localhost:53211"
    response = client.post("/auth/login", json=BUDI, headers={"Origin": origin})
    assert response.status_code == 503
    assert response.json() == {"detail": "Server sedang bermasalah. Coba lagi nanti."}
    assert response.headers["access-control-allow-origin"] == origin
