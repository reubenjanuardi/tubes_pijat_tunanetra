"""Aturan bisnis status mitra. Tidak tahu soal HTTP."""

from sqlalchemy.orm import Session

from app.mitra.models import MitraStatus


def is_online(db: Session, mitra_id: int) -> bool:
    status = db.get(MitraStatus, mitra_id)
    return status is None or status.is_online


def set_online(db: Session, mitra_id: int, value: bool) -> None:
    db.merge(MitraStatus(user_id=mitra_id, is_online=value))
    db.commit()
