from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "Moov Fibreteo"
    app_env: str = "production"
    api_v1_prefix: str = "/api/v1"
    database_url: str = "postgresql+psycopg://fibreteo:fibreteo@localhost:5432/fibreteo"
    simulation_seed_days: int = 7
    simulation_tick_seconds: int = 30
    cors_origins: str = "*"

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    @property
    def sqlalchemy_database_url(self) -> str:
        """Convertit les URLs Neon / Render (postgres:// ou postgresql://) pour psycopg v3."""
        url = self.database_url.strip()
        if url.startswith("postgres://"):
            return "postgresql+psycopg://" + url[len("postgres://") :]
        if url.startswith("postgresql://"):
            return "postgresql+psycopg://" + url[len("postgresql://") :]
        return url


settings = Settings()
