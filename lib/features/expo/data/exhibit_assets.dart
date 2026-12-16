import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:latlong2/latlong.dart';

import '../../map/data/volcano_coordinates.dart';
import '../../terrain3d/data/terrain_mesh_builder.dart';
import '../../terrain3d/domain/hazard_models.dart';
import '../../terrain3d/domain/terrain_models.dart';
import '../../volcano/data/models/volcano_model.dart';
import 'exhibit_config.dart';
import 'exhibit_models.dart';

/// Satu gunung panggung: metadata + grid elevasi + poligon KRB (semua lokal).
class ExpoStageAsset {
  final StageVolcano volcano;
  final TerrainGrid grid;
  final HazardZoneCollection krb;

  const ExpoStageAsset({
    required this.volcano,
    required this.grid,
    required this.krb,
  });
}

/// Bundel aset offline mode pameran. Dibaca sekali lalu di-cache di memori.
class ExpoBundle {
  final DateTime builtAt;
  final List<SnapshotVolcano> snapshot;
  final Map<String, ExpoStageAsset> stages;

  const ExpoBundle({
    required this.builtAt,
    required this.snapshot,
    required this.stages,
  });

  List<ExpoStageAsset> get stageList => [
    for (final id in ExhibitConfig.stageVolcanoIds)
      if (stages[id] != null) stages[id]!,
  ];

  int countLevel(String code) =>
      snapshot.where((v) => v.levelCode == code).length;

  /// Gunung dengan status tertinggi (untuk ticker di layar tarik perhatian).
  List<SnapshotVolcano> topLevels({int limit = 3}) {
    final sorted = [...snapshot]
      ..sort((a, b) {
        final la = a.level?.sortOrder ?? 9;
        final lb = b.level?.sortOrder ?? 9;
        if (la != lb) return la.compareTo(lb);
        return a.name.compareTo(b.name);
      });
    return sorted.take(limit).toList(growable: false);
  }
}

class _TerrainMeta {
  final int size;
  final double northLat;
  final double westLon;
  final double spanLat;
  final double spanLon;
  final double centerLat;
  final double centerLon;
  final double extentMeters;

  const _TerrainMeta({
    required this.size,
    required this.northLat,
    required this.westLon,
    required this.spanLat,
    required this.spanLon,
    required this.centerLat,
    required this.centerLon,
    required this.extentMeters,
  });
}

/// Muat seluruh bundel pameran dari `assets/exhibit/`.
Future<ExpoBundle> loadExpoBundle() async {
  final manifest = await _readJson('assets/exhibit/manifest.json');
  final volcanoJson = await _readJson('assets/exhibit/volcanoes.json');

  final snapshot = <SnapshotVolcano>[];
  for (final raw in (volcanoJson['volcanoes'] as List<dynamic>? ?? const [])) {
    final item = raw as Map<String, dynamic>;
    snapshot.add(
      SnapshotVolcano(
        id: (item['id'] as String?) ?? '',
        name: (item['name'] as String?) ?? '-',
        levelCode: item['activity_level'] as String?,
        levelLabel: item['level_label'] as String?,
        location: item['location'] as String?,
      ),
    );
  }

  final byId = {for (final v in snapshot) v.id: v};
  final stages = <String, ExpoStageAsset>{};

  for (final id in ExhibitConfig.stageVolcanoIds) {
    final metaJson = await _readJson('assets/exhibit/terrain/$id.json');
    final meta = _TerrainMeta(
      size: (metaJson['size'] as num).toInt(),
      northLat: (metaJson['northLat'] as num).toDouble(),
      westLon: (metaJson['westLon'] as num).toDouble(),
      spanLat: (metaJson['spanLat'] as num).toDouble(),
      spanLon: (metaJson['spanLon'] as num).toDouble(),
      centerLat: (metaJson['centerLat'] as num).toDouble(),
      centerLon: (metaJson['centerLon'] as num).toDouble(),
      extentMeters: (metaJson['extentMeters'] as num).toDouble(),
    );
    final heights = await _readFloat32('assets/exhibit/terrain/$id.bin');
    if (heights.length != meta.size * meta.size) {
      throw StateError('Grid terrain $id tidak sesuai ukuran.');
    }

    final center = LatLng(meta.centerLat, meta.centerLon);
    final grid = TerrainGrid(
      size: meta.size,
      northLat: meta.northLat,
      westLon: meta.westLon,
      spanLat: meta.spanLat,
      spanLon: meta.spanLon,
      heights: heights,
      center: center,
      extentMeters: meta.extentMeters,
    );

    final krbJson = await _readJson('assets/exhibit/krb/$id.json');
    final krb = HazardZoneCollection.fromJson(krbJson);

    final snap = byId[id];
    final coordinate = VolcanoCoordinatesData.getCoordinate(
      snap?.name ?? metaJson['name'] as String? ?? id,
      location: snap?.location,
    );

    ActivityLevel? level;
    try {
      level = ActivityLevel.fromString(snap?.levelCode);
    } catch (_) {
      level = null;
    }

    stages[id] = ExpoStageAsset(
      volcano: StageVolcano(
        id: id,
        name: snap?.name ?? coordinate.name,
        location: snap?.location ?? coordinate.province,
        province: coordinate.province,
        elevationMeters: coordinate.elevation,
        center: coordinate.latLng,
        realLevel: level,
      ),
      grid: grid,
      krb: krb,
    );
  }

  final builtAt =
      DateTime.tryParse((manifest['built_at'] as String?) ?? '') ??
      DateTime.fromMillisecondsSinceEpoch(0);

  return ExpoBundle(builtAt: builtAt, snapshot: snapshot, stages: stages);
}

Future<Map<String, dynamic>> _readJson(String path) async {
  final text = await rootBundle.loadString(path);
  return jsonDecode(text) as Map<String, dynamic>;
}

Future<Float32List> _readFloat32(String path) async {
  final data = await rootBundle.load(path);
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final view = ByteData.sublistView(bytes);
  final count = bytes.lengthInBytes ~/ 4;
  final out = Float32List(count);
  for (var i = 0; i < count; i++) {
    out[i] = view.getFloat32(i * 4, Endian.little);
  }
  return out;
}

// ---------------------------------------------------------------------------
// Bentuk terrain panggung: puncak membesar + menghangat sesuai level
// ---------------------------------------------------------------------------

/// Grid baru dengan "bengkak" di puncak sebesar [heat] (0..1) dan warna lebih
/// panas di sekitar kawah. Dipakai saat level naik (I → II → III → IV).
class ExpoTerrainShape {
  final TerrainGeometry geometry;
  final KrbDrape drape;

  const ExpoTerrainShape({required this.geometry, required this.drape});
}

/// Indeks puncak (elevasi tertinggi) pada grid.
int _summitIndex(TerrainGrid grid) {
  var best = 0;
  var bestHeight = double.negativeInfinity;
  for (var i = 0; i < grid.heights.length; i++) {
    if (grid.heights[i] > bestHeight) {
      bestHeight = grid.heights[i];
      best = i;
    }
  }
  return best;
}

TerrainGrid bulgeExpoGrid(TerrainGrid base, double heat) {
  if (heat <= 0) return base;
  final size = base.size;
  final relief = math.max(1.0, base.maxHeight - base.minHeight);
  final bulgeMeters = heat * 0.11 * relief;
  final sigma = base.extentMeters * 0.16;
  final twoSigmaSq = 2 * sigma * sigma;
  final spacing = base.extentMeters / (size - 1);

  final summit = _summitIndex(base);
  final sx = summit % size;
  final sy = summit ~/ size;

  final heights = Float32List(base.heights.length);
  for (var iy = 0; iy < size; iy++) {
    for (var ix = 0; ix < size; ix++) {
      final dx = (ix - sx) * spacing;
      final dy = (iy - sy) * spacing;
      final w = math.exp(-(dx * dx + dy * dy) / twoSigmaSq);
      final index = iy * size + ix;
      heights[index] = base.heights[index] + bulgeMeters * w;
    }
  }

  return TerrainGrid(
    size: base.size,
    northLat: base.northLat,
    westLon: base.westLon,
    spanLat: base.spanLat,
    spanLon: base.spanLon,
    heights: heights,
    center: base.center,
    extentMeters: base.extentMeters,
  );
}

/// Bangun geometri + drape KRB untuk satu tingkat panas (0 = Level I, 1 = IV).
ExpoTerrainShape buildExpoTerrainShape(
  ExpoStageAsset asset, {
  required bool isDark,
  required double heat,
}) {
  final grid = bulgeExpoGrid(asset.grid, heat);
  final geometry = TerrainGeometryBuilder.build(grid, isDark: isDark);

  if (heat > 0) {
    final size = grid.size;
    final summit = _summitIndex(asset.grid);
    final sx = summit % size;
    final sy = summit ~/ size;
    final spacing = grid.extentMeters / (size - 1);
    final sigma = grid.extentMeters * 0.24;
    final twoSigmaSq = 2 * sigma * sigma;

    const hot = Color(0xFFFF7A2A);
    for (var iy = 0; iy < size; iy++) {
      for (var ix = 0; ix < size; ix++) {
        final dx = (ix - sx) * spacing;
        final dy = (iy - sy) * spacing;
        final w = math.exp(-(dx * dx + dy * dy) / twoSigmaSq) * heat * 0.85;
        if (w < 0.02) continue;
        final index = iy * size + ix;
        final base = Color(geometry.colors[index]);
        final tinted = Color.lerp(base, hot, w.clamp(0.0, 1.0))!;
        geometry.colors[index] =
            0xFF000000 |
            ((tinted.r * 255).round() << 16) |
            ((tinted.g * 255).round() << 8) |
            (tinted.b * 255).round();
      }
    }
  }

  final drape = KrbDrape.build(grid, asset.krb);
  return ExpoTerrainShape(geometry: geometry, drape: drape);
}
