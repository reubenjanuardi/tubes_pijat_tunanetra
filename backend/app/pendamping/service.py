"""Aturan bisnis pendamping. Tidak tahu soal HTTP."""

from collections.abc import Sequence

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.auth.models import User
from app.core.errors import NotAllowed, NotFound
from app.pendamping.models import Companion
from app.pendamping.schemas import CompanionInput

# Daftarnya harus tetap pendek saat dibacakan pembaca layar.
MAX_COMPANIONS = 5


def list_companions(db: Session, mitra_id: int) -> Sequence[Companion]:
    query = select(Companion).where(Companion.mitra_id == mitra_id)
    return db.scalars(query.order_by(Companion.id)).all()


def get_companion(db: Session, mitra_id: int, companion_id: int) -> Companion:
    companion = db.get(Companion, companion_id)
    if companion is None or companion.mitra_id != mitra_id:
        raise NotFound("Pendamping tidak ditemukan.")
    return companion


def create_companion(db: Session, mitra_id: int, data: CompanionInput) -> Companion:
    # Dua tambahan bersamaan dari satu mitra harus bergantian, supaya tidak
    # melewati batasnya. FOR UPDATE di query kedua membaca data terbaru.
    db.execute(select(User.id).where(User.id == mitra_id).with_for_update())
    saved = select(Companion.id).where(Companion.mitra_id == mitra_id)
    if len(db.scalars(saved.with_for_update()).all()) >= MAX_COMPANIONS:
        raise NotAllowed(
            f"Pendamping paling banyak {MAX_COMPANIONS}. Hapus salah satu dulu."
        )
    companion = Companion(mitra_id=mitra_id, **data.model_dump())
    db.add(companion)
    db.commit()
    return companion


def update_companion(
    db: Session, mitra_id: int, companion_id: int, data: CompanionInput
) -> Companion:
    companion = get_companion(db, mitra_id, companion_id)
    companion.name = data.name
    companion.relation = data.relation
    companion.phone = data.phone
    db.commit()
    return companion


def delete_companion(db: Session, mitra_id: int, companion_id: int) -> None:
    db.delete(get_companion(db, mitra_id, companion_id))
    db.commit()
