"""Cache disk sederhana untuk tile DEM (terrain) dengan batas ukuran (LRU)."""

import asyncio
import logging
import os
from pathlib import Path

logger = logging.getLogger(__name__)


class TerrainTileCache:
    def __init__(self, root: Path, max_bytes: int):
        self._root = root
        self._max_bytes = max_bytes
        self._lock = asyncio.Lock()

    @property
    def root(self) -> Path:
        return self._root

    def _path(self, z: int, x: int, y: int) -> Path:
        return self._root / str(z) / str(x) / f"{y}.png"

    async def get(self, z: int, x: int, y: int) -> bytes | None:
        path = self._path(z, x, y)

        def _read() -> bytes | None:
            if not path.exists():
                return None
            try:
                data = path.read_bytes()
            except OSError:
                return None
            # Sentuh mtime agar urutan LRU mencerminkan pemakaian terakhir.
            try:
                os.utime(path, None)
            except OSError:
                pass
            return data

        return await asyncio.to_thread(_read)

    async def put(self, z: int, x: int, y: int, data: bytes) -> None:
        path = self._path(z, x, y)

        def _write() -> None:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)

        async with self._lock:
            await asyncio.to_thread(_write)
            await self._enforce_limit()

    async def _enforce_limit(self) -> None:
        def _trim() -> int:
            files: list[tuple[float, Path, int]] = []
            total = 0
            for path in self._root.rglob("*.png"):
                try:
                    stat = path.stat()
                except OSError:
                    continue
                files.append((stat.st_mtime, path, stat.st_size))
                total += stat.st_size
            if total <= self._max_bytes:
                return 0
            files.sort(key=lambda item: item[0])
            removed = 0
            for _, path, size in files:
                if total <= self._max_bytes:
                    break
                try:
                    path.unlink()
                    total -= size
                    removed += 1
                except OSError:
                    continue
            return removed

        try:
            removed = await asyncio.to_thread(_trim)
        except OSError as exc:  # pragma: no cover - kegagalan disk tidak fatal
            logger.warning(f"Gagal memangkas cache terrain: {exc}")
            return
        if removed:
            logger.info(f"Cache terrain dipangkas: {removed} tile dihapus (batas {self._max_bytes} byte).")
