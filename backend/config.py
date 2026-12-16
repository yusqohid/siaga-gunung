from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    app_name: str = "SiagaGunung API"
    app_version: str = "1.0.0"
    debug: bool = False

    # Source settings
    magma_base_url: str = "https://magma.esdm.go.id"
    source_timeout_seconds: int = 10
    max_retries: int = 2
    retry_backoff_seconds: float = 2.0

    # Cache & refresh settings (PRD Section 9.5 & 14.18)
    list_refresh_interval_minutes: int = 30
    detail_cache_ttl_minutes: int = 60
    stale_threshold_minutes: int = 120  # > 2 jam = stale

    # Anomaly protection (PRD Section 9.2 & 14.19)
    count_drop_threshold_pct: float = 0.20  # > 20% penurunan = tahan cache lama

    # CORS settings
    allowed_origins: list[str] = ["*"]

    # Zona KRB (snapshot lokal dari BIG Satu Peta)
    krb_snapshot_dir: str = "data/krb"
    krb_cache_ttl_hours: int = 720  # snapshot statis; dibangun manual

    # Proxy tile DEM (Terraform/Terrarium AWS) untuk peta 3D
    terrain_tile_url_template: str = (
        "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"
    )
    terrain_cache_dir: str = "data/cache/terrain"
    terrain_cache_max_mb: int = 256
    terrain_min_zoom: int = 8
    terrain_max_zoom: int = 14
    terrain_max_tile_bytes: int = 200_000
    terrain_timeout_seconds: float = 10.0
    terrain_max_retries: int = 2
    terrain_retry_backoff_seconds: float = 1.0

    @property
    def terrain_cache_path(self) -> "Path":
        return Path(self.terrain_cache_dir)

    @property
    def terrain_cache_max_bytes(self) -> int:
        return self.terrain_cache_max_mb * 1024 * 1024



settings = Settings()
