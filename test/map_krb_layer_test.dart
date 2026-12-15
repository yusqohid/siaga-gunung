import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_gunung/core/theme/app_theme.dart';
import 'package:siaga_gunung/features/map/screens/volcano_map_screen.dart';
import 'package:siaga_gunung/features/terrain3d/domain/hazard_models.dart';
import 'package:siaga_gunung/features/terrain3d/providers/hazard_providers.dart';
import 'package:siaga_gunung/features/volcano/data/models/volcano_model.dart';
import 'package:siaga_gunung/features/volcano/data/repositories/volcano_repository.dart';
import 'package:siaga_gunung/features/volcano/providers/volcano_providers.dart';

class _FakeRepository extends VolcanoRepository {
  @override
  Future<VolcanoListResponse> getVolcanoList({
    ActivityLevel? level,
    String? search,
    bool forceRefresh = false,
  }) async {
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

HazardZoneCollection _zones() => HazardZoneCollection(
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

Widget _app({required List<Override> overrides}) {
  return ProviderScope(
    overrides: [
      volcanoListProvider.overrideWith((ref) => VolcanoListNotifier(_FakeRepository())),
      ...overrides,
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: const VolcanoMapScreen(),
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('peta 2D menampilkan poligon KRB setelah gunung dipilih',
      (tester) async {
    await tester.pumpWidget(_app(overrides: [
      hazardZonesProvider.overrideWith((ref, id) async => _zones()),
    ]));
    await tester.pumpAndSettle();

    // Layer KRB belum muncul sebelum ada gunung terpilih.
    expect(find.byType(PolygonLayer), findsNothing);

    // Ketuk penanda gunung (marker menampilkan kode level).
    await tester.tap(find.text('III').first);
    await tester.pumpAndSettle();

    expect(find.byType(PolygonLayer), findsOneWidget);
    // Legenda menyebut sumber dan tahun terbit.
    expect(find.textContaining('Zona KRB terbit 2010'), findsOneWidget);
  });

  testWidgets('gunung tanpa KRB menampilkan pesan, bukan legenda',
      (tester) async {
    await tester.pumpWidget(_app(overrides: [
      hazardZonesProvider.overrideWith(
        (ref, id) async => const HazardZoneCollection(
          volcanoId: 'merapi',
          available: false,
          zones: [],
          totalPolygons: 0,
          message: 'Peta KRB resmi belum tersedia untuk gunung ini.',
        ),
      ),
    ]));
    await tester.pumpAndSettle();

    await tester.tap(find.text('III').first);
    await tester.pumpAndSettle();

    expect(find.byType(PolygonLayer), findsNothing);
    expect(find.textContaining('belum tersedia'), findsOneWidget);
  });

  testWidgets('preferensi layer tersimpan di provider, bukan state lokal',
      (tester) async {
    final container = ProviderContainer(overrides: [
      volcanoListProvider.overrideWith((ref) => VolcanoListNotifier(_FakeRepository())),
      hazardZonesProvider.overrideWith((ref, id) async => _zones()),
    ]);
    addTearDown(container.dispose);

    expect(container.read(krbLayerVisibleProvider), isTrue);
    expect(container.read(recommendationRadiusVisibleProvider), isTrue);

    container.read(krbLayerVisibleProvider.notifier).state = false;
    container.read(recommendationRadiusVisibleProvider.notifier).state = false;

    expect(container.read(krbLayerVisibleProvider), isFalse);
    expect(container.read(recommendationRadiusVisibleProvider), isFalse);
  });
}
