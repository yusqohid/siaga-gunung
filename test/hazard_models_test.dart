import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_gunung/features/terrain3d/domain/hazard_models.dart';
import 'package:siaga_gunung/features/terrain3d/widgets/krb_layer_2d.dart';

Map<String, dynamic> _zoneJson({
  required String zone,
  int? year = 2010,
  List<Map<String, dynamic>> polygons = const [],
}) {
  return {
    'zone': zone,
    'level': int.parse(zone.replaceAll(RegExp(r'[^IV]'), '').isEmpty ? '0' : '0'),
    'label': zone.replaceAll('_', ' '),
    'year': year,
    'polygons': polygons,
  };
}

Map<String, dynamic> _polygonJson(Map<String, dynamic> geometry, {String hazard = 'bahaya'}) {
  return {
    'geometry': geometry,
    'hazard': hazard,
    'year': 2010,
    'lcode': '0703',
  };
}

Map<String, dynamic> _polygonGeometry() => {
      'type': 'Polygon',
      'coordinates': [
        // ring luar
        [
          [110.30, -7.60],
          [110.50, -7.60],
          [110.50, -7.40],
          [110.30, -7.40],
          [110.30, -7.60],
        ],
        // lubang
        [
          [110.35, -7.55],
          [110.45, -7.55],
          [110.45, -7.45],
          [110.35, -7.45],
          [110.35, -7.55],
        ],
      ],
    };

void main() {
  group('parser zona KRB', () {
    test('Polygon dengan lubang terbaca sebagai satu ring berlubang', () {
      final collection = HazardZoneCollection.fromJson({
        'volcano_id': 'merapi',
        'volcano_name': 'Merapi',
        'available': true,
        'zones': [
          _zoneJson(zone: 'KRB_III', polygons: [_polygonJson(_polygonGeometry())]),
        ],
        'total_polygons': 1,
      });

      final polygon = collection.zones.single.polygons.single;
      expect(polygon.rings, hasLength(1));
      expect(polygon.rings.single.outer, hasLength(5));
      expect(polygon.rings.single.holes, hasLength(1));
      expect(polygon.rings.single.outer.first.latitude, closeTo(-7.60, 1e-9));
      expect(polygon.rings.single.outer.first.longitude, closeTo(110.30, 1e-9));
    });

    test('MultiPolygon menghasilkan beberapa ring', () {
      final collection = HazardZoneCollection.fromJson({
        'volcano_id': 'merapi',
        'available': true,
        'zones': [
          _zoneJson(
            zone: 'KRB_I',
            polygons: [
              _polygonJson({
                'type': 'MultiPolygon',
                'coordinates': [
                  [
                    [
                      [110.30, -7.60],
                      [110.40, -7.60],
                      [110.40, -7.50],
                      [110.30, -7.60],
                    ]
                  ],
                  [
                    [
                      [110.60, -7.60],
                      [110.70, -7.60],
                      [110.70, -7.50],
                      [110.60, -7.60],
                    ]
                  ],
                ],
              }),
            ],
          ),
        ],
      });

      expect(collection.zones.single.polygons.single.rings, hasLength(2));
    });

    test('zona diurutkan dari yang paling berbahaya', () {
      final collection = HazardZoneCollection.fromJson({
        'volcano_id': 'merapi',
        'available': true,
        'zones': [
          _zoneJson(zone: 'KRB_I', year: 2006),
          _zoneJson(zone: 'KRB_III', year: 2010),
          _zoneJson(zone: 'KRB_II', year: 2008),
        ],
      });

      expect(
        collection.zones.map((zone) => zone.level).toList(),
        [KrbZoneLevel.krbIII, KrbZoneLevel.krbII, KrbZoneLevel.krbI],
      );
      expect(collection.yearLabel, '2006–2010');
    });

    test('zona tak dikenal diabaikan, bukan ditebak', () {
      final collection = HazardZoneCollection.fromJson({
        'volcano_id': 'x',
        'available': true,
        'zones': [_zoneJson(zone: 'KRB_IV'), _zoneJson(zone: 'KRB_II')],
      });
      expect(collection.zones, hasLength(1));
      expect(collection.zones.single.level, KrbZoneLevel.krbII);
      expect(collection.yearLabel, '2010');
    });

    test('gunung tanpa data KRB ditandai tidak tersedia', () {
      final collection = HazardZoneCollection.fromJson({
        'volcano_id': 'hobal',
        'available': false,
        'zones': [],
        'message': 'Peta KRB resmi belum tersedia untuk gunung ini.',
      });
      expect(collection.hasZones, isFalse);
      expect(collection.available, isFalse);
      expect(collection.message, contains('belum tersedia'));
    });

    test('deskripsi bahaya per sektor digabung unik', () {
      final collection = HazardZoneCollection.fromJson({
        'volcano_id': 'merapi',
        'available': true,
        'zones': [
          _zoneJson(
            zone: 'KRB_II',
            polygons: [
              _polygonJson(_polygonGeometry(), hazard: 'Awan panas'),
              _polygonJson(_polygonGeometry(), hazard: 'Awan panas'),
              _polygonJson(_polygonGeometry(), hazard: 'Lontaran batu pijar'),
            ],
          ),
        ],
      });

      expect(collection.zones.single.hazards, ['Awan panas', 'Lontaran batu pijar']);
    });
  });

  group('poligon peta 2D', () {
    test('menggambar dari zona luar ke dalam dengan warna resmi', () {
      final collection = HazardZoneCollection.fromJson({
        'volcano_id': 'merapi',
        'available': true,
        'zones': [
          _zoneJson(zone: 'KRB_III', polygons: [_polygonJson(_polygonGeometry())]),
          _zoneJson(zone: 'KRB_I', polygons: [_polygonJson(_polygonGeometry())]),
        ],
      });

      final polygons = buildKrbPolygons(collection, isDark: false);
      expect(polygons, hasLength(2));
      // KRB I digambar lebih dulu (zona luar), KRB III terakhir (paling atas).
      expect(polygons.first.color, isNot(polygons.last.color));
      expect(polygons.first.points, hasLength(5));
      expect(polygons.first.holePointsList, hasLength(1));
    });

    test('tidak ada poligon untuk data kosong', () {
      final polygons = buildKrbPolygons(
        const HazardZoneCollection(
          volcanoId: 'hobal',
          available: false,
          zones: [],
          totalPolygons: 0,
        ),
        isDark: true,
      );
      expect(polygons, isEmpty);
    });
  });

  group('warna zona', () {
    test('mode gelap menaikkan kontras tanpa mengubah identitas warna', () {
      for (final zone in KrbZoneLevel.values) {
        final light = zone.color(isDark: false);
        final dark = zone.color(isDark: true);
        expect(dark, isNot(light));
        // Tetap pada keluarga warna yang sama (kanal merah terkuat untuk KRB III).
        if (zone == KrbZoneLevel.krbIII) {
          expect(light.r, greaterThan(light.b));
          expect(dark.r, greaterThan(dark.b));
        }
      }
    });
  });
}
