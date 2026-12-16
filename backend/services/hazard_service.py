"""Layanan Zona KRB dari snapshot lokal (backend/data/krb).

Snapshot dibangun manual oleh scripts/build_krb_snapshot.py dari layanan resmi
BIG Satu Peta. Runtime tidak pernah memanggil jaringan, sehingga hasilnya
deterministik, cepat, dan tidak membebani sumber.
"""

import json
import logging
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from config import settings
from models.hazard import (
    ZONE_LABELS,
    ZONE_ORDER,
    KrbPolygon,
    KrbSource,
    KrbZone,
    KrbZoneResponse,
)

logger = logging.getLogger(__name__)


class HazardService:
    def __init__(self, data_dir: Path | None = None):
        self._data_dir = data_dir or Path(settings.krb_snapshot_dir)
        self._index: dict[str, Any] | None = None
        self._index_loaded_at: datetime | None = None
        self._file_cache: dict[str, dict[str, Any] | None] = {}

    # --- internal -------------------------------------------------------

    @property
    def data_dir(self) -> Path:
        return self._data_dir

    def _is_index_stale(self) -> bool:
        if self._index_loaded_at is None:
            return True
        age_hours = (datetime.now(timezone.utc) - self._index_loaded_at).total_seconds() / 3600
        return age_hours > settings.krb_cache_ttl_hours

    def _read_index(self) -> dict[str, Any]:
        if self._index is not None and not self._is_index_stale():
            return self._index
        index_path = self.data_dir / "index.json"
        if not index_path.exists():
            logger.warning(f"Snapshot KRB tidak ditemukan di {index_path}")
            self._index = {"volcanoes": {}, "source": {}, "built_at": None}
        else:
            self._index = json.loads(index_path.read_text(encoding="utf-8"))
            # Cache entri per gunung direset saat index berubah (snapshot baru).
            self._file_cache.clear()
        self._index_loaded_at = datetime.now(timezone.utc)
        return self._index

    def _read_volcano_file(self, volcano_id: str) -> dict[str, Any] | None:
        if volcano_id in self._file_cache:
            return self._file_cache[volcano_id]
        path = self.data_dir / f"{volcano_id}.geojson"
        payload: dict[str, Any] | None = None
        if path.exists():
            try:
                payload = json.loads(path.read_text(encoding="utf-8"))
            except json.JSONDecodeError:
                logger.error(f"Snapshot KRB rusak: {path}")
                payload = None
        self._file_cache[volcano_id] = payload
        return payload

    def _source_from_index(self, index: dict[str, Any]) -> KrbSource | None:
        source = index.get("source") or {}
        built_at_raw = source.get("built_at") or index.get("built_at")
        if not source.get("url"):
            return None
        return KrbSource(
            name=source.get("name") or "Peta Kawasan Rawan Bencana Gunung Api (BIG Satu Peta)",
            url=source["url"],
            official_map_url=source.get("official_map_url")
            or "https://magma.esdm.go.id/v1/gunung-api/peta-kawasan-rawan-bencana",
            built_at=_parse_dt(built_at_raw),
            note=source.get("note") or "Peta KRB bersifat umum, bukan peta krisis.",
        )

    # --- public ---------------------------------------------------------

    def reload(self) -> None:
        """Paksa baca ulang snapshot dari disk (dipakai pada tes)."""
        self._index = None
        self._index_loaded_at = None
        self._file_cache.clear()

    def available_volcano_ids(self) -> list[str]:
        return sorted((self._read_index().get("volcanoes") or {}).keys())

    def get_zones(self, volcano_id: str, volcano_name: str | None = None) -> KrbZoneResponse:
        index = self._read_index()
        entry = (index.get("volcanoes") or {}).get(volcano_id)
        now = datetime.now(timezone.utc)

        if not entry:
            known = volcano_id in (index.get("app_slugs") or [])
            return KrbZoneResponse(
                volcano_id=volcano_id,
                volcano_name=volcano_name,
                available=False,
                source=self._source_from_index(index),
                zones=[],
                total_polygons=0,
                fetched_at=now,
                is_stale=False,
                message=(
                    "Peta KRB resmi belum tersedia untuk gunung ini."
                    if known
                    else "Gunung ini tidak ada dalam daftar gunung aplikasi."
                ),
            )

        payload = self._read_volcano_file(volcano_id)
        if not payload:
            return KrbZoneResponse(
                volcano_id=volcano_id,
                volcano_name=entry.get("name") or volcano_name,
                available=False,
                source=self._source_from_index(index),
                zones=[],
                total_polygons=0,
                fetched_at=now,
                is_stale=False,
                message="Snapshot KRB untuk gunung ini tidak dapat dibaca.",
            )

        grouped: dict[str, list[KrbPolygon]] = {}
        for feature in payload.get("features") or []:
            props = feature.get("properties") or {}
            zone = props.get("zone")
            geometry = feature.get("geometry")
            if not zone or not geometry:
                continue
            grouped.setdefault(zone, []).append(
                KrbPolygon(
                    geometry=geometry,
                    hazard=(props.get("hazard") or "").strip(),
                    year=props.get("year"),
                    lcode=props.get("lcode"),
                )
            )

        zones = [
            KrbZone(
                zone=zone,
                level=ZONE_ORDER.get(zone, 0),
                label=ZONE_LABELS.get(zone, zone),
                year=max(
                    (p.year for p in polygons if isinstance(p.year, int)),
                    default=None,
                ),
                polygons=polygons,
            )
            for zone, polygons in grouped.items()
        ]
        zones.sort(key=lambda z: z.level, reverse=True)

        return KrbZoneResponse(
            volcano_id=volcano_id,
            volcano_name=entry.get("name") or volcano_name,
            available=bool(zones),
            source=self._source_from_index(index),
            zones=zones,
            total_polygons=sum(len(z.polygons) for z in zones),
            fetched_at=now,
            is_stale=self._is_index_stale(),
            message=None if zones else "Data KRB untuk gunung ini kosong.",
        )


def _parse_dt(value: Any) -> datetime:
    if isinstance(value, str):
        try:
            return datetime.fromisoformat(value.replace("Z", "+00:00"))
        except ValueError:
            pass
    return datetime.now(timezone.utc)


hazard_service = HazardService()
