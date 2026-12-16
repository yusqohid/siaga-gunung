import json
from pathlib import Path

import pytest
from httpx import ASGITransport, AsyncClient

from main import app
from services.hazard_service import HazardService, hazard_service

DATA_DIR = Path(__file__).resolve().parents[1] / "data/krb"

LON_MIN, LON_MAX = 95.0, 142.0
LAT_MIN, LAT_MAX = -11.0, 6.0


@pytest.fixture(autouse=True)
def fresh_service():
    hazard_service.reload()
    yield
    hazard_service.reload()


async def _get(path: str):
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        return await ac.get(path)


def _iter_coords(geometry: dict):
    if geometry["type"] == "Polygon":
        for ring in geometry["coordinates"]:
            yield from ring
    else:
        for polygon in geometry["coordinates"]:
            for ring in polygon:
                yield from ring


@pytest.mark.asyncio
async def test_merapi_zones_are_complete_and_ordered():
    resp = await _get("/api/v1/volcanoes/merapi/hazard-zones")
    assert resp.status_code == 200
    data = resp.json()

    assert data["available"] is True
    assert data["volcano_name"] == "Merapi"
    assert data["source"]["url"].startswith("https://kspservices.big.go.id/")
    assert data["is_stale"] is False

    zones = data["zones"]
    assert [z["zone"] for z in zones] == ["KRB_III", "KRB_II", "KRB_I"]
    assert all(z["label"].startswith("KRB ") for z in zones)
    assert all(z["year"] == 2010 for z in zones)
    assert data["total_polygons"] == sum(len(z["polygons"]) for z in zones)
    assert data["total_polygons"] >= 3

    for zone in zones:
        assert zone["polygons"], f"{zone['zone']} tanpa poligon"
        for polygon in zone["polygons"]:
            assert polygon["hazard"].strip(), "deskripsi bahaya tidak boleh kosong"
            assert polygon["geometry"]["type"] in {"Polygon", "MultiPolygon"}


@pytest.mark.asyncio
async def test_zone_geometry_stays_inside_indonesia():
    resp = await _get("/api/v1/volcanoes/semeru/hazard-zones")
    data = resp.json()
    assert data["available"] is True
    for zone in data["zones"]:
        for polygon in zone["polygons"]:
            for lon, lat in _iter_coords(polygon["geometry"]):
                assert LON_MIN <= lon <= LON_MAX
                assert LAT_MIN <= lat <= LAT_MAX


@pytest.mark.asyncio
async def test_unavailable_zone_is_not_an_error():
    resp = await _get("/api/v1/volcanoes/hobal/hazard-zones")
    assert resp.status_code == 200
    data = resp.json()
    assert data["available"] is False
    assert data["zones"] == []
    assert "belum tersedia" in data["message"].lower()

    # Sumber tetap dilaporkan supaya UI bisa menautkan peta resmi.
    assert data["source"]["official_map_url"].startswith("https://magma.esdm.go.id/")


@pytest.mark.asyncio
async def test_unknown_volcano_id_is_distinguished():
    resp = await _get("/api/v1/volcanoes/gunung-tidak-ada/hazard-zones")
    assert resp.status_code == 200
    data = resp.json()
    assert data["available"] is False
    assert "tidak ada dalam daftar" in data["message"].lower()


def test_snapshot_covers_almost_every_app_volcano():
    index = json.loads((DATA_DIR / "index.json").read_text(encoding="utf-8"))
    volcanoes = index["volcanoes"]
    app_slugs = index["app_slugs"]

    assert len(app_slugs) >= 69
    coverage = len(volcanoes) / len(app_slugs)
    assert coverage >= 0.95, f"cakupan KRB hanya {coverage:.1%}"
    assert set(volcanoes).issubset(set(app_slugs))
    assert index["app_names_without_krb"] == ["Hobal"]


def test_every_index_entry_has_a_matching_file():
    index = json.loads((DATA_DIR / "index.json").read_text(encoding="utf-8"))
    for slug in index["volcanoes"]:
        assert (DATA_DIR / f"{slug}.geojson").exists(), f"file untuk {slug} hilang"


def test_snapshot_geometry_is_well_formed():
    service = HazardService(DATA_DIR)
    slugs = service.available_volcano_ids()
    assert len(slugs) >= 65

    for slug in slugs:
        payload = json.loads((DATA_DIR / f"{slug}.geojson").read_text(encoding="utf-8"))
        for feature in payload["features"]:
            props = feature["properties"]
            assert props["data_status"] == "official_digitized"
            assert props["zone"] in {"KRB_I", "KRB_II", "KRB_III"}
            assert props["source_url"].startswith("https://")
            geometry = feature["geometry"]
            if geometry["type"] == "Polygon":
                rings = geometry["coordinates"]
            else:
                rings = [ring for polygon in geometry["coordinates"] for ring in polygon]
            for ring in rings:
                assert len(ring) >= 4, f"ring terlalu pendek di {slug}"
                assert ring[0] == ring[-1], f"ring tidak tertutup di {slug}"
