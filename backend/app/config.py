from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = "sqlite:///./nutriscan.db"
    jwt_secret: str = "dev-secret-change-me"
    access_ttl_minutes: int = 30
    refresh_ttl_days: int = 30
    anthropic_api_key: str = ""
    vision_model: str = "claude-sonnet-4-6"
    upload_dir: str = "./uploads"
    max_upload_mb: int = 8
    low_confidence_threshold: float = 0.6


settings = Settings()
