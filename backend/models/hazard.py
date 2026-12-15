from datetime import datetime
from typing import Any

from pydantic import BaseModel, Field

ZONE_LABELS = {
    "KRB_I": "KRB I",
    "KRB_II": "KRB II",
    "KRB_III": "KRB III",
}

ZONE_ORDER = {"KRB_III": 3, "KRB_II": 2, "KRB_I": 1}


class KrbSource(BaseModel):
    name: str
    url: str
    official_map_url: str
    built_at: datetime
    note: str


class KrbPolygon(BaseModel):
    """Satu poligon KRB beserta deskripsi bahaya aslinya."""

    geometry: dict[str, Any]  # GeoJSON Polygon/MultiPolygon, SR 4326
    hazard: str
    year: int | None = None
    lcode: str | None = None


class KrbZone(BaseModel):
    zone: str
    level: int
    label: str
    year: int | None = None
    polygons: list[KrbPolygon] = Field(default_factory=list)


class KrbZoneResponse(BaseModel):
    volcano_id: str
    volcano_name: str | None = None
    available: bool
    source: KrbSource | None = None
    zones: list[KrbZone] = Field(default_factory=list)
    total_polygons: int = 0
    fetched_at: datetime
    is_stale: bool = False
    message: str | None = None
