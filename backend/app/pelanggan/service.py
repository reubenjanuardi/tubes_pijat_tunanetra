"""Alamat tersimpan pelanggan. Aturan pesanan ada di `app/pesanan/service.py`."""

from sqlalchemy.orm import Session

from app.pelanggan.models import CustomerAddress


def get_address(db: Session, customer_id: int) -> str | None:
    saved = db.get(CustomerAddress, customer_id)
    return saved and saved.address


def save_address(db: Session, customer_id: int, address: str) -> None:
    db.merge(CustomerAddress(user_id=customer_id, address=address))
    db.commit()
