from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy.engine import URL


class Settings(BaseSettings):
    # DB_DRIVER = "sqlite" needs nothing else below; DB_DRIVER = "postgresql"
    # needs DB_USER/DB_PASSWORD/DB_HOST/DB_PORT/DB_NAME.
    DB_DRIVER: str = "sqlite"
    DB_USER: str = ""
    DB_PASSWORD: str = ""
    DB_HOST: str = ""
    DB_PORT: int = 5432
    DB_NAME: str = "cyberguard"

    SECRET_KEY: str
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    DEMO_MODE: bool = False

    model_config = SettingsConfigDict(
        env_file=".env",
        extra="ignore"
    )

    @property
    def DATABASE_URL(self):
        if self.DB_DRIVER == "sqlite":
            db_path = Path(__file__).resolve().parent.parent.parent / "data" / "cyberguard.db"
            db_path.parent.mkdir(parents=True, exist_ok=True)
            return URL.create(drivername="sqlite", database=str(db_path))
        return URL.create(
            drivername="postgresql+psycopg",
            username=self.DB_USER,
            password=self.DB_PASSWORD,
            host=self.DB_HOST,
            port=self.DB_PORT,
            database=self.DB_NAME,
        )


settings = Settings()