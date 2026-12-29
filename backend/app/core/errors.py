"""Bentuk error yang tidak dibuat langsung oleh endpoint."""

import logging

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from sqlalchemy.exc import OperationalError

_log = logging.getLogger("uvicorn.error")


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
    app.add_exception_handler(RequestValidationError, _invalid_request)
    app.add_exception_handler(OperationalError, _database_down)
