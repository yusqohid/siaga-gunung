import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/terrain_mesh_builder.dart';
import '../domain/terrain_models.dart';

/// Pelukis relief 3D: satu panggilan `drawVertices` untuk seluruh mesh,
/// lalu poligon KRB ditempel di atasnya.
class TerrainPainter extends CustomPainter {
  final TerrainGeometry geometry;
  final TerrainCamera camera;
  final KrbDrape drape;
  final bool showKrb;
  final bool isDark;

  /// Langkah sampling sel; `2` = setengah jumlah segitiga (dipakai saat gestur).
  final int stride;

  TerrainPainter({
    required this.geometry,
    required this.camera,
    required this.drape,
    required this.isDark,
    this.showKrb = true,
    this.stride = 1,
  });

  final Float64List _scratch = Float64List(3);

  @override
  void paint(Canvas canvas, Size size) {
    _paintBackground(canvas, size);

    final projector = TerrainProjector(
      camera: camera,
      viewport: size,
      extentMeters: geometry.extentMeters,
    );

    if (!_projectVertices(projector)) {
      return;
    }
    _buildIndices();

    if (geometry.indexCount == 0) return;

    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      geometry.positions,
      colors: geometry.colors,
      indices: geometry.indices,
    );

    final paint = Paint()..isAntiAlias = false;
    canvas.drawVertices(vertices, BlendMode.srcOver, paint);
    vertices.dispose();

    if (showKrb && !drape.isEmpty) {
      _paintDrape(canvas, projector);
    }
  }

  void _paintBackground(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final colors = isDark
        ? const [Color(0xFF11161C), Color(0xFF20272E)]
        : const [Color(0xFFDDE6EA), Color(0xFFF4F6F4)];
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect),
    );
  }

  bool _projectVertices(TerrainProjector projector) {
    final count = geometry.vertexCount;
    final positions = geometry.positions;
    final depth = geometry.depth;
    final exaggeration = camera.exaggeration;

    var anyValid = false;
    for (var i = 0; i < count; i++) {
      final ok = projector.project(
        geometry.modelX[i],
        geometry.modelY[i],
        geometry.modelZ[i] * exaggeration,
        _scratch,
      );
      if (ok) {
        positions[i * 2] = _scratch[0];
        positions[i * 2 + 1] = _scratch[1];
        depth[i] = _scratch[2];
        anyValid = true;
      } else {
        positions[i * 2] = 0;
        positions[i * 2 + 1] = 0;
        depth[i] = double.infinity;
      }
    }
    return anyValid;
  }

  /// Susun index segitiga dari sel terjauh ke terdekat (counting sort).
  void _buildIndices() {
    final n = geometry.size;
    final depth = geometry.depth;
    final cellDepth = geometry.cellDepth;
    final cellBucket = geometry.cellBucket;

    var minDepth = double.infinity;
    var maxDepth = 0.0;

    for (var iy = 0; iy < n - 1; iy += stride) {
      final rowBase = iy * n;
      for (var ix = 0; ix < n - 1; ix += stride) {
        final cell = iy * (n - 1) + ix;
        final d00 = depth[rowBase + ix];
        final d10 = depth[rowBase + ix + 1];
        final d01 = depth[rowBase + n + ix];
        final d11 = depth[rowBase + n + ix + 1];

        if (d00.isInfinite || d10.isInfinite || d01.isInfinite || d11.isInfinite) {
          cellDepth[cell] = -1;
          continue;
        }

        final avg = (d00 + d10 + d01 + d11) * 0.25;
        cellDepth[cell] = avg;
        if (avg < minDepth) minDepth = avg;
        if (avg > maxDepth) maxDepth = avg;
      }
    }

    if (maxDepth <= minDepth) {
      geometry.indexCount = 0;
      return;
    }

    const buckets = TerrainGeometry.depthBucketCount;
    final span = maxDepth - minDepth;
    final counts = geometry.bucketCursor;
    for (var b = 0; b < buckets; b++) {
      counts[b] = 0;
    }

    for (var iy = 0; iy < n - 1; iy += stride) {
      for (var ix = 0; ix < n - 1; ix += stride) {
        final cell = iy * (n - 1) + ix;
        final d = cellDepth[cell];
        if (d < 0) {
          cellBucket[cell] = -1;
          continue;
        }
        final bucket = (((d - minDepth) / span) * (buckets - 1)).floor().clamp(0, buckets - 1);
        cellBucket[cell] = bucket;
        counts[bucket]++;
      }
    }

    // Emit dari bucket terjauh (indeks besar) ke terdekat.
    // `counts` dalam satuan sel, `starts` harus dalam satuan indeks (6 per sel).
    final starts = Int32List(buckets);
    var cursor = 0;
    for (var b = buckets - 1; b >= 0; b--) {
      starts[b] = cursor;
      cursor += counts[b] * 6;
    }

    final indices = geometry.indexScratch;
    final inFront = Int32List(buckets);

    for (var iy = 0; iy < n - 1; iy += stride) {
      final rowBase = iy * n;
      for (var ix = 0; ix < n - 1; ix += stride) {
        final cell = iy * (n - 1) + ix;
        final bucket = cellBucket[cell];
        if (bucket < 0) continue;

        final v00 = rowBase + ix;
        final v10 = v00 + 1;
        final v01 = v00 + n;
        final v11 = v01 + 1;

        var write = starts[bucket] + inFront[bucket];
        inFront[bucket] += 6;

        indices[write++] = v00;
        indices[write++] = v01;
        indices[write++] = v10;
        indices[write++] = v10;
        indices[write++] = v01;
        indices[write++] = v11;
      }
    }

    var total = 0;
    for (var b = 0; b < buckets; b++) {
      total += inFront[b];
    }
    geometry.indexCount = total > indices.length ? indices.length - (indices.length % 3) : total;
  }

  void _paintDrape(Canvas canvas, TerrainProjector projector) {
    final exaggeration = camera.exaggeration;
    // Sedikit di atas permukaan agar tidak z-fighting dengan relief.
    final lift = geometry.extentMeters * 0.0015;
    final path = Path();
    final scratch = Float64List(3);

    for (final zone in drape.zones) {
      final color = zone.level.color(isDark: isDark);
      final fill = Paint()
        ..style = PaintingStyle.fill
        ..isAntiAlias = true
        ..color = color.withValues(alpha: isDark ? 0.30 : 0.26);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..isAntiAlias = true
        ..color = color.withValues(alpha: 0.95);

      for (final ring in zone.rings) {
        path.reset();
        var started = false;
        for (var i = 0; i < ring.length; i += 3) {
          final ok = projector.project(
            ring[i],
            ring[i + 1],
            ring[i + 2] * exaggeration + lift,
            scratch,
          );
          if (!ok) {
            started = false;
            continue;
          }
          if (!started) {
            path.moveTo(scratch[0], scratch[1]);
            started = true;
          } else {
            path.lineTo(scratch[0], scratch[1]);
          }
        }
        if (!started) continue;
        path.close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, stroke);
      }
    }
  }

  @override
  bool shouldRepaint(covariant TerrainPainter oldDelegate) {
    return oldDelegate.geometry != geometry ||
        oldDelegate.drape != drape ||
        oldDelegate.showKrb != showKrb ||
        oldDelegate.stride != stride ||
        oldDelegate.isDark != isDark ||
        oldDelegate.camera.yaw != camera.yaw ||
        oldDelegate.camera.pitch != camera.pitch ||
        oldDelegate.camera.zoom != camera.zoom ||
        oldDelegate.camera.exaggeration != camera.exaggeration;
  }
}
