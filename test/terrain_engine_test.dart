import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:siaga_gunung/features/map/data/volcano_coordinates.dart';
import 'package:siaga_gunung/features/terrain3d/data/dem_tile_source.dart';
import 'package:siaga_gunung/features/terrain3d/data/terrain_mesh_builder.dart';
import 'package:siaga_gunung/features/terrain3d/data/terrain_sampler.dart';
import 'package:siaga_gunung/features/terrain3d/domain/hazard_models.dart';
import 'package:siaga_gunung/features/terrain3d/domain/terrain_models.dart';

/// PNG 2x2 berisi elevasi Terrarium: 1000, 2000 / 0, 3000 meter.
const String _terrariumPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAFElEQVR4nGNsfsHA8oKB6a8EiAIAIkMEXM81j7YAAAAASUVORK5CYII=';

TerrainGrid _testGrid({int size = 9, double extentMeters = 10000}) {
  final heights = Float32List(size * size);
  for (var iy = 0; iy < size; iy++) {
    for (var ix = 0; ix < size; ix++) {
      heights[iy * size + ix] = 500.0 + iy * 10.0;
    }
  }
  return TerrainGrid(
    size: size,
    northLat: -7.4,
    westLon: 110.3,
    spanLat: 0.2,
    spanLon: 0.2,
    heights: heights,
    center: const LatLng(-7.5, 110.4),
    extentMeters: extentMeters,
  );
}

KrbRing _squareRing({double halfSizeDegrees = 0.05}) {
  const lat = -7.5;
  const lon = 110.4;
  return KrbRing(
    outer: [
      LatLng(lat - halfSizeDegrees, lon - halfSizeDegrees),
      LatLng(lat - halfSizeDegrees, lon + halfSizeDegrees),
      LatLng(lat + halfSizeDegrees, lon + halfSizeDegrees),
      LatLng(lat + halfSizeDegrees, lon - halfSizeDegrees),
      LatLng(lat - halfSizeDegrees, lon - halfSizeDegrees),
    ],
  );
}

HazardZoneCollection _collection({double halfSizeDegrees = 0.05}) {
  return HazardZoneCollection(
    volcanoId: 'merapi',
    volcanoName: 'Merapi',
    available: true,
    totalPolygons: 1,
    zones: [
      KrbZone(
        level: KrbZoneLevel.krbIII,
        year: 2010,
        polygons: [
          KrbPolygon(
            rings: [_squareRing(halfSizeDegrees: halfSizeDegrees)],
            hazard: 'Sering terlanda awan panas.',
            year: 2010,
          ),
        ],
      ),
    ],
  );
}

void main() {
  group('matematika tile DEM', () {
    test('tile x/y konsisten dengan fungsi kebalikannya', () {
      const lat = -7.54;
      const lon = 110.44;
      for (final z in [10, 11, 12, 13]) {
        final tx = DemTileSource.lonToTileX(lon, z);
        final ty = DemTileSource.latToTileY(lat, z);
        final westLon = DemTileSource.tileToLon(tx, z);
        final northLat = DemTileSource.tileToLat(ty, z);
        // Titik harus berada di dalam tile tersebut.
        expect(westLon, lessThanOrEqualTo(lon));
        expect(westLon + 360 / (1 << z), greaterThanOrEqualTo(lon));
        expect(northLat, greaterThanOrEqualTo(lat));
      }
    });

    test('zoom sumber dipilih agar bbox tidak melebihi 768 piksel', () {
      final z30 = DemTileSource.pickSourceZoom(-7.5, 30);
      final z12 = DemTileSource.pickSourceZoom(-7.5, 12);
      final z60 = DemTileSource.pickSourceZoom(-7.5, 60);

      expect(z30, 11);
      expect(z12, 13);
      expect(z60, 10);
      for (final entry in {30: z30, 12: z12, 60: z60}.entries) {
        final pixels = entry.key * 1000 / DemTileSource.metersPerPixel(-7.5, entry.value);
        expect(pixels, lessThanOrEqualTo(768));
      }
    });

    test('bbox mengikuti luas yang diminta', () {
      final bounds = DemTileSource.boundsFor(const LatLng(-7.5, 110.4), 30);
      expect(bounds.spanLat, closeTo(30000 / 110574, 1e-9));
      expect(bounds.spanLat, greaterThan(0.2));
      expect(bounds.westLon, lessThan(110.4));
      expect(bounds.eastLon, greaterThan(110.4));
    });
  });

  group('dekode Terrarium', () {
    test('elevasi dibaca sesuai rumus R*256 + G + B/256 - 32768', () async {
      final bytes = base64Decode(_terrariumPngBase64);
      final heights = await DemTileSource.decodeTerrarium(Uint8List.fromList(bytes));

      expect(heights.length, 4);
      expect(heights[0], closeTo(1000, 0.01));
      expect(heights[1], closeTo(2000, 0.01));
      expect(heights[2], closeTo(0, 0.01));
      expect(heights[3], closeTo(3000, 0.01));
    });
  });

  group('grid terrain', () {
    test('sampel tinggi bilinear dan deteksi di luar bbox', () {
      final grid = _testGrid();
      final northWest = LatLng(grid.northLat, grid.westLon);
      final southEast = LatLng(grid.northLat - grid.spanLat, grid.westLon + grid.spanLon);

      expect(grid.heightAtLatLng(northWest), closeTo(500, 0.5));
      expect(grid.heightAtLatLng(southEast), closeTo(580, 0.5));
      expect(grid.containsLatLng(northWest), isTrue);
      expect(grid.containsLatLng(const LatLng(0, 0)), isFalse);
      expect(grid.heightAtLatLng(const LatLng(0, 0)), 0);
    });
  });

  group('drape zona KRB', () {
    test('poligon di dalam area menempel pada ketinggian terrain', () {
      final grid = _testGrid(extentMeters: 100000);
      final drape = KrbDrape.build(grid, _collection());

      expect(drape.zones, hasLength(1));
      expect(drape.zones.first.rings, hasLength(1));
      final ring = drape.zones.first.rings.first;
      expect(ring.length, 5 * 3);
      // Semua ketinggian berada di kisaran grid, bukan 0.
      for (var i = 2; i < ring.length; i += 3) {
        expect(ring[i], greaterThanOrEqualTo(500));
      }
    });

    test('poligon yang melewati batas dipotong ke kotak relief', () {
      final grid = _testGrid(extentMeters: 1000);
      final drape = KrbDrape.build(grid, _collection(halfSizeDegrees: 0.5));

      expect(drape.zones, hasLength(1));
      final ring = drape.zones.first.rings.first;
      final half = grid.extentMeters / 2 + 1;
      for (var i = 0; i < ring.length; i += 3) {
        expect(ring[i].abs(), lessThanOrEqualTo(half));
        expect(ring[i + 1].abs(), lessThanOrEqualTo(half));
      }
    });

    test('tanpa data KRB, drape kosong (tidak ada zona karangan)', () {
      expect(KrbDrape.build(_testGrid(), null).isEmpty, isTrue);
      expect(
        KrbDrape.build(
          _testGrid(),
          const HazardZoneCollection(
            volcanoId: 'hobal',
            available: false,
            zones: [],
            totalPolygons: 0,
          ),
        ).isEmpty,
        isTrue,
      );
    });
  });

  group('geometri relief', () {
    test('jumlah vertex dan warna sesuai ukuran grid', () {
      final grid = _testGrid(size: 17);
      final geometry = TerrainGeometryBuilder.build(grid, isDark: false);
      expect(geometry.vertexCount, 17 * 17);
      expect(geometry.colors.length, 17 * 17);
      expect(geometry.modelZ.length, 17 * 17);
      // Puncak tertinggi bernilai z tertinggi di ruang model.
      var maxZ = -1e9;
      for (final z in geometry.modelZ) {
        if (z > maxZ) maxZ = z;
      }
      expect(maxZ, closeTo(grid.maxHeight, 1));
    });
  });

  group('permintaan terrain', () {
    test('kunci cache memperhitungkan mode gelap', () {
      const base = TerrainRequest(
        volcanoId: 'merapi',
        center: LatLng(-7.5, 110.4),
        extent: TerrainExtent.km30,
        quality: TerrainQuality.medium,
        isDark: false,
      );
      expect(base, base.copyWith());
      expect(base == base.copyWith(isDark: true), isFalse);
      expect(base == base.copyWith(extent: TerrainExtent.km60), isFalse);
    });
  });

  group('integrasi data gunung', () {
    test('seluruh koordinat gunung berada di dalam wilayah Indonesia', () {
      expect(VolcanoCoordinatesData.allCoordinates.length, greaterThan(60));
      for (final entry in VolcanoCoordinatesData.allCoordinates.entries) {
        final coordinate = VolcanoCoordinatesData.getCoordinate(entry.key);
        expect(coordinate.latLng.longitude, inInclusiveRange(95, 142),
            reason: entry.key);
        expect(coordinate.latLng.latitude, inInclusiveRange(-11, 6),
            reason: entry.key);
        // Hobal adalah gunung api bawah laut tanpa elevasi puncak tercatat.
        expect(coordinate.elevation, greaterThanOrEqualTo(0), reason: entry.key);
      }
    });

    test('TerrainSampler dapat dibuat dengan sumber tile palsu', () {
      final sampler = TerrainSampler(source: DemTileSource());
      expect(sampler, isA<TerrainSampler>());
    });
  });
}
