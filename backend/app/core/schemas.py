"""Skema yang dipakai lintas fitur."""

from pydantic import BaseModel


class ErrorResponse(BaseModel):
    """Error dari endpoint, selain 422. `detail` siap ditampilkan ke pengguna."""

    detail: str
