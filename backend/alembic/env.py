from logging.config import fileConfig
from sqlalchemy import engine_from_config, pool
from alembic import context
import os, sys

sys.path.append(os.path.dirname(os.path.dirname(__file__)))

from app.core.database import Base
from app.core.config import settings
from app.models import *  # noqa: F401 — registers all models with metadata

config = context.config

# Prefer an explicit DATABASE_URL env var (Docker/CI); otherwise use the app
# settings, which load backend/.env, so migrations target the same database the
# application connects to.
raw_url = os.environ.get("DATABASE_URL") or settings.DATABASE_URL
# Alembic runs synchronously: use the psycopg2 driver and libpq's "sslmode"
# option rather than asyncpg's "+asyncpg" driver and "ssl" option.
db_url = raw_url.replace("+asyncpg", "+psycopg2")
if db_url.startswith("postgres://"):
    db_url = "postgresql+psycopg2://" + db_url[len("postgres://"):]
elif db_url.startswith("postgresql://"):
    db_url = "postgresql+psycopg2://" + db_url[len("postgresql://"):]
db_url = db_url.replace("?ssl=", "?sslmode=").replace("&ssl=", "&sslmode=")
config.set_main_option("sqlalchemy.url", db_url)

if config.config_file_name is not None:
    fileConfig(config.config_file_name)

target_metadata = Base.metadata


def run_migrations_offline() -> None:
    url = config.get_main_option("sqlalchemy.url")
    context.configure(url=url, target_metadata=target_metadata, literal_binds=True)
    with context.begin_transaction():
        context.run_migrations()


def run_migrations_online() -> None:
    connectable = engine_from_config(
        config.get_section(config.config_ini_section, {}),
        prefix="sqlalchemy.",
        poolclass=pool.NullPool,
    )
    with connectable.connect() as connection:
        context.configure(connection=connection, target_metadata=target_metadata)
        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
