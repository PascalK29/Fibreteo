from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

BACKEND_DIR = Path(__file__).resolve().parents[2]
REPO_ROOT = BACKEND_DIR.parent


def _normalize_pg_url(raw_url: str) -> str:
    url = raw_url.strip()
    if url.startswith("postgres://"):
        return "postgresql+psycopg://" + url[len("postgres://") :]
    if url.startswith("postgresql://"):
        return "postgresql+psycopg://" + url[len("postgresql://") :]
    return url


class Settings(BaseSettings):
    app_name: str = "Moov Fibreteo"
    app_env: str = "production"
    api_v1_prefix: str = "/api/v1"
    database_url: str = "postgresql+psycopg://fibreteo:fibreteo@localhost:5432/fibreteo"
    database_url_unpooled: str | None = None
    simulation_seed_days: int = 7
    simulation_tick_seconds: int = 30
    cors_origins: str = "*"

    model_config = SettingsConfigDict(
        env_file=(
            str(REPO_ROOT / ".env"),
            str(REPO_ROOT / ".env.local"),
            str(BACKEND_DIR / ".env"),
            str(BACKEND_DIR / ".env.local"),
        ),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    @property
    def sqlalchemy_database_url(self) -> str:
        """URL pooler Neon pour les requetes applicatives FastAPI."""
        return _normalize_pg_url(self.database_url)

    @property
    def sqlalchemy_direct_url(self) -> str:
        """URL directe Neon pour DDL / creation de schema (fallback sur DATABASE_URL)."""
        source = self.database_url_unpooled or self.database_url
        return _normalize_pg_url(source)


settings = Settings()
