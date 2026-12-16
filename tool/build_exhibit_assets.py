#!/usr/bin/env python3
"""Bangun bundel aset offline untuk mode pameran (EXPO).

Dijalankan manual saat internet tersedia; hasilnya di-commit ke
`assets/exhibit/` supaya layar panggung tidak pernah butuh jaringan.

Isi bundel:
  - volcanoes.json           snapshot daftar gunung (dari API publik proyek)
  - terrain/<id>.bin + .json grid elevasi 88x88 (30 km) untuk gunung panggung
  - krb/<id>.json            poligon KRB 5 gunung (bentuk respons API zones)
  - manifest.json            ringkasan sumber & waktu bangun

Pemakaian:
    python3 tool/build_exhibit_assets.py
    python3 tool/build_exhibit_assets.py --skip-network   # pakai tile cache lokal
"""

from __future__ import annotations

import argparse
import json
import math
import struct
import sys
import urllib.request
import zlib
from datetime import datetime, timezone
from pathlib import Path

REPO_DIR = Path(__file__).resolve().parents[1]
OUT_DIR = REPO_DIR / "assets" / "exhibit"
KRB_DIR = REPO_DIR / "backend" / "data" / "krb"
TILE_CACHE = REPO_DIR / "backend" / "data" / "cache" / "terrain"

VOLCANO_API = "https://siaga-gunung.onrender.com/api/v1/volcanoes"
TERRARIUM_URL = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"

STAGE_VOLCANOES = [
    {"id": "merapi", "name": "Merapi", "lat": -7.54, "lon": 110.446},
    {"id": "semeru", "name": "Semeru", "lat": -8.108, "lon": 112.922},
    {"id": "anak-krakatau", "name": "Anak Krakatau", "lat": -6.102, "lon": 105.423},
    {"id": "rinjani", "name": "Rinjani", "lat": -8.42, "lon": 116.47},
    {"id": "sinabung", "name": "Sinabung", "lat": 3.17, "lon": 98.392},
]

GRID_SIZE = 88          # sama dengan TerrainQuality.low.gridSize
EXTENT_KM = 30.0        # sama dengan TerrainExtent.km30
TILE_SIZE = 256
MAX_PIXELS = 768


def log(msg: str) -> None:
    print(msg, file=sys.stderr)


def fetch_bytes(url: str, timeout: int = 40) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "SiagaGunung-expo-assets/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read()


# ---------------------------------------------------------------------------
# PNG (8-bit, non-interlaced; color type 0/2/6) -> byte array RGB
# ---------------------------------------------------------------------------

def decode_png(data: bytes) -> tuple[int, int, bytes, int]:
    assert data[:8] == b"\x89PNG\r\n\x1a\n", "bukan PNG"
    pos = 8
    width = height = 0
    bit_depth = color_type = 0
    palette: bytes | None = None
    idat = bytearray()
    while pos < len(data):
        length, ctype = struct.unpack(">I4s", data[pos:pos + 8])
        chunk = data[pos + 8:pos + 8 + length]
        pos += 12 + length
        if ctype == b"IHDR":
            width, height, bit_depth, color_type, _, _, interlace = struct.unpack(
                ">IIBBBBB", chunk
            )
            assert bit_depth == 8, "hanya mendukung 8-bit"
            assert interlace == 0, "tidak mendukung interlace"
        elif ctype == b"PLTE":
            palette = chunk
        elif ctype == b"IDAT":
            idat.extend(chunk)
        elif ctype == b"IEND":
            break

    channels = {0: 1, 2: 3, 3: 1, 6: 4}[color_type]
    raw = zlib.decompress(bytes(idat))
    stride = width * channels

    out = bytearray(height * stride)
    prev = bytearray(stride)
    src = 0
    for row in range(height):
        filt = raw[src]
        src += 1
        line = bytearray(raw[src:src + stride])
        src += stride
        if filt == 1:  # Sub
            for i in range(channels, stride):
                line[i] = (line[i] + line[i - channels]) & 0xFF
        elif filt == 2:  # Up
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 0xFF
        elif filt == 3:  # Average
            for i in range(stride):
                left = line[i - channels] if i >= channels else 0
                line[i] = (line[i] + ((left + prev[i]) >> 1)) & 0xFF
        elif filt == 4:  # Paeth
            for i in range(stride):
                a = line[i - channels] if i >= channels else 0
                b = prev[i]
                c = prev[i - channels] if i >= channels else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                line[i] = (line[i] + pr) & 0xFF
        out[row * stride:(row + 1) * stride] = line
        prev = line

    if color_type == 3:
        assert palette is not None
        rgb = bytearray(width * height * 3)
        for i in range(width * height):
            idx = out[i] * 3
            rgb[i * 3:i * 3 + 3] = palette[idx:idx + 3]
        return width, height, bytes(rgb), 3
    return width, height, bytes(out), channels


def decode_terrarium(png: bytes) -> list[float]:
    width, height, pixels, channels = decode_png(png)
    count = width * height
    heights = [0.0] * count
    for i in range(count):
        o = i * channels
        r, g, b = pixels[o], pixels[o + 1], pixels[o + 2]
        heights[i] = (r * 256.0 + g + b / 256.0) - 32768.0
    return heights, width, height


# ---------------------------------------------------------------------------
# Slippy math — port langsung dari terrain_sampler.dart / dem_tile_source.dart
# ---------------------------------------------------------------------------

def lon_to_tile_x(lon: float, z: int) -> int:
    n = 1 << z
    return min(max(int(math.floor((lon + 180.0) / 360.0 * n)), 0), n - 1)


def lat_to_tile_y(lat: float, z: int) -> int:
    n = 1 << z
    lat = min(max(lat, -85.05112878), 85.05112878)
    rad = lat * math.pi / 180.0
    value = (1.0 - math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) / 2.0
    return min(max(int(math.floor(value * n)), 0), n - 1)


def meters_per_pixel(lat: float, z: int) -> float:
    return 156543.03392804097 * math.cos(lat * math.pi / 180.0) / (1 << z)


def pick_source_zoom(lat: float, extent_km: float) -> int:
    for z in range(14, 7, -1):
        if extent_km * 1000.0 / meters_per_pixel(lat, z) <= MAX_PIXELS:
            return z
    return 8


def bounds_for(lat: float, lon: float, extent_km: float) -> dict:
    half = extent_km * 1000.0 / 2.0
    d_lat = half / 110574.0
    cos_lat = min(max(abs(math.cos(lat * math.pi / 180.0)), 0.05), 1.0)
    d_lon = half / (111320.0 * cos_lat)
    return {
        "northLat": lat + d_lat,
        "westLon": lon - d_lon,
        "spanLat": d_lat * 2,
        "spanLon": d_lon * 2,
    }


def global_pixel_x(lon: float, z: int) -> float:
    return (lon + 180.0) / 360.0 * (1 << z) * TILE_SIZE


def global_pixel_y(lat: float, z: int) -> float:
    lat = min(max(lat, -85.05112878), 85.05112878)
    rad = lat * math.pi / 180.0
    value = (1.0 - math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) / 2.0
    return value * (1 << z) * TILE_SIZE


def load_tile(z: int, x: int, y: int, skip_network: bool) -> bytes:
    cached = TILE_CACHE / str(z) / str(x) / f"{y}.png"
    if cached.exists():
        return cached.read_bytes()
    if skip_network:
        raise RuntimeError(f"tile {z}/{x}/{y} tidak ada di cache lokal")
    url = TERRARIUM_URL.format(z=z, x=x, y=y)
    data = fetch_bytes(url)
    cached.parent.mkdir(parents=True, exist_ok=True)
    cached.write_bytes(data)
    return data


def build_grid(lat: float, lon: float, skip_network: bool) -> dict:
    bounds = bounds_for(lat, lon, EXTENT_KM)
    z = pick_source_zoom(lat, EXTENT_KM)
    x0 = lon_to_tile_x(bounds["westLon"], z)
    x1 = lon_to_tile_x(bounds["westLon"] + bounds["spanLon"], z)
    y0 = lat_to_tile_y(bounds["northLat"], z)
    y1 = lat_to_tile_y(bounds["northLat"] - bounds["spanLat"], z)

    tiles_x = x1 - x0 + 1
    tiles_y = y1 - y0 + 1
    mosaic_w = tiles_x * TILE_SIZE
    mosaic_h = tiles_y * TILE_SIZE
    mosaic = [0.0] * (mosaic_w * mosaic_h)

    for ty in range(y0, y1 + 1):
        for tx in range(x0, x1 + 1):
            png = load_tile(z, tx, ty, skip_network)
            heights, tw, th = decode_terrarium(png)
            ox = (tx - x0) * TILE_SIZE
            oy = (ty - y0) * TILE_SIZE
            for py in range(th):
                src = py * tw
                dst = (oy + py) * mosaic_w + ox
                mosaic[dst:dst + tw] = heights[src:src + tw]

    left = global_pixel_x(bounds["westLon"], z) - x0 * TILE_SIZE
    right = global_pixel_x(bounds["westLon"] + bounds["spanLon"], z) - x0 * TILE_SIZE
    top = global_pixel_y(bounds["northLat"], z) - y0 * TILE_SIZE
    bottom = global_pixel_y(bounds["northLat"] - bounds["spanLat"], z) - y0 * TILE_SIZE

    size = GRID_SIZE
    step_x = (right - left) / (size - 1)
    step_y = (bottom - top) / (size - 1)
    radius_x = max(1.0, step_x / 2)
    radius_y = max(1.0, step_y / 2)

    grid = [0.0] * (size * size)
    for iy in range(size):
        cy = top + step_y * iy
        ya = min(max(int(math.floor(cy - radius_y)), 0), mosaic_h - 1)
        yb = min(max(int(math.ceil(cy + radius_y)), 0), mosaic_h - 1)
        for ix in range(size):
            cx = left + step_x * ix
            xa = min(max(int(math.floor(cx - radius_x)), 0), mosaic_w - 1)
            xb = min(max(int(math.ceil(cx + radius_x)), 0), mosaic_w - 1)
            total = 0.0
            count = 0
            for py in range(ya, yb + 1):
                row = py * mosaic_w
                for px in range(xa, xb + 1):
                    value = mosaic[row + px]
                    if math.isfinite(value):
                        total += value
                        count += 1
            grid[iy * size + ix] = total / count if count else 0.0

    return {
        "size": size,
        "sourceZoom": z,
        "northLat": bounds["northLat"],
        "westLon": bounds["westLon"],
        "spanLat": bounds["spanLat"],
        "spanLon": bounds["spanLon"],
        "centerLat": lat,
        "centerLon": lon,
        "extentMeters": EXTENT_KM * 1000.0,
        "minHeight": min(grid),
        "maxHeight": max(grid),
        "heights": grid,
    }


# ---------------------------------------------------------------------------
# KRB: geojson snapshot -> bentuk respons API (sama dengan HazardService)
# ---------------------------------------------------------------------------

def build_krb_asset(volcano_id: str, index: dict) -> dict:
    entry = (index.get("volcanoes") or {}).get(volcano_id)
    source_raw = index.get("source") or {}
    built_at = source_raw.get("built_at") or index.get("built_at")
    source = {
        "name": source_raw.get("name") or "Peta Kawasan Rawan Bencana Gunung Api (BIG Satu Peta)",
        "url": source_raw.get("url") or "",
        "official_map_url": source_raw.get("official_map_url")
        or "https://magma.esdm.go.id/v1/gunung-api/peta-kawasan-rawan-bencana",
        "built_at": built_at,
        "note": "Peta KRB bersifat umum, bukan peta krisis.",
    }
    path = KRB_DIR / f"{volcano_id}.geojson"
    if not path.exists():
        return {
            "volcano_id": volcano_id,
            "available": False,
            "zones": [],
            "source": source,
            "fetched_at": datetime.now(timezone.utc).isoformat(),
            "is_stale": False,
            "message": "Snapshot KRB tidak tersedia.",
        }

    payload = json.loads(path.read_text(encoding="utf-8"))
    grouped: dict[str, list[dict]] = {}
    for feature in payload.get("features") or []:
        props = feature.get("properties") or {}
        zone = props.get("zone")
        geometry = feature.get("geometry")
        if not zone or not geometry:
            continue
        grouped.setdefault(zone, []).append({
            "geometry": geometry,
            "hazard": (props.get("hazard") or "").strip(),
            "year": props.get("year"),
            "lcode": props.get("lcode"),
        })

    order = {"KRB_III": 3, "KRB_II": 2, "KRB_I": 1}
    labels = {"KRB_III": "KRB III", "KRB_II": "KRB II", "KRB_I": "KRB I"}
    zones = []
    for zone, polygons in grouped.items():
        years = [p["year"] for p in polygons if isinstance(p["year"], int)]
        zones.append({
            "zone": zone,
            "level": order.get(zone, 0),
            "label": labels.get(zone, zone),
            "year": max(years) if years else None,
            "polygons": polygons,
        })
    zones.sort(key=lambda z: z["level"], reverse=True)

    return {
        "volcano_id": volcano_id,
        "volcano_name": (entry or {}).get("name"),
        "available": bool(zones),
        "source": source,
        "zones": zones,
        "total_polygons": sum(len(z["polygons"]) for z in zones),
        "fetched_at": datetime.now(timezone.utc).isoformat(),
        "is_stale": False,
        "message": None if zones else "Data KRB gunung ini kosong.",
    }


def build_volcano_snapshot(skip_network: bool) -> dict:
    target = OUT_DIR / "volcanoes.json"
    if skip_network and target.exists():
        return json.loads(target.read_text(encoding="utf-8"))
    raw = json.loads(fetch_bytes(VOLCANO_API).decode("utf-8"))
    keep = []
    for item in raw.get("volcanoes") or []:
        keep.append({
            "id": item.get("id"),
            "name": item.get("name"),
            "activity_level": item.get("activity_level"),
            "level_label": item.get("level_label"),
            "location": item.get("location"),
            "report_time": item.get("report_time"),
            "fetched_at": item.get("fetched_at"),
        })
    snapshot = {
        "fetched_at": raw.get("fetched_at")
        or datetime.now(timezone.utc).isoformat(),
        "count": len(keep),
        "volcanoes": keep,
    }
    target.write_text(json.dumps(snapshot, ensure_ascii=False, indent=1), encoding="utf-8")
    return snapshot


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--skip-network", action="store_true")
    args = parser.parse_args()

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    (OUT_DIR / "terrain").mkdir(exist_ok=True)
    (OUT_DIR / "krb").mkdir(exist_ok=True)

    index_path = KRB_DIR / "index.json"
    index = json.loads(index_path.read_text(encoding="utf-8")) if index_path.exists() else {}

    snapshot = build_volcano_snapshot(args.skip_network)
    levels = {v["id"]: v.get("activity_level") for v in snapshot.get("volcanoes", [])}
    log(f"volcanoes.json: {snapshot.get('count')} gunung")

    for volcano in STAGE_VOLCANOES:
        vid = volcano["id"]
        log(f"[{vid}] terrain + krb ...")
        grid = build_grid(volcano["lat"], volcano["lon"], args.skip_network)
        heights = grid.pop("heights")
        (OUT_DIR / "terrain" / f"{vid}.bin").write_bytes(
            struct.pack(f"<{len(heights)}f", *heights)
        )
        meta = {
            **grid,
            "id": vid,
            "name": volcano["name"],
            "activity_level": levels.get(vid),
        }
        (OUT_DIR / "terrain" / f"{vid}.json").write_text(
            json.dumps(meta, indent=1), encoding="utf-8"
        )
        krb = build_krb_asset(vid, index)
        (OUT_DIR / "krb" / f"{vid}.json").write_text(
            json.dumps(krb, ensure_ascii=False, separators=(",", ":")),
            encoding="utf-8",
        )
        log(
            f"[{vid}] elevasi {grid['minHeight']:.0f}..{grid['maxHeight']:.0f} m, "
            f"z{grid['sourceZoom']}, krb {len(krb['zones'])} zona / {krb['total_polygons']} poligon"
        )

    manifest = {
        "built_at": datetime.now(timezone.utc).isoformat(),
        "grid_size": GRID_SIZE,
        "extent_km": EXTENT_KM,
        "stage_volcanoes": [v["id"] for v in STAGE_VOLCANOES],
        "volcano_snapshot_count": snapshot.get("count"),
        "sources": {
            "volcanoes": "SiagaGunung API / MAGMA Indonesia (snapshot)",
            "terrain": "AWS Terrain Tiles (Terrarium) — Mapzen/Amazon Public Datasets",
            "krb": "BIG Satu Peta / PVMBG — snapshot lokal backend/data/krb",
        },
    }
    (OUT_DIR / "manifest.json").write_text(
        json.dumps(manifest, indent=1), encoding="utf-8"
    )
    log("selesai: " + str(OUT_DIR.relative_to(REPO_DIR)))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
