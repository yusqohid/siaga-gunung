import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../domain/hazard_models.dart';
import '../domain/terrain_models.dart';

/// Geometri terrain dalam ruang model (meter, x = timur, y = utara, z = atas).
///
/// Warna per-vertex (ramp elevasi + hillshade) dihitung sekali saat build;
/// proyeksi ke layar dilakukan setiap frame oleh [TerrainProjector].
class TerrainGeometry {
  final int size;
  final Float32List modelX;
  final Float32List modelY;
  final Float32List modelZ;
  final Int32List colors;
  final double extentMeters;

  // Buffer yang dipakai ulang antar frame (menghindari alokasi di paint()).
  late final Float32List positions = Float32List(size * size * 2);
  late final Float32List depth = Float32List(size * size);
  late final Uint16List indexScratch = Uint16List((size - 1) * (size - 1) * 6);
  late final Int32List cellBucket = Int32List((size - 1) * (size - 1));
  late final Float32List cellDepth = Float32List((size - 1) * (size - 1));
  late final Int32List bucketCursor = Int32List(depthBucketCount);

  /// Jumlah keranjang kedalaman untuk counting sort (painter's algorithm).
  static const int depthBucketCount = 24;

  int indexCount = 0;

  TerrainGeometry({
    required this.size,
    required this.modelX,
    required this.modelY,
    required this.modelZ,
    required this.colors,
    required this.extentMeters,
  });

  int get vertexCount => size * size;

  Uint16List get indices => Uint16List.view(
        indexScratch.buffer,
        indexScratch.offsetInBytes,
        indexCount,
      );
}

class TerrainGeometryBuilder {
  /// Tinggi air laut untuk pewarnaan.
  static const double _seaLevel = 0.0;

  static TerrainGeometry build(TerrainGrid grid, {required bool isDark}) {
    final size = grid.size;
    final count = size * size;
    final modelX = Float32List(count);
    final modelY = Float32List(count);
    final modelZ = Float32List(count);
    final colors = Int32List(count);

    final half = grid.extentMeters / 2;
    final spacing = grid.extentMeters / (size - 1);

    for (var iy = 0; iy < size; iy++) {
      for (var ix = 0; ix < size; ix++) {
        final index = iy * size + ix;
        modelX[index] = -half + ix * spacing;
        modelY[index] = half - iy * spacing;
        modelZ[index] = grid.heights[index];
      }
    }

    for (var iy = 0; iy < size; iy++) {
      for (var ix = 0; ix < size; ix++) {
        final index = iy * size + ix;
        final height = grid.heights[index];

        // Normal dari selisih tetangga (beda hingga di tepi grid).
        final hLeft = grid.heights[iy * size + math.max(0, ix - 1)];
        final hRight = grid.heights[iy * size + math.min(size - 1, ix + 1)];
        final hTop = grid.heights[math.max(0, iy - 1) * size + ix];
        final hBottom = grid.heights[math.min(size - 1, iy + 1) * size + ix];

        final dzdx = (hRight - hLeft) / (2 * spacing);
        final dzdy = (hBottom - hTop) / (2 * spacing);

        // Normal = (-dz/dx, -dz/dy, 1); arah utara (+) untuk y.
        var nx = -dzdx;
        var ny = dzdy;
        final nz = 1.0;
        final invLen = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz);
        nx *= invLen;
        ny *= invLen;

        // Cahaya dari barat laut (x negatif, y positif) dan atas.
        const lx = -0.52;
        const ly = 0.52;
        const lz = 0.68;
        final diffuse = (nx * lx + ny * ly + nz * invLen * lz).clamp(0.0, 1.0);
        final shade = 0.42 + 0.72 * diffuse;

        colors[index] = _rampColor(height, shade, isDark: isDark);
      }
    }

    return TerrainGeometry(
      size: size,
      modelX: modelX,
      modelY: modelY,
      modelZ: modelZ,
      colors: colors,
      extentMeters: grid.extentMeters,
    );
  }

  /// Ramp warna elevasi ala peta topografi, dikalikan hillshade.
  static int _rampColor(double height, double shade, {required bool isDark}) {
    Color base;
    if (height < _seaLevel) {
      base = const Color(0xFF2C4A5E);
    } else if (height < 150) {
      base = Color.lerp(const Color(0xFF3E6B4C), const Color(0xFF5E8C4A), height / 150)!;
    } else if (height < 600) {
      base = Color.lerp(
        const Color(0xFF5E8C4A),
        const Color(0xFF8CA14E),
        (height - 150) / 450,
      )!;
    } else if (height < 1200) {
      base = Color.lerp(
        const Color(0xFF8CA14E),
        const Color(0xFFB4A159),
        (height - 600) / 600,
      )!;
    } else if (height < 2000) {
      base = Color.lerp(
        const Color(0xFFB4A159),
        const Color(0xFF9C7B57),
        (height - 1200) / 800,
      )!;
    } else if (height < 2800) {
      base = Color.lerp(
        const Color(0xFF9C7B57),
        const Color(0xFF8A7C6E),
        (height - 2000) / 800,
      )!;
    } else if (height < 3300) {
      base = Color.lerp(
        const Color(0xFF8A7C6E),
        const Color(0xFFB4B2AE),
        (height - 2800) / 500,
      )!;
    } else {
      base = Color.lerp(
        const Color(0xFFB4B2AE),
        const Color(0xFFF0F1F3),
        ((height - 3300) / 900).clamp(0.0, 1.0),
      )!;
    }

    var r = base.r * 255.0 * shade;
    var g = base.g * 255.0 * shade;
    var b = base.b * 255.0 * shade;

    if (isDark) {
      // Malam: turunkan kecerahan tetapi jangan sampai kehilangan relief.
      r = r * 0.72 + 12;
      g = g * 0.72 + 12;
      b = b * 0.72 + 14;
    }

    return 0xFF000000 |
        (r.clamp(0, 255).toInt() << 16) |
        (g.clamp(0, 255).toInt() << 8) |
        b.clamp(0, 255).toInt();
  }
}

/// Proyeksi kamera orbit → koordinat layar.
class TerrainProjector {
  final double _cosYaw;
  final double _sinYaw;
  final double _cosPitch;
  final double _sinPitch;
  final double _eyeDistance;
  final double _focal;
  final double _centerX;
  final double _centerY;

  TerrainProjector({
    required TerrainCamera camera,
    required Size viewport,
    required double extentMeters,
  })  : _cosYaw = math.cos(camera.yaw),
        _sinYaw = math.sin(camera.yaw),
        _cosPitch = math.cos(camera.pitch),
        _sinPitch = math.sin(camera.pitch),
        _eyeDistance = extentMeters * 0.95 / camera.zoom,
        _focal = (viewport.height * 0.5) / math.tan(23.0 * math.pi / 180.0),
        _centerX = viewport.width / 2,
        _centerY = viewport.height / 2;

  /// Tulis `[screenX, screenY, depth]` ke [out]; false bila di belakang kamera.
  bool project(double x, double y, double z, Float64List out) {
    final sx = x * _cosYaw + y * _sinYaw;
    final sy = -x * _sinPitch * _sinYaw + y * _sinPitch * _cosYaw + z * _cosPitch;
    final depth = -x * _cosPitch * _sinYaw + y * _cosPitch * _cosYaw - z * _sinPitch + _eyeDistance;

    if (depth <= _eyeDistance * 0.05) return false;

    final scale = _focal / depth;
    out[0] = _centerX + sx * scale;
    out[1] = _centerY - sy * scale;
    out[2] = depth;
    return true;
  }
}

/// Poligon KRB yang sudah "ditempel" ke permukaan terrain.
class KrbDrape {
  final List<KrbDrapeZone> zones;

  const KrbDrape(this.zones);

  bool get isEmpty => zones.isEmpty;

  static KrbDrape build(TerrainGrid grid, HazardZoneCollection? collection) {
    if (collection == null || !collection.hasZones) {
      return const KrbDrape([]);
    }

    final zones = <KrbDrapeZone>[];

    for (final zone in collection.zones) {
      final rings = <Float32List>[];
      for (final polygon in zone.polygons) {
        for (final ring in polygon.rings) {
          if (ring.outer.length < 3) continue;

          // Zona bisa memanjang keluar kotak relief (mis. jalur lahar KRB I).
          // Potong ke batas terrain supaya tidak menggantung di luar relief.
          final clipped = _clipToUnitSquare(ring.outer, grid);
          if (clipped.length < 3) continue;

          final points = Float32List(clipped.length * 3);
          var offset = 0;
          for (final uv in clipped) {
            final point = LatLng(
              grid.northLat - uv[1] * grid.spanLat,
              grid.westLon + uv[0] * grid.spanLon,
            );
            points[offset++] = (uv[0] - 0.5) * grid.extentMeters;
            points[offset++] = (0.5 - uv[1]) * grid.extentMeters;
            points[offset++] = grid.heightAtLatLng(point);
          }
          rings.add(points);
        }
      }
      if (rings.isNotEmpty) {
        zones.add(KrbDrapeZone(level: zone.level, rings: rings));
      }
    }

    // Gambar dari zona luar ke dalam agar KRB III tampil paling atas.
    zones.sort((a, b) => a.level.level.compareTo(b.level.level));
    return KrbDrape(zones);
  }

  /// Sutherland–Hodgman terhadap kotak satuan (u, v ∈ [0, 1]).
  static List<Float64List> _clipToUnitSquare(List<LatLng> ring, TerrainGrid grid) {
    var points = <Float64List>[];
    for (final point in ring) {
      points.add(
        Float64List.fromList([
          (point.longitude - grid.westLon) / grid.spanLon,
          (grid.northLat - point.latitude) / grid.spanLat,
        ]),
      );
    }

    points = _clipEdge(points, axis: 0, limit: 0.0, keepGreater: true);
    points = _clipEdge(points, axis: 0, limit: 1.0, keepGreater: false);
    points = _clipEdge(points, axis: 1, limit: 0.0, keepGreater: true);
    points = _clipEdge(points, axis: 1, limit: 1.0, keepGreater: false);
    return points;
  }

  static List<Float64List> _clipEdge(
    List<Float64List> points, {
    required int axis,
    required double limit,
    required bool keepGreater,
  }) {
    if (points.isEmpty) return points;
    final result = <Float64List>[];

    bool inside(Float64List p) =>
        keepGreater ? p[axis] >= limit : p[axis] <= limit;

    Float64List intersect(Float64List a, Float64List b) {
      final denominator = b[axis] - a[axis];
      final t = denominator == 0 ? 0.0 : (limit - a[axis]) / denominator;
      final other = axis == 0 ? 1 : 0;
      final out = Float64List(2);
      out[axis] = limit;
      out[other] = a[other] + (b[other] - a[other]) * t;
      return out;
    }

    for (var i = 0; i < points.length; i++) {
      final current = points[i];
      final previous = points[(i - 1 + points.length) % points.length];
      final currentInside = inside(current);
      final previousInside = inside(previous);

      if (currentInside) {
        if (!previousInside) result.add(intersect(previous, current));
        result.add(current);
      } else if (previousInside) {
        result.add(intersect(previous, current));
      }
    }
    return result;
  }
}

class KrbDrapeZone {
  final KrbZoneLevel level;
  final List<Float32List> rings;

  const KrbDrapeZone({required this.level, required this.rings});
}
