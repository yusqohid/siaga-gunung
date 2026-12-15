import asyncio
import logging

import httpx
from fastapi import APIRouter, HTTPException, Request, Response

from config import settings
from services.tile_cache import TerrainTileCache

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/terrain", tags=["terrain"])

_cache = TerrainTileCache(settings.terrain_cache_path, settings.terrain_cache_max_bytes)

_TILE_CACHE_HEADERS = {
    # DEM statis: aman di-cache lama oleh browser maupun Flutter.
    "Cache-Control": "public, max-age=31536000, immutable",
}


def _validate_tile(z: int, x: int, y: int) -> None:
    if not (settings.terrain_min_zoom <= z <= settings.terrain_max_zoom):
        raise HTTPException(
            status_code=422,
            detail=(
                f"Zoom tile harus antara {settings.terrain_min_zoom} dan "
                f"{settings.terrain_max_zoom}."
            ),
        )
    max_index = 2**z - 1
    if not (0 <= x <= max_index and 0 <= y <= max_index):
        raise HTTPException(status_code=422, detail="Koordinat tile di luar rentang zoom tersebut.")


def _tile_url(z: int, x: int, y: int) -> str:
    # URL dibangun dari template + integer tervalidasi, bukan dari input bebas.
    return settings.terrain_tile_url_template.format(z=z, x=x, y=y)


async def _fetch_tile(z: int, x: int, y: int) -> bytes:
    url = _tile_url(z, x, y)
    last_error: Exception | None = None

    for attempt in range(settings.terrain_max_retries + 1):
        try:
            async with httpx.AsyncClient(timeout=settings.terrain_timeout_seconds) as client:
                response = await client.get(url)
            if response.status_code == 404:
                raise HTTPException(status_code=404, detail="Tile tidak tersedia di sumber DEM.")
            if response.status_code != 200:
                raise RuntimeError(f"status {response.status_code}")
            content_type = response.headers.get("content-type", "")
            if "image/png" not in content_type:
                raise RuntimeError(f"content-type tidak dikenal: {content_type}")
            data = response.content
            if not data:
                raise RuntimeError("tile kosong")
            if len(data) > settings.terrain_max_tile_bytes:
                raise RuntimeError(f"tile terlalu besar: {len(data)} byte")
            return data
        except HTTPException:
            raise
        except Exception as exc:  # noqa: BLE001 - semua kegagalan sumber diperlakukan sama
            last_error = exc
            if attempt < settings.terrain_max_retries:
                await asyncio.sleep(settings.terrain_retry_backoff_seconds)

    logger.warning(f"Gagal mengambil tile DEM {z}/{x}/{y}: {last_error}")
    raise HTTPException(
        status_code=502,
        detail="Sumber data elevasi sedang tidak dapat diakses. Silakan coba lagi.",
    )


@router.get("/tile/{z}/{x}/{y}", response_class=Response)
async def get_terrain_tile(z: int, x: int, y: int, request: Request) -> Response:
    """Proxy + cache tile DEM (Terrarium). Atribusi: AWS Terrain Tiles (Mapzen)."""
    _validate_tile(z, x, y)

    etag = f'"{z}-{x}-{y}"'
    if request.headers.get("if-none-match") == etag:
        return Response(status_code=304, headers={**_TILE_CACHE_HEADERS, "ETag": etag})

    data = await _cache.get(z, x, y)
    if data is None:
        data = await _fetch_tile(z, x, y)
        await _cache.put(z, x, y, data)

    return Response(
        content=data,
        media_type="image/png",
        headers={**_TILE_CACHE_HEADERS, "ETag": etag},
    )
