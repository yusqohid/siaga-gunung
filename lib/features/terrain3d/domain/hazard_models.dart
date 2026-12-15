import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

/// Tingkat Kawasan Rawan Bencana (KRB) menurut PVMBG.
///
/// Warna mengikuti peta resmi (KRB I kuning, KRB II merah muda, KRB III merah)
/// supaya pengguna yang pernah melihat peta cetak PVMBG langsung mengenalinya.
enum KrbZoneLevel {
  krbI('KRB_I', 1, 'KRB I', Color(0xFFE8C33A)),
  krbII('KRB_II', 2, 'KRB II', Color(0xFFE0629A)),
  krbIII('KRB_III', 3, 'KRB III', Color(0xFFDC3B33));

  final String id;
  final int level;
  final String label;
  final Color baseColor;

  const KrbZoneLevel(this.id, this.level, this.label, this.baseColor);

  static KrbZoneLevel? fromId(String? value) {
    if (value == null) return null;
    for (final zone in KrbZoneLevel.values) {
      if (zone.id == value || zone.label == value) return zone;
    }
    return null;
  }

  /// Warna yang tetap terbaca pada latar terang maupun gelap.
  Color color({required bool isDark}) {
    if (!isDark) return baseColor;
    return Color.lerp(baseColor, Colors.white, 0.18)!;
  }

  String get shortDescription {
    switch (this) {
      case KrbZoneLevel.krbIII:
        return 'Zona paling berbahaya: sering terlanda awan panas, lava, dan gas.';
      case KrbZoneLevel.krbII:
        return 'Berpotensi terlanda awan panas, lontaran batu pijar, dan lahar.';
      case KrbZoneLevel.krbI:
        return 'Berpotensi terlanda aliran lahar atau banjir lahar.';
    }
  }
}

/// Satu ring poligon: batas luar dan kemungkinan lubang di dalamnya.
class KrbRing {
  final List<LatLng> outer;
  final List<List<LatLng>> holes;

  const KrbRing({required this.outer, this.holes = const []});
}

class KrbPolygon {
  /// MultiPolygon menghasilkan lebih dari satu ring.
  final List<KrbRing> rings;
  final String hazard;
  final int? year;
  final String? lcode;

  const KrbPolygon({
    required this.rings,
    required this.hazard,
    this.year,
    this.lcode,
  });

  List<LatLng> get allPoints =>
      rings.expand((ring) => ring.outer).toList(growable: false);
}

class KrbZone {
  final KrbZoneLevel level;
  final int? year;
  final List<KrbPolygon> polygons;

  const KrbZone({
    required this.level,
    required this.polygons,
    this.year,
  });

  /// Deskripsi bahaya unik dari seluruh poligon zona ini (bisa lebih dari satu
  /// karena peta KRB sering dibagi per sektor lereng).
  List<String> get hazards {
    final seen = <String>{};
    for (final polygon in polygons) {
      final text = polygon.hazard.trim();
      if (text.isNotEmpty) seen.add(text);
    }
    return seen.toList(growable: false);
  }
}

class KrbSource {
  final String name;
  final String url;
  final String officialMapUrl;
  final String note;
  final DateTime? builtAt;

  const KrbSource({
    required this.name,
    required this.url,
    required this.officialMapUrl,
    required this.note,
    this.builtAt,
  });

  factory KrbSource.fromJson(Map<String, dynamic> json) {
    return KrbSource(
      name: (json['name'] as String?) ?? 'BIG Satu Peta / PVMBG',
      url: (json['url'] as String?) ?? '',
      officialMapUrl: (json['official_map_url'] as String?) ?? '',
      note: (json['note'] as String?) ?? '',
      builtAt: DateTime.tryParse((json['built_at'] as String?) ?? ''),
    );
  }
}

class HazardZoneCollection {
  final String volcanoId;
  final String? volcanoName;
  final bool available;
  final KrbSource? source;
  final List<KrbZone> zones;
  final int totalPolygons;
  final DateTime? fetchedAt;
  final bool isStale;
  final String? message;

  const HazardZoneCollection({
    required this.volcanoId,
    required this.available,
    required this.zones,
    required this.totalPolygons,
    this.volcanoName,
    this.source,
    this.fetchedAt,
    this.isStale = false,
    this.message,
  });

  bool get hasZones => available && zones.isNotEmpty;

  /// Tahun terbit tertua..terbaru, untuk label kejujuran data di UI.
  String? get yearLabel {
    final years = zones
        .map((zone) => zone.year)
        .whereType<int>()
        .toSet()
        .toList()
      ..sort();
    if (years.isEmpty) return null;
    if (years.length == 1) return '${years.first}';
    return '${years.first}–${years.last}';
  }

  factory HazardZoneCollection.fromJson(Map<String, dynamic> json) {
    final rawZones = (json['zones'] as List<dynamic>? ?? const []);
    final zones = <KrbZone>[];
    for (final rawZone in rawZones) {
      final zoneJson = rawZone as Map<String, dynamic>;
      final level = KrbZoneLevel.fromId(zoneJson['zone'] as String?);
      if (level == null) continue;

      final polygons = <KrbPolygon>[];
      for (final rawPolygon in (zoneJson['polygons'] as List<dynamic>? ?? const [])) {
        final polygonJson = rawPolygon as Map<String, dynamic>;
        final rings = _parseGeometry(polygonJson['geometry'] as Map<String, dynamic>?);
        if (rings.isEmpty) continue;
        polygons.add(
          KrbPolygon(
            rings: rings,
            hazard: (polygonJson['hazard'] as String?) ?? '',
            year: (polygonJson['year'] as num?)?.toInt(),
            lcode: polygonJson['lcode'] as String?,
          ),
        );
      }

      zones.add(
        KrbZone(
          level: level,
          year: (zoneJson['year'] as num?)?.toInt(),
          polygons: polygons,
        ),
      );
    }
    zones.sort((a, b) => b.level.level.compareTo(a.level.level));

    return HazardZoneCollection(
      volcanoId: (json['volcano_id'] as String?) ?? '',
      volcanoName: json['volcano_name'] as String?,
      available: (json['available'] as bool?) ?? zones.isNotEmpty,
      source: json['source'] == null
          ? null
          : KrbSource.fromJson(json['source'] as Map<String, dynamic>),
      zones: zones,
      totalPolygons: (json['total_polygons'] as num?)?.toInt() ??
          zones.fold(0, (sum, zone) => sum + zone.polygons.length),
      fetchedAt: DateTime.tryParse((json['fetched_at'] as String?) ?? ''),
      isStale: (json['is_stale'] as bool?) ?? false,
      message: json['message'] as String?,
    );
  }

  /// GeoJSON Polygon / MultiPolygon → daftar ring yang siap digambar.
  static List<KrbRing> _parseGeometry(Map<String, dynamic>? geometry) {
    if (geometry == null) return const [];
    final type = geometry['type'] as String?;
    final coords = geometry['coordinates'] as List<dynamic>?;
    if (type == null || coords == null) return const [];

    final rings = <KrbRing>[];

    KrbRing? ringFrom(List<dynamic> polygonCoords) {
      if (polygonCoords.isEmpty) return null;
      final outer = _ringFrom(polygonCoords.first);
      if (outer.isEmpty) return null;
      final holes = <List<LatLng>>[];
      for (final rawHole in polygonCoords.skip(1)) {
        final hole = _ringFrom(rawHole);
        if (hole.isNotEmpty) holes.add(hole);
      }
      return KrbRing(outer: outer, holes: holes);
    }

    if (type == 'Polygon') {
      final ring = ringFrom(coords);
      if (ring != null) rings.add(ring);
    } else if (type == 'MultiPolygon') {
      for (final polygon in coords) {
        final ring = ringFrom(polygon as List<dynamic>);
        if (ring != null) rings.add(ring);
      }
    }
    return rings;
  }

  static List<LatLng> _ringFrom(dynamic rawRing) {
    if (rawRing is! List) return const [];
    final points = <LatLng>[];
    for (final rawPoint in rawRing) {
      if (rawPoint is! List || rawPoint.length < 2) continue;
      final lon = (rawPoint[0] as num).toDouble();
      final lat = (rawPoint[1] as num).toDouble();
      points.add(LatLng(lat, lon));
    }
    return points;
  }
}
