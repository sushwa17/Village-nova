import time
from typing import Any, AsyncGenerator

from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine
from sqlalchemy.orm import declarative_base

from app.core.config import settings

# Base declarative class for SQLAlchemy models
Base = declarative_base()

_connect_args: dict[str, Any] = {}
_engine_kwargs: dict[str, Any] = {
    "echo": settings.DEBUG,
    "future": True,
    "pool_pre_ping": True,
}
if settings.DATABASE_URL.startswith("postgresql+asyncpg"):
    _connect_args["timeout"] = 1.0
    _engine_kwargs.update(
        {
            "pool_size": 25,
            "max_overflow": 50,
            "pool_timeout": 2.0,
            "connect_args": _connect_args,
        }
    )

# Async database engine (Week 23 load-tuned pool + fast connect timeout)
engine = create_async_engine(settings.DATABASE_URL, **_engine_kwargs)

# Async session factory
AsyncSessionLocal = async_sessionmaker(
    bind=engine,
    class_=AsyncSession,
    expire_on_commit=False,
    autocommit=False,
    autoflush=False,
)

# Lightweight resilient circuit breaker to prevent 30s pool-starvation storms
# when PostgreSQL is transiently unreachable during high-concurrency traffic bursts.
_DB_CIRCUIT_COOLDOWN_SEC = 30.0
_db_circuit_open_until: float = 0.0
_db_probe_in_flight: bool = False
_db_healthy: bool = False


class ResilientAsyncSessionProxy:
    """Transparent AsyncSession proxy with Half-Open single-flight circuit breaking."""

    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def execute(self, *args: Any, **kwargs: Any) -> Any:
        global _db_circuit_open_until, _db_probe_in_flight, _db_healthy
        now = time.monotonic()
        if now < _db_circuit_open_until:
            raise ConnectionError("Database circuit breaker open — fast resilient fallback")
        if not _db_healthy and _db_probe_in_flight:
            raise ConnectionError("Database circuit breaker probing — fast resilient fallback")

        is_probe = not _db_healthy
        if is_probe:
            _db_probe_in_flight = True
        try:
            res = await self._session.execute(*args, **kwargs)
            _db_healthy = True
            return res
        except Exception as exc:
            err_name = type(exc).__name__.lower()
            err_msg = str(exc).lower()
            if (
                isinstance(exc, (OSError, TimeoutError, ConnectionError))
                or "connect" in err_msg
                or "timeout" in err_msg
                or "refused" in err_msg
                or "operationalerror" in err_name
            ):
                _db_healthy = False
                _db_circuit_open_until = time.monotonic() + _DB_CIRCUIT_COOLDOWN_SEC
            raise
        finally:
            if is_probe:
                _db_probe_in_flight = False

    async def commit(self) -> None:
        if time.monotonic() < _db_circuit_open_until:
            raise ConnectionError("Database circuit breaker open — fast resilient fallback")
        await self._session.commit()

    async def flush(self, *args: Any, **kwargs: Any) -> None:
        if time.monotonic() < _db_circuit_open_until:
            raise ConnectionError("Database circuit breaker open — fast resilient fallback")
        await self._session.flush(*args, **kwargs)

    async def rollback(self) -> None:
        if time.monotonic() < _db_circuit_open_until:
            return
        await self._session.rollback()

    async def close(self) -> None:
        await self._session.close()

    def __getattr__(self, name: str) -> Any:
        return getattr(self._session, name)


async def get_db() -> AsyncGenerator[Any, None]:
    """
    Dependency generator for SQLAlchemy database sessions with circuit-breaker protection.
    """
    async with AsyncSessionLocal() as session:
        proxy = ResilientAsyncSessionProxy(session)
        try:
            yield proxy
        finally:
            await session.close()
