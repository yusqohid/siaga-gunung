import 'dart:math' as math;
import 'dart:typed_data';

import 'package:latlong2/latlong.dart';

import '../domain/terrain_models.dart';
import 'dem_tile_source.dart';

/// Menyusun grid elevasi dari beberapa tile DEM.
///
/// Tile dijahit menjadi satu mosaik, lalu di-resample (rata-rata area) ke
/// grid [TerrainQuality.gridSize] x [TerrainQuality.gridSize].
class TerrainSampler {
  final DemTileSource source;

  TerrainSampler({DemTileSource? source}) : source = source ?? DemTileSource();

  Future<TerrainGrid> load({
    required LatLng center,
    required TerrainExtent extent,
    required TerrainQuality quality,
  }) async {
    final bounds = DemTileSource.boundsFor(center, extent.kilometers);
    final z = DemTileSource.pickSourceZoom(center.latitude, extent.kilometers);

    final x0 = DemTileSource.lonToTileX(bounds.westLon, z);
    final x1 = DemTileSource.lonToTileX(bounds.eastLon, z);
    final y0 = DemTileSource.latToTileY(bounds.northLat, z);
    final y1 = DemTileSource.latToTileY(bounds.southLat, z);

    final tilesX = x1 - x0 + 1;
    final tilesY = y1 - y0 + 1;
    if (tilesX <= 0 || tilesY <= 0) {
      throw StateError('Area terrain tidak valid.');
    }

    final coords = <DemTileCoord>[
      for (var ty = y0; ty <= y1; ty++)
        for (var tx = x0; tx <= x1; tx++) DemTileCoord(z, tx, ty),
    ];

    final tileData = await _loadAll(coords);
    final mosaic = _stitch(coords, tileData, tilesX, tilesY, z, x0, y0);

    return _resample(
      mosaic: mosaic.mosaic,
      mosaicWidth: mosaic.width,
      mosaicHeight: mosaic.height,
      bounds: bounds,
      z: z,
      tileX0: x0,
      tileY0: y0,
      quality: quality,
      center: center,
      extentMeters: extent.kilometers * 1000.0,
    );
  }

  Future<List<Float32List>> _loadAll(List<DemTileCoord> coords) async {
    const concurrency = 6;
    final results = List<Float32List?>.filled(coords.length, null);
    var next = 0;

    Future<void> worker() async {
      while (true) {
        final index = next++;
        if (index >= coords.length) return;
        results[index] = await source.elevationTile(coords[index]);
      }
    }

    await Future.wait(List.generate(
      math.min(concurrency, coords.length),
      (_) => worker(),
    ));

    if (results.any((tile) => tile == null)) {
      throw StateError('Sebagian tile elevasi gagal dimuat.');
    }
    return results.cast<Float32List>();
  }

  _Mosaic _stitch(
    List<DemTileCoord> coords,
    List<Float32List> tiles,
    int tilesX,
    int tilesY,
    int z,
    int tileX0,
    int tileY0,
  ) {
    const tileSize = DemTileSource.tileSize;
    final width = tilesX * tileSize;
    final height = tilesY * tileSize;
    final mosaic = Float32List(width * height);

    for (var index = 0; index < coords.length; index++) {
      final coord = coords[index];
      final tile = tiles[index];
      final offsetX = (coord.x - tileX0) * tileSize;
      final offsetY = (coord.y - tileY0) * tileSize;
      for (var ty = 0; ty < tileSize; ty++) {
        final srcRow = ty * tileSize;
        final dstRow = (offsetY + ty) * width + offsetX;
        for (var tx = 0; tx < tileSize; tx++) {
          mosaic[dstRow + tx] = tile[srcRow + tx];
        }
      }
    }

    return _Mosaic(mosaic, width, height);
  }

  TerrainGrid _resample({
    required Float32List mosaic,
    required int mosaicWidth,
    required int mosaicHeight,
    required TerrainBounds bounds,
    required int z,
    required int tileX0,
    required int tileY0,
    required TerrainQuality quality,
    required LatLng center,
    required double extentMeters,
  }) {
    final size = quality.gridSize;
    final heights = Float32List(size * size);

    // Posisi bbox di dalam mosaik, dalam piksel.
    final mosaicLeft = _globalPixelX(bounds.westLon, z) - tileX0 * DemTileSource.tileSize;
    final mosaicRight = _globalPixelX(bounds.eastLon, z) - tileX0 * DemTileSource.tileSize;
    final mosaicTop = _globalPixelY(bounds.northLat, z) - tileY0 * DemTileSource.tileSize;
    final mosaicBottom = _globalPixelY(bounds.southLat, z) - tileY0 * DemTileSource.tileSize;

    // Ukuran footprint satu sel grid dalam piksel mosaik.
    final stepX = (mosaicRight - mosaicLeft) / (size - 1);
    final stepY = (mosaicBottom - mosaicTop) / (size - 1);
    final radiusX = math.max(1, stepX / 2);
    final radiusY = math.max(1, stepY / 2);

    for (var iy = 0; iy < size; iy++) {
      final cy = mosaicTop + stepY * iy;
      final yStart = (cy - radiusY).floor().clamp(0, mosaicHeight - 1);
      final yEnd = (cy + radiusY).ceil().clamp(0, mosaicHeight - 1);
      for (var ix = 0; ix < size; ix++) {
        final cx = mosaicLeft + stepX * ix;
        final xStart = (cx - radiusX).floor().clamp(0, mosaicWidth - 1);
        final xEnd = (cx + radiusX).ceil().clamp(0, mosaicWidth - 1);

        var sum = 0.0;
        var count = 0;
        for (var py = yStart; py <= yEnd; py++) {
          final rowOffset = py * mosaicWidth;
          for (var px = xStart; px <= xEnd; px++) {
            final value = mosaic[rowOffset + px];
            if (value.isFinite) {
              sum += value;
              count++;
            }
          }
        }
        heights[iy * size + ix] = count == 0 ? 0.0 : sum / count;
      }
    }

    return TerrainGrid(
      size: size,
      northLat: bounds.northLat,
      westLon: bounds.westLon,
      spanLat: bounds.spanLat,
      spanLon: bounds.spanLon,
      heights: heights,
      center: center,
      extentMeters: extentMeters,
    );
  }

  static double _globalPixelX(double lon, int z) {
    return (lon + 180.0) / 360.0 * (1 << z) * DemTileSource.tileSize;
  }

  static double _globalPixelY(double lat, int z) {
    final clamped = lat.clamp(-85.05112878, 85.05112878);
    final rad = clamped * math.pi / 180.0;
    final value = (1.0 - math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) / 2.0;
    return value * (1 << z) * DemTileSource.tileSize;
  }
}

class _Mosaic {
  final Float32List mosaic;
  final int width;
  final int height;

  const _Mosaic(this.mosaic, this.width, this.height);
}
