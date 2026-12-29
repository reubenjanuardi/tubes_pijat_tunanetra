"""Aturan bisnis pesanan. Tidak tahu soal HTTP."""

from collections.abc import Sequence
from datetime import UTC, datetime, timedelta

from sqlalchemy import ColumnElement, and_, func, or_, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.auth.models import Gender, Role, User
from app.core.errors import NotAllowed, NotFound
from app.mitra.models import MitraStatus
from app.pesanan.models import Order, OrderStatus, Review, Service
from app.pesanan.schemas import OrderCreate

# Tarif per 60 menit dalam rupiah.
RATES = {
    Service.TRADISIONAL: 120_000,
    Service.REFLEKSI: 80_000,
    Service.RELAKSASI: 120_000,
    Service.OLAHRAGA: 150_000,
}
SERVICE_FEE = 10_000

# Paling awal mitra boleh menandai berangkat.
DEPARTURE_WINDOW = timedelta(hours=3)

_CONFIRMED = (OrderStatus.DITERIMA, OrderStatus.PERJALANAN)
_ACTIVE = (OrderStatus.MENUNGGU, *_CONFIRMED)

# Status baru, dan status sebelumnya yang diizinkan.
_ALLOWED_FROM = {
    OrderStatus.DITERIMA: (OrderStatus.MENUNGGU,),
    OrderStatus.DITOLAK: (OrderStatus.MENUNGGU,),
    OrderStatus.PERJALANAN: (OrderStatus.DITERIMA,),
    OrderStatus.SELESAI: (OrderStatus.PERJALANAN,),
    OrderStatus.DIBATALKAN: (OrderStatus.MENUNGGU, OrderStatus.DITERIMA),
}


def price_for(service: Service, minutes: int) -> int:
    return RATES[service] * minutes // 60


# Pelanggan


def create(db: Session, customer: User, data: OrderCreate) -> Order:
    start = data.scheduled_at or datetime.now(UTC).replace(microsecond=0)
    end = start + timedelta(minutes=data.duration_minutes)
    # Juga mencegah pesanan ganda saat aplikasi mengirim ulang karena timeout.
    duplicate = select(Order.id).where(
        Order.customer_id == customer.id,
        Order.status.in_(_ACTIVE),
        _overlaps(start, end),
    )
    if db.scalar(duplicate.limit(1)) is not None:
        raise NotAllowed("Anda sudah punya pesanan di jam itu. Cek tab Pesanan.")
    # shortcut: dua pelanggan yang memesan di detik yang sama bisa mendapat mitra
    # yang sama. Mitra hanya bisa menerima satu. Kunci barisnya bila sudah ramai.
    mitra = _pick_mitra(db, start, end, data.therapist_gender)
    if mitra is None:
        gender = data.therapist_gender
        raise NotAllowed(
            "Belum ada terapis yang tersedia di jam itu. Coba jam lain, atau coba "
            "lagi nanti."
            if gender is None
            else f"Belum ada terapis {gender.value} yang tersedia di jam itu. Coba "
            "jam lain, atau pilih terapis Bebas di Beranda."
        )
    order = Order(
        customer=customer,
        mitra=mitra,
        service=data.service,
        duration_minutes=data.duration_minutes,
        address=data.address,
        scheduled_at=start,
        ends_at=end,
        # Harga dihitung di sini, jangan pernah diterima dari aplikasi.
        price=price_for(data.service, data.duration_minutes),
        service_fee=SERVICE_FEE,
        payment_method=data.payment_method,
    )
    db.add(order)
    db.commit()
    return order


def _overlaps(start: datetime, end: datetime) -> ColumnElement[bool]:
    return and_(Order.scheduled_at < end, Order.ends_at > start)


def _still_travelling(start: datetime) -> ColumnElement[bool]:
    """Mitra yang sudah berangkat tidak kosong sampai sesinya habis.

    Bila sesinya molor, hanya pesanan untuk sekarang yang terhalang. Pesanan nanti
    tetap bisa masuk walaupun mitra lupa menandai selesai.
    """
    travelling = Order.status == OrderStatus.PERJALANAN
    if start <= datetime.now(UTC):
        return travelling
    return and_(travelling, Order.ends_at > start)


def _pick_mitra(
    db: Session, start: datetime, end: datetime, gender: Gender | None
) -> User | None:
    """Mitra online yang kosong di jam itu, yang pesanannya paling sedikit."""
    # Yang sudah menolak di jam itu dianggap tidak bisa, supaya pelanggan yang
    # memesan ulang tidak mendapat mitra yang sama.
    unavailable = select(Order.mitra_id).where(
        or_(
            and_(
                Order.status.in_((*_ACTIVE, OrderStatus.DITOLAK)),
                _overlaps(start, end),
            ),
            _still_travelling(start),
        )
    )
    order_count = (
        select(func.count()).where(Order.mitra_id == User.id).scalar_subquery()
    )
    query = (
        select(User)
        .outerjoin(MitraStatus, MitraStatus.user_id == User.id)
        .where(
            User.role == Role.MITRA,
            or_(MitraStatus.is_online.is_(None), MitraStatus.is_online),
            User.id.not_in(unavailable),
        )
        .order_by(order_count, User.id)
        .limit(1)
    )
    if gender is not None:
        query = query.where(User.gender == gender)
    return db.scalar(query)


# shortcut: semua pesanan dikirim sekaligus. Tambah halaman bila satu akun
# sudah punya ratusan pesanan.
def list_for_customer(db: Session, customer: User) -> Sequence[Order]:
    query = select(Order).where(Order.customer_id == customer.id)
    return db.scalars(query.order_by(Order.scheduled_at, Order.id)).all()


def get_for_customer(db: Session, customer: User, order_id: int) -> Order:
    order = db.get(Order, order_id)
    if order is None or order.customer_id != customer.id:
        raise NotFound("Pesanan tidak ditemukan.")
    return order


def cancel(db: Session, customer: User, order_id: int) -> Order:
    order = get_for_customer(db, customer, order_id)
    return _move(db, order, OrderStatus.DIBATALKAN)


def add_review(
    db: Session,
    customer: User,
    order_id: int,
    *,
    rating: int,
    tags: list[str],
    comment: str,
) -> Order:
    order = get_for_customer(db, customer, order_id)
    if order.status != OrderStatus.SELESAI:
        raise NotAllowed("Ulasan bisa dikirim setelah pesanan selesai.")
    already = NotAllowed("Pesanan ini sudah diulas.")
    if order.review is not None:
        raise already
    order.review = Review(rating=rating, tags=tags, comment=comment)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise already from None
    return order


def mitra_rating(db: Session, mitra_id: int) -> tuple[float | None, int]:
    """Rata-rata bintang dan jumlah ulasan."""
    query = (
        select(func.avg(Review.rating), func.count())
        .join(Order, Order.id == Review.order_id)
        .where(Order.mitra_id == mitra_id)
    )
    average, count = db.execute(query).one()
    return (None if average is None else round(float(average), 1)), count


# Mitra


def list_for_mitra(db: Session, mitra: User) -> Sequence[Order]:
    query = select(Order).where(
        Order.mitra_id == mitra.id, Order.hidden_by_mitra.is_(False)
    )
    return db.scalars(query.order_by(Order.scheduled_at, Order.id)).all()


def get_for_mitra(db: Session, mitra: User, order_id: int) -> Order:
    order = db.get(Order, order_id)
    if order is None or order.mitra_id != mitra.id or order.hidden_by_mitra:
        raise NotFound("Pesanan tidak ditemukan.")
    return order


def change_status(
    db: Session, mitra: User, order_id: int, status: OrderStatus
) -> Order:
    order = get_for_mitra(db, mitra, order_id)
    _check_transition(order, status)
    now = datetime.now(UTC)
    if status == OrderStatus.DITERIMA:
        _check_schedule(db, order, now)
    if status == OrderStatus.PERJALANAN:
        _check_departure(db, order, now)
    if status == OrderStatus.SELESAI and now < order.scheduled_at:
        raise NotAllowed("Pesanan belum bisa diselesaikan sebelum jadwalnya mulai.")
    completed_at = now if status == OrderStatus.SELESAI else None
    return _move(db, order, status, completed_at=completed_at)


def hide(db: Session, mitra: User, order_id: int) -> None:
    order = get_for_mitra(db, mitra, order_id)
    if order.status not in (OrderStatus.DITOLAK, OrderStatus.DIBATALKAN):
        raise NotAllowed("Hanya pesanan yang ditolak atau dibatalkan yang bisa dihapus.")
    order.hidden_by_mitra = True
    db.commit()


def _check_departure(db: Session, order: Order, now: datetime) -> None:
    if now < order.scheduled_at - DEPARTURE_WINDOW:
        raise NotAllowed("Anda bisa berangkat mulai 3 jam sebelum jadwal.")
    # Tanpa ini, salah ketuk berangkat ke pesanan yang belakangan mengunci mitra
    # dari pesanan yang lebih awal.
    earlier = and_(
        Order.status == OrderStatus.DITERIMA,
        Order.scheduled_at < order.scheduled_at,
        Order.ends_at > now,
    )
    first = db.scalar(
        select(Order)
        .where(
            Order.mitra_id == order.mitra_id,
            or_(Order.status == OrderStatus.PERJALANAN, earlier),
        )
        .limit(1)
    )
    if first is None:
        return
    if first.status == OrderStatus.PERJALANAN:
        raise NotAllowed("Selesaikan dulu pesanan yang sedang Anda datangi.")
    raise NotAllowed(
        f"Datangi dulu pesanan {first.customer_name}, jadwalnya lebih awal."
    )


def _check_schedule(db: Session, order: Order, now: datetime) -> None:
    if order.ends_at <= now:
        raise NotAllowed("Jadwal pesanan ini sudah lewat.")
    # Dua "terima" bersamaan dari satu mitra harus bergantian. FOR UPDATE di
    # query kedua membaca data terbaru, bukan data saat transaksi dimulai.
    db.execute(select(User.id).where(User.id == order.mitra_id).with_for_update())
    clash = select(Order.id).where(
        Order.mitra_id == order.mitra_id,
        or_(
            and_(
                Order.status.in_(_CONFIRMED),
                _overlaps(order.scheduled_at, order.ends_at),
            ),
            _still_travelling(order.scheduled_at),
        ),
    )
    if db.scalars(clash.with_for_update()).first() is not None:
        raise NotAllowed("Anda sudah punya pesanan lain di jam itu.")


# Dipakai keduanya


def _check_transition(order: Order, status: OrderStatus) -> None:
    current = order.status
    if current in _ALLOWED_FROM[status]:
        return
    if current == OrderStatus.MENUNGGU:
        raise NotAllowed("Terima pesanan ini dulu.")
    if current == OrderStatus.DITERIMA and status == OrderStatus.SELESAI:
        raise NotAllowed("Tandai berangkat dulu sebelum menyelesaikan pesanan.")
    if current == OrderStatus.PERJALANAN:
        raise NotAllowed("Terapis sudah dalam perjalanan.")
    raise NotAllowed(f"Pesanan ini sudah {current.value}.")


def _move(
    db: Session,
    order: Order,
    status: OrderStatus,
    completed_at: datetime | None = None,
) -> Order:
    # Status dicek lagi di dalam UPDATE: dua ketukan bersamaan, atau mitra dan
    # pelanggan yang menekan bersamaan, tidak bisa lolos dua-duanya.
    changed = db.execute(
        update(Order)
        .where(Order.id == order.id, Order.status.in_(_ALLOWED_FROM[status]))
        .values(status=status, completed_at=completed_at)
    )
    db.commit()
    db.refresh(order)
    if changed.rowcount == 0:
        _check_transition(order, status)
    return order
