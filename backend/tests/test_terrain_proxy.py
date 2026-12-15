import asyncio
import time

import pytest
from httpx import ASGITransport, AsyncClient

import api.v1.terrain as terrain_module
from config import settings
from main import app
from services.tile_cache import TerrainTileCache

FAKE_PNG = b"\x89PNG\r\n\x1a\n" + b"0" * 64


class _FakeResponse:
    def __init__(self, status_code: int = 200, content: bytes = FAKE_PNG, headers: dict | None = None):
        self.status_code = status_code
        self.content = content
        self.headers = headers if headers is not None else {"content-type": "image/png"}

    def raise_for_status(self) -> None:
        if self.status_code >= 400:
            raise RuntimeError(f"status {self.status_code}")


class _FakeClient:
    """Klien httpx palsu: mencatat URL yang diminta."""

    def __init__(self, response: _FakeResponse, calls: list[str]):
        self._response = response
        self._calls = calls

    def __call__(self, *args, **kwargs):
        return self

    async def __aenter__(self):
        return self

    async def __aexit__(self, *args):
        return False

    async def get(self, url: str):
        self._calls.append(url)
        return self._response


@pytest.fixture(autouse=True)
def isolated_cache(tmp_path, monkeypatch):
    cache = TerrainTileCache(tmp_path / "terrain", max_bytes=1024 * 1024)
    monkeypatch.setattr(terrain_module, "_cache", cache)
    monkeypatch.setattr(settings, "terrain_max_retries", 0)
    return cache


async def _get(path: str, headers: dict | None = None):
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        return await ac.get(path, headers=headers or {})


@pytest.mark.asyncio
async def test_rejects_zoom_outside_supported_range():
    for z in (1, 7, 15, 30):
        resp = await _get(f"/api/v1/terrain/tile/{z}/0/0")
        assert resp.status_code == 422, f"zoom {z} seharusnya ditolak"


@pytest.mark.asyncio
async def test_rejects_tile_index_outside_zoom_grid():
    assert (await _get("/api/v1/terrain/tile/10/1024/0")).status_code == 422
    assert (await _get("/api/v1/terrain/tile/10/0/-1")).status_code == 422


@pytest.mark.asyncio
async def test_fetches_and_caches_tile(monkeypatch):
    calls: list[str] = []
    monkeypatch.setattr(
        terrain_module.httpx, "AsyncClient", _FakeClient(_FakeResponse(), calls)
    )

    resp = await _get("/api/v1/terrain/tile/12/3304/2134")
    assert resp.status_code == 200
    assert resp.headers["content-type"] == "image/png"
    assert resp.content == FAKE_PNG
    assert "immutable" in resp.headers["cache-control"]
    assert resp.headers["etag"] == '"12-3304-2134"'
    assert calls == [
        "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/12/3304/2134.png"
    ]

    # Permintaan kedua harus dilayani cache, bukan jaringan.
    calls.clear()
    second = await _get("/api/v1/terrain/tile/12/3304/2134")
    assert second.status_code == 200
    assert calls == [], "tile seharusnya sudah ada di cache disk"


@pytest.mark.asyncio
async def test_etag_short_circuits_with_304(monkeypatch):
    calls: list[str] = []
    monkeypatch.setattr(
        terrain_module.httpx, "AsyncClient", _FakeClient(_FakeResponse(), calls)
    )
    await _get("/api/v1/terrain/tile/12/1/1")
    calls.clear()

    resp = await _get("/api/v1/terrain/tile/12/1/1", headers={"if-none-match": '"12-1-1"'})
    assert resp.status_code == 304
    assert calls == []


@pytest.mark.asyncio
async def test_upstream_non_png_is_rejected(monkeypatch):
    calls: list[str] = []
    fake = _FakeResponse(content=b"<html>error</html>", headers={"content-type": "text/html"})
    monkeypatch.setattr(terrain_module.httpx, "AsyncClient", _FakeClient(fake, calls))

    resp = await _get("/api/v1/terrain/tile/12/2/2")
    assert resp.status_code == 502
    assert "tidak dapat diakses" in resp.json()["detail"]


@pytest.mark.asyncio
async def test_upstream_404_is_passed_through(monkeypatch):
    calls: list[str] = []
    monkeypatch.setattr(
        terrain_module.httpx, "AsyncClient", _FakeClient(_FakeResponse(status_code=404), calls)
    )

    resp = await _get("/api/v1/terrain/tile/12/3/3")
    assert resp.status_code == 404


def test_tile_url_ignores_untrusted_hosts():
    """URL dibangun hanya dari template + integer tervalidasi (anti-SSRF)."""
    url = terrain_module._tile_url(12, 3304, 2134)
    assert url.startswith("https://s3.amazonaws.com/elevation-tiles-prod/terrarium/")
    assert url.endswith("12/3304/2134.png")


@pytest.mark.asyncio
async def test_disk_cache_trims_oldest_entries(tmp_path):
    cache = TerrainTileCache(tmp_path / "c", max_bytes=1000)
    for i in range(6):
        await cache.put(10, i, 0, b"x" * 400)
        await asyncio.to_thread(time.sleep, 0.01)

    total = sum(p.stat().st_size for p in (tmp_path / "c").rglob("*.png"))
    assert total <= 1000
    assert len(list((tmp_path / "c").rglob("*.png"))) >= 2
