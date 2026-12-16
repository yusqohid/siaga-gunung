import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_gunung/core/theme/app_theme.dart';
import 'package:siaga_gunung/features/terrain3d/data/terrain_mesh_builder.dart';
import 'package:siaga_gunung/features/terrain3d/domain/hazard_models.dart';
import 'package:siaga_gunung/features/terrain3d/domain/terrain_models.dart';
import 'package:siaga_gunung/features/terrain3d/providers/hazard_providers.dart';
import 'package:siaga_gunung/features/terrain3d/providers/terrain_providers.dart';
import 'package:siaga_gunung/features/terrain3d/screens/volcano_3d_screen.dart';
import 'package:siaga_gunung/features/volcano/data/models/volcano_model.dart';
import 'package:siaga_gunung/features/volcano/data/repositories/volcano_repository.dart';
import 'package:siaga_gunung/features/volcano/providers/volcano_providers.dart';

class _FakeRepository extends VolcanoRepository {
  final bool fail;

  _FakeRepository({this.fail = false});

  @override
  Future<VolcanoListResponse> getVolcanoList({
    ActivityLevel? level,
    String? search,
    bool forceRefresh = false,
  }) async {
    if (fail) throw Exception('jaringan gagal');
    return VolcanoListResponse(
      volcanoes: [
        VolcanoSummary(
          id: 'merapi',
          name: 'Merapi',
          activityLevel: ActivityLevel.levelIII,
          levelLabel: 'Siaga',
          location: 'DIY/Jateng',
          fetchedAt: DateTime.now(),
        ),
      ],
      totalCount: 1,
      byLevel: const {'IV': 0, 'III': 1, 'II': 0, 'I': 0},
      fetchedAt: DateTime.now(),
      isStale: false,
      sourceDisclaimer: 'uji',
    );
  }
}

TerrainGeometry _geometry() {
  const size = 12;
  final heights = Float32List(size * size);
  for (var iy = 0; iy < size; iy++) {
    for (var ix = 0; ix < size; ix++) {
      heights[iy * size + ix] = 400 + iy * 50.0;
    }
  }
  final grid = TerrainGrid(
    size: size,
    northLat: -7.4,
    westLon: 110.3,
    spanLat: 0.25,
    spanLon: 0.25,
    heights: heights,
    center: const LatLng(-7.54, 110.44),
    extentMeters: 30000,
  );
  return TerrainGeometryBuilder.build(grid, isDark: false);
}

HazardZoneCollection _withZones() => HazardZoneCollection(
      volcanoId: 'merapi',
      volcanoName: 'Merapi',
      available: true,
      totalPolygons: 1,
      zones: [
        KrbZone(
          level: KrbZoneLevel.krbIII,
          year: 2010,
          polygons: const [
            KrbPolygon(
              rings: [
                KrbRing(
                  outer: [
                    LatLng(-7.60, 110.36),
                    LatLng(-7.60, 110.50),
                    LatLng(-7.45, 110.50),
                    LatLng(-7.45, 110.36),
                  ],
                ),
              ],
              hazard: 'Sering terlanda awan panas dan guguran batu pijar.',
              year: 2010,
            ),
          ],
        ),
      ],
    );

Widget _app({
  required String volcanoId,
  required List<Override> overrides,
  bool listFails = false,
}) {
  return ProviderScope(
    overrides: [
      volcanoListProvider.overrideWith(
        (ref) => VolcanoListNotifier(_FakeRepository(fail: listFails)),
      ),
      ...overrides,
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: Volcano3DScreen(volcanoId: volcanoId),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('menampilkan state memuat saat relief belum siap', (tester) async {
    final completer = Completer<TerrainGeometry>();
    final gridCompleter = Completer<TerrainGrid>();
    await tester.pumpWidget(_app(
      volcanoId: 'merapi',
      overrides: [
        terrainGeometryProvider.overrideWith((ref, request) => completer.future),
        terrainGridProvider.overrideWith((ref, request) => gridCompleter.future),
        hazardZonesProvider.overrideWith((ref, id) async => _withZones()),
      ],
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('elevasi'), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    completer.complete(_geometry());
    gridCompleter.complete(_geometryGrid());
    await tester.pumpAndSettle();
  });

  testWidgets('error relief menampilkan tombol coba lagi', (tester) async {
    await tester.pumpWidget(_app(
      volcanoId: 'merapi',
      overrides: [
        terrainGeometryProvider.overrideWith(
          (ref, request) => Future.error(Exception('gagal unduh tile')),
        ),
        terrainGridProvider.overrideWith((ref, request) => Future.error(Exception('x'))),
        hazardZonesProvider.overrideWith((ref, id) async => _withZones()),
      ],
    ));
    await tester.pumpAndSettle();

    expect(find.text('Gagal Memuat Relief'), findsOneWidget);
    expect(find.textContaining('COBA'), findsWidgets);
  });

  testWidgets('relief siap menampilkan kontrol dan info zona KRB', (tester) async {
    await tester.pumpWidget(_app(
      volcanoId: 'merapi',
      overrides: [
        terrainGeometryProvider.overrideWith((ref, request) async => _geometry()),
        terrainGridProvider.overrideWith((ref, request) async => _geometryGrid()),
        hazardZonesProvider.overrideWith((ref, id) async => _withZones()),
      ],
    ));
    await tester.pumpAndSettle();

    expect(find.text('Merapi'), findsWidgets);
    expect(find.text('12 km'), findsOneWidget);
    expect(find.text('30 km'), findsOneWidget);
    expect(find.text('Tinggi'), findsOneWidget);
    expect(find.text('Zona KRB di relief'), findsOneWidget);
    expect(find.text('INFO ZONA'), findsOneWidget);
    expect(find.textContaining('KRB: BIG Satu Peta'), findsWidgets);
  });

  testWidgets('gunung tanpa data KRB menjelaskan apa adanya', (tester) async {
    await tester.pumpWidget(_app(
      volcanoId: 'merapi',
      overrides: [
        terrainGeometryProvider.overrideWith((ref, request) async => _geometry()),
        terrainGridProvider.overrideWith((ref, request) async => _geometryGrid()),
        hazardZonesProvider.overrideWith(
          (ref, id) async => const HazardZoneCollection(
            volcanoId: 'merapi',
            available: false,
            zones: [],
            totalPolygons: 0,
            message: 'Peta KRB resmi belum tersedia untuk gunung ini.',
          ),
        ),
      ],
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('belum tersedia'), findsWidgets);
    expect(find.text('INFO ZONA'), findsNothing);
  });

  testWidgets('id gunung tak dikenal tidak membuat layar kosong', (tester) async {
    await tester.pumpWidget(_app(
      volcanoId: 'gunung-entah',
      overrides: [
        terrainGeometryProvider.overrideWith((ref, request) async => _geometry()),
        terrainGridProvider.overrideWith((ref, request) async => _geometryGrid()),
        hazardZonesProvider.overrideWith((ref, id) async => _withZones()),
      ],
    ));
    await tester.pumpAndSettle();

    expect(find.text('Gunung Tidak Ditemukan'), findsOneWidget);
  });

  testWidgets('daftar gunung gagal dimuat menampilkan error, bukan layar putih',
      (tester) async {
    await tester.pumpWidget(_app(
      volcanoId: 'merapi',
      listFails: true,
      overrides: [
        terrainGeometryProvider.overrideWith((ref, request) async => _geometry()),
        terrainGridProvider.overrideWith((ref, request) async => _geometryGrid()),
        hazardZonesProvider.overrideWith((ref, id) async => _withZones()),
      ],
    ));
    await tester.pumpAndSettle();

    expect(find.text('Gagal Memuat Data Gunung'), findsOneWidget);
  });
}

TerrainGrid _geometryGrid() {
  const size = 12;
  final heights = Float32List(size * size);
  for (var iy = 0; iy < size; iy++) {
    for (var ix = 0; ix < size; ix++) {
      heights[iy * size + ix] = 400 + iy * 50.0;
    }
  }
  return TerrainGrid(
    size: size,
    northLat: -7.4,
    westLon: 110.3,
    spanLat: 0.25,
    spanLon: 0.25,
    heights: heights,
    center: const LatLng(-7.54, 110.44),
    extentMeters: 30000,
  );
}
