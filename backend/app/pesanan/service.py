"""Aturan bisnis pesanan. Tidak tahu soal HTTP."""

from collections.abc import Sequence
from datetime import UTC, datetime

from sqlalchemy import delete, select, update
from sqlalchemy.orm import Session

from app.auth.models import Role, User
from app.mitra.service import is_online
from app.pesanan.models import Order, OrderStatus, Service
from app.pesanan.schemas import OrderCreate

# Tarif per 60 menit dalam rupiah.
RATES = {Service.REFLEKSI: 80_000, Service.TRADISIONAL: 120_000}

# Status baru, dan status sebelumnya yang wajib.
_REQUIRED_STATUS = {
    OrderStatus.DITERIMA: OrderStatus.MENUNGGU,
    OrderStatus.DITOLAK: OrderStatus.MENUNGGU,
    OrderStatus.SELESAI: OrderStatus.DITERIMA,
}


class MitraNotFound(Exception):
    """Tidak ada akun mitra dengan id itu."""


class MitraOffline(Exception):
    """Mitra sedang tidak menerima pesanan."""


class OrderNotFound(Exception):
    """Pesanan tidak ada, atau milik mitra lain."""


class InvalidStatus(Exception):
    """Status pesanan sekarang tidak mengizinkan aksi ini."""

    def __init__(self, current: OrderStatus) -> None:
        self.current = current


def create(db: Session, customer: User, data: OrderCreate) -> Order:
    mitra = db.get(User, data.mitra_id)
    if mitra is None or mitra.role != Role.MITRA:
        raise MitraNotFound
    if not is_online(db, mitra.id):
        raise MitraOffline
    # Harga dihitung di sini, jangan pernah diterima dari aplikasi.
    price = RATES[data.service] * data.duration_minutes // 60
    order = Order(**data.model_dump(), customer=customer, price=price)
    db.add(order)
    db.commit()
    return order


# shortcut: semua pesanan dikirim sekaligus. Tambah halaman bila satu mitra
# sudah punya ratusan pesanan.
def list_for_mitra(db: Session, mitra: User) -> Sequence[Order]:
    query = select(Order).where(Order.mitra_id == mitra.id)
    return db.scalars(query.order_by(Order.scheduled_at, Order.id)).all()


def get_for_mitra(db: Session, mitra: User, order_id: int) -> Order:
    order = db.get(Order, order_id)
    if order is None or order.mitra_id != mitra.id:
        raise OrderNotFound
    return order


def change_status(
    db: Session, mitra: User, order_id: int, status: OrderStatus
) -> Order:
    order = get_for_mitra(db, mitra, order_id)
    completed_at = datetime.now(UTC) if status == OrderStatus.SELESAI else None
    # Status dicek di dalam UPDATE: dua ketukan bersamaan tidak bisa lolos
    # dua-duanya.
    changed = db.execute(
        update(Order)
        .where(Order.id == order.id, Order.status == _REQUIRED_STATUS[status])
        .values(status=status, completed_at=completed_at)
    )
    db.commit()
    db.refresh(order)
    if changed.rowcount == 0:
        raise InvalidStatus(order.status)
    return order


def remove(db: Session, mitra: User, order_id: int) -> None:
    order = get_for_mitra(db, mitra, order_id)
    current = order.status
    removed = db.execute(
        delete(Order).where(Order.id == order.id, Order.status == OrderStatus.DITOLAK)
    )
    db.commit()
    if removed.rowcount == 0:
        raise InvalidStatus(current)
