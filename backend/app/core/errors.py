"""Error yang dilempar service, dan error yang tidak dibuat langsung oleh endpoint.

Service melempar `NotFound` atau `NotAllowed` berisi pesan yang siap ditampilkan.
Handler di sini yang mengubahnya menjadi response, jadi router tidak perlu
menangkapnya satu per satu.
"""

import logging

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from sqlalchemy.exc import OperationalError

_log = logging.getLogger("uvicorn.error")


class NotFound(Exception):
    """Data tidak ada, atau bukan milik akun ini."""


class NotAllowed(Exception):
    """Aturan bisnis menolak aksi ini."""


def _not_found(_: Request, error: NotFound) -> JSONResponse:
    return JSONResponse({"detail": str(error)}, 404)


def _not_allowed(_: Request, error: NotAllowed) -> JSONResponse:
    return JSONResponse({"detail": str(error)}, 409)


def _invalid_request(_: Request, error: RequestValidationError) -> JSONResponse:
    # Bawaan FastAPI ikut mengirim balik `input`, termasuk password.
    detail = [
        {key: item[key] for key in ("type", "loc", "msg")} for item in error.errors()
    ]
    return JSONResponse({"detail": detail}, 422)


def _database_down(_: Request, error: OperationalError) -> JSONResponse:
    _log.error("Database tidak bisa dihubungi: %s", error.orig)
    # Tanpa handler ini jawabannya 500 tanpa header CORS, dan browser
    # menyembunyikannya dari aplikasi.
    return JSONResponse({"detail": "Server sedang bermasalah. Coba lagi nanti."}, 503)


def add_error_handlers(app: FastAPI) -> None:
    app.add_exception_handler(NotFound, _not_found)
    app.add_exception_handler(NotAllowed, _not_allowed)
    app.add_exception_handler(RequestValidationError, _invalid_request)
    app.add_exception_handler(OperationalError, _database_down)
