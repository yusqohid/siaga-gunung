"""Bangun snapshot Zona KRB (Kawasan Rawan Bencana) gunung api dari BIG Satu Peta.

Sumber resmi:
  https://kspservices.big.go.id/satupeta/rest/services/PUBLIK/
  SUMBER_DAYA_ALAM_DAN_LINGKUNGAN/MapServer/11
  Layer: "Peta Kawasan Rawan Bencana Gunung Api (Area)" (poligon, SR 4326)
  Field: namobj (nama gunung), indga (1=KRB I, 2=KRB II, 3=KRB III),
         thterbit (tahun terbit), remark (deskripsi bahaya)

Skrip ini dijalankan MANUAL, bukan saat runtime. Hasilnya di-commit ke
backend/data/krb/ sehingga API tidak pernah memanggil layanan BIG saat melayani
pengguna (deterministik, offline-safe, dan tidak membebani sumber).

Pemakaian:
    cd backend
    python -m scripts.build_krb_snapshot            # bangun snapshot
    python -m scripts.build_krb_snapshot --check    # hanya laporkan cakupan
"""

from __future__ import annotations

import argparse
import json
import math
import re
import sys
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

import requests

BACKEND_DIR = Path(__file__).resolve().parents[1]
REPO_DIR = BACKEND_DIR.parent
APP_COORDINATES = REPO_DIR / "lib/features/map/data/volcano_coordinates.dart"
DATA_DIR = BACKEND_DIR / "data/krb"

SOURCE_URL = (
    "https://kspservices.big.go.id/satupeta/rest/services/PUBLIK/"
    "SUMBER_DAYA_ALAM_DAN_LINGKUNGAN/MapServer/11"
)
OFFICIAL_MAP_URL = "https://magma.esdm.go.id/v1/gunung-api/peta-kawasan-rawan-bencana"

ZONE_LEVELS = {1: "KRB_I", 2: "KRB_II", 3: "KRB_III"}

# Toleransi simplifikasi dalam derajat (~55 m) — cukup halus untuk skala
# 12-60 km yang dipakai layar 3D, tapi memangkas ratusan titik per ring.
SIMPLIFY_TOLERANCE_DEG = 0.0005

# Batas wilayah Indonesia untuk menolak geometri yang salah tempat.
LON_MIN, LON_MAX = 95.0, 142.0
LAT_MIN, LAT_MAX = -11.0, 6.0

# Nama gunung di aplikasi tidak selalu sama dengan nama di layer KRB.
# Dipetakan manual setelah inspeksi daftar nama layer (109 nama).
ALIASES: dict[str, list[str]] = {
    "bur ni telong": ["BURNI TELONG"],
    # MAGMA: "Ili Boleng" dan "Ili Lewotolok"; layer KRB memakai ejaan "Ile".
    "ili boleng": ["ILE BOLENG"],
    # Ile Lewotolok juga dikenal sebagai Lewotolo.
    "ili lewotolok": ["LEWOTOLO"],
    "lewotobi laki-laki": ["LEWOTOBI LAKI LAKI", "LEWOTOBI LAKI LAKI DAN PEREMPUAN"],
    "lewotobi perempuan": ["LEWOTOBI PEREMPUAN", "LEWOTOBI LAKI LAKI DAN PEREMPUAN"],
    "sangeangapi": ["SANGEANG API"],
    "sorikmarapi": ["SORIK MARAPI"],
    # Hobal adalah kawah anak Lewotobi; tidak punya poligon KRB sendiri.
    "hobal": [],
}


def log(message: str) -> None:
    print(message, file=sys.stderr)


def app_volcano_names() -> list[str]:
    """Nama gunung aplikasi, dibaca dari sumber koordinat Flutter."""
    text = APP_COORDINATES.read_text(encoding="utf-8")
    names = re.findall(r"^\s{4}'([^']+)': VolcanoCoordinate\(", text, re.MULTILINE)
    if not names:
        raise RuntimeError(f"Tidak ada nama gunung yang terbaca dari {APP_COORDINATES}")
    return names


def normalize_name(name: str) -> str:
    cleaned = re.sub(r"[^A-Za-z0-9\s]", " ", name).upper()
    return re.sub(r"\s+", " ", cleaned).strip()


def app_slug(name: str) -> str:
    """Samakan dengan generate_slug() di services.volcano_service."""
    clean = re.sub(r"[^a-zA-Z0-9\s-]", "", name).strip().lower()
    return re.sub(r"[\s_-]+", "-", clean)


def fetch_features() -> list[dict[str, Any]]:
    """Ambil seluruh fitur dengan paginasi.

    Satu permintaan penuh dengan geometri berukuran ~56 MB dan membuat koneksi
    putus, jadi data diambil per halaman. `maxAllowableOffset` membuat server
    menyederhanakan geometri (0.0005 derajat ~ 55 m) sehingga payload jauh lebih
    kecil tanpa kehilangan bentuk zona pada skala peta aplikasi.
    """
    base_params = {
        "where": "1=1",
        "outFields": "namobj,indga,thterbit,remark,lcode",
        "returnGeometry": "true",
        "outSR": "4326",
        "f": "geojson",
        "geometryPrecision": "6",
        "maxAllowableOffset": str(SIMPLIFY_TOLERANCE_DEG),
    }
    page_size = 100
    offset = 0
    collected: list[dict[str, Any]] = []

    while True:
        params = {
            **base_params,
            "resultOffset": str(offset),
            "resultRecordCount": str(page_size),
        }
        payload = _request_page(params)
        page = payload.get("features") or []
        collected.extend(page)
        log(f"  halaman offset={offset}: {len(page)} fitur (total {len(collected)})")
        if len(page) < page_size:
            break
        offset += page_size
        if offset > 20_000:  # pengaman loop tak terbatas
            log("PERINGATAN: batas paginasi tercapai; snapshot mungkin terpotong.")
            break

    if not collected:
        raise RuntimeError("Sumber KRB mengembalikan 0 fitur.")
    return collected


def _request_page(params: dict[str, str], attempts: int = 3) -> dict[str, Any]:
    last_error: Exception | None = None
    for attempt in range(1, attempts + 1):
        try:
            response = requests.get(SOURCE_URL + "/query", params=params, timeout=180)
            response.raise_for_status()
            return response.json()
        except Exception as exc:  # noqa: BLE001 - koneksi ke layanan publik bisa putus
            last_error = exc
            log(f"  percobaan {attempt}/{attempts} gagal: {type(exc).__name__}; ulangi...")
            time.sleep(2 * attempt)
    raise RuntimeError(f"Gagal mengambil halaman KRB dari sumber: {last_error}")


def _point_segment_distance(point: list[float], start: list[float], end: list[float]) -> float:
    px, py = point[0], point[1]
    sx, sy = start[0], start[1]
    ex, ey = end[0], end[1]
    dx, dy = ex - sx, ey - sy
    if dx == 0 and dy == 0:
        return math.hypot(px - sx, py - sy)
    t = ((px - sx) * dx + (py - sy) * dy) / (dx * dx + dy * dy)
    t = max(0.0, min(1.0, t))
    return math.hypot(px - (sx + t * dx), py - (sy + t * dy))


def simplify_ring(ring: list[list[float]], tolerance: float) -> list[list[float]]:
    """Douglas-Peucker pada satu ring tertutup, tanpa dependensi shapely."""
    if len(ring) <= 4:
        return ring

    points = ring[:-1] if ring[0] == ring[-1] else ring[:]
    closed = ring[0] == ring[-1]
    if len(points) <= 3:
        return ring

    keep = [False] * len(points)
    keep[0] = keep[-1] = True
    stack: list[tuple[int, int]] = [(0, len(points) - 1)]
    while stack:
        start, end = stack.pop()
        if end <= start + 1:
            continue
        max_dist = 0.0
        max_index = start
        for i in range(start + 1, end):
            dist = _point_segment_distance(points[i], points[start], points[end])
            if dist > max_dist:
                max_dist = dist
                max_index = i
        if max_dist > tolerance:
            keep[max_index] = True
            stack.append((start, max_index))
            stack.append((max_index, end))

    simplified = [p for p, k in zip(points, keep) if k]
    if len(simplified) < 3:
        return ring
    if closed:
        simplified.append(simplified[0])
    return simplified


def clean_ring(ring: list[list[float]], tolerance: float) -> list[list[float]] | None:
    """Bulatkan, validasi bbox Indonesia, lalu simplifikasi."""
    rounded = [[round(c[0], 6), round(c[1], 6)] for c in ring if len(c) >= 2]
    if len(rounded) < 4:
        return None
    if rounded[0] != rounded[-1]:
        rounded.append(rounded[0])
    for lon, lat in rounded:
        if not (LON_MIN <= lon <= LON_MAX and LAT_MIN <= lat <= LAT_MAX):
            return None
    return simplify_ring(rounded, tolerance)


def clean_geometry(geometry: dict[str, Any], tolerance: float) -> dict[str, Any] | None:
    """Normalisasi Polygon/MultiPolygon menjadi daftar ring luar yang bersih."""
    if not geometry:
        return None
    gtype = geometry.get("type")
    coords = geometry.get("coordinates") or []

    if gtype == "Polygon":
        rings = [coords[0]] if coords else []
    elif gtype == "MultiPolygon":
        rings = [polygon[0] for polygon in coords if polygon]
    else:
        return None

    cleaned = [ring for ring in (clean_ring(r, tolerance) for r in rings) if ring]
    if not cleaned:
        return None
    if len(cleaned) == 1:
        return {"type": "Polygon", "coordinates": [cleaned[0]]}
    return {"type": "MultiPolygon", "coordinates": [[ring] for ring in cleaned]}


def build_snapshot(check_only: bool = False) -> int:
    names = app_volcano_names()
    features = fetch_features()
    log(f"Sumber: {len(features)} fitur KRB; aplikasi: {len(names)} gunung.")

    by_name: dict[str, list[dict[str, Any]]] = {}
    for feature in features:
        krb_name = (feature.get("properties") or {}).get("namobj")
        if not krb_name:
            continue
        by_name.setdefault(normalize_name(krb_name), []).append(feature)

    index_volcanoes: dict[str, Any] = {}
    unmatched_app: list[str] = []
    used_krb_names: set[str] = set()
    written = 0

    for name in names:
        slug = app_slug(name)
        key = normalize_name(name)
        krb_names = ALIASES.get(name.lower(), [key])

        selected: list[dict[str, Any]] = []
        seen: set[tuple[Any, ...]] = set()
        for krb_name in krb_names:
            krb_key = normalize_name(krb_name)
            for feature in by_name.get(krb_key, []):
                used_krb_names.add(krb_key)
                props = feature.get("properties") or {}
                dedupe_key = (
                    props.get("namobj"),
                    props.get("indga"),
                    props.get("thterbit"),
                    (props.get("remark") or "")[:60],
                )
                if dedupe_key in seen:
                    continue
                seen.add(dedupe_key)
                selected.append(feature)

        if not selected:
            unmatched_app.append(name)
            continue

        out_features: list[dict[str, Any]] = []
        zone_levels: set[str] = set()
        years: list[int] = []
        point_count = 0

        for feature in selected:
            props = feature.get("properties") or {}
            level = props.get("indga")
            zone = ZONE_LEVELS.get(level)
            if not zone:
                continue
            geometry = clean_geometry(feature.get("geometry") or {}, SIMPLIFY_TOLERANCE_DEG)
            if not geometry:
                continue
            year = props.get("thterbit")
            out_features.append(
                {
                    "type": "Feature",
                    "properties": {
                        "volcano_id": slug,
                        "zone": zone,
                        "level": level,
                        "year": year,
                        "hazard": (props.get("remark") or "").strip(),
                        "krb_name": props.get("namobj"),
                        "lcode": props.get("lcode"),
                        "source": "BIG Satu Peta / PVMBG",
                        "source_url": SOURCE_URL,
                        "data_status": "official_digitized",
                    },
                    "geometry": geometry,
                }
            )
            zone_levels.add(zone)
            if isinstance(year, int):
                years.append(year)
            rings = (
                geometry["coordinates"]
                if geometry["type"] == "Polygon"
                else [ring for poly in geometry["coordinates"] for ring in poly]
            )
            point_count += sum(len(ring) for ring in rings)

        if not out_features:
            unmatched_app.append(name)
            continue

        payload = {
            "type": "FeatureCollection",
            "volcano_id": slug,
            "volcano_name": name,
            "source": {
                "name": "Peta Kawasan Rawan Bencana Gunung Api (Area) — BIG Satu Peta",
                "url": SOURCE_URL,
                "official_map_url": OFFICIAL_MAP_URL,
                "built_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
                "note": "Peta KRB bersifat umum, bukan peta krisis.",
            },
            "features": out_features,
        }

        index_volcanoes[slug] = {
            "name": name,
            "zones": sorted(zone_levels),
            "feature_count": len(out_features),
            "point_count": point_count,
            "year_max": max(years) if years else None,
        }

        if not check_only:
            DATA_DIR.mkdir(parents=True, exist_ok=True)
            (DATA_DIR / f"{slug}.geojson").write_text(
                json.dumps(payload, ensure_ascii=False, separators=(",", ":")),
                encoding="utf-8",
            )
        written += 1

    krb_unused = sorted(
        key for key in by_name if key not in used_krb_names
    )

    index = {
        "version": 1,
        "built_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "source": {
            "name": "Peta Kawasan Rawan Bencana Gunung Api (Area) — BIG Satu Peta",
            "url": SOURCE_URL,
            "official_map_url": OFFICIAL_MAP_URL,
            "licence_note": "Data publik BIG Satu Peta / PVMBG; dicantumkan sumbernya di aplikasi.",
        },
        "simplify_tolerance_deg": SIMPLIFY_TOLERANCE_DEG,
        "volcanoes": dict(sorted(index_volcanoes.items())),
        "app_slugs": sorted(app_slug(name) for name in names),
        "app_names_without_krb": unmatched_app,
        "krb_names_not_in_app": krb_unused,
    }

    if not check_only:
        DATA_DIR.mkdir(parents=True, exist_ok=True)
        (DATA_DIR / "index.json").write_text(
            json.dumps(index, ensure_ascii=False, indent=2), encoding="utf-8"
        )

    coverage = (written / len(names) * 100) if names else 0.0
    log(f"Tercakup: {written}/{len(names)} gunung ({coverage:.1f}%), {sum(v['feature_count'] for v in index_volcanoes.values())} fitur.")
    if unmatched_app:
        log(f"Tanpa KRB di layer ({len(unmatched_app)}): {', '.join(unmatched_app)}")
    log("Mode --check: tidak ada file yang ditulis." if check_only else f"Snapshot ditulis ke {DATA_DIR}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="hanya laporkan cakupan")
    args = parser.parse_args()
    return build_snapshot(check_only=args.check)


if __name__ == "__main__":
    raise SystemExit(main())
