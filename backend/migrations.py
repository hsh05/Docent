"""Apply Alembic migrations at startup, so deploys need no extra command."""
from pathlib import Path

from alembic import command
from alembic.config import Config
from sqlalchemy import text

from database import engine

BACKEND_DIR = Path(__file__).resolve().parent

# Arbitrary constant: serializes migrations when several workers start at once.
_PG_LOCK_ID = 724519


def run_migrations() -> None:
    cfg = Config(str(BACKEND_DIR / "alembic.ini"))
    cfg.set_main_option("script_location", str(BACKEND_DIR / "alembic"))
    with engine.begin() as connection:
        if connection.dialect.name == "postgresql":
            connection.execute(text("SELECT pg_advisory_xact_lock(:id)"), {"id": _PG_LOCK_ID})
        cfg.attributes["connection"] = connection
        command.upgrade(cfg, "head")
