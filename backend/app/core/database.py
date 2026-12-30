from collections.abc import Generator

from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker

from app.core.config import settings


class Base(DeclarativeBase):
    pass


def _is_pooled_url(url: str) -> bool:
    return "-pooler" in url


# Moteur applicatif (compatible PgBouncer / Neon Pooler avec prepare_threshold=None)
_app_connect_args = {"prepare_threshold": None} if _is_pooled_url(settings.sqlalchemy_database_url) else {}

engine = create_engine(
    settings.sqlalchemy_database_url,
    pool_pre_ping=True,
    pool_recycle=280,
    pool_size=5,
    max_overflow=5,
    connect_args=_app_connect_args,
    future=True,
)


def create_schema_engine():
    """Retourne un moteur direct (non-pooled) pour les operations DDL de schema."""
    direct_url = settings.sqlalchemy_direct_url
    connect_args = {"prepare_threshold": None} if _is_pooled_url(direct_url) else {}
    return create_engine(
        direct_url,
        pool_pre_ping=True,
        connect_args=connect_args,
        future=True,
    )


SessionLocal = sessionmaker(
    bind=engine,
    autocommit=False,
    autoflush=False,
    expire_on_commit=False,
)


def get_db() -> Generator[Session, None, None]:
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
