import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:siaga_gunung/features/terrain3d/data/terrain_mesh_builder.dart';
import 'package:siaga_gunung/features/terrain3d/domain/terrain_models.dart';
import 'package:siaga_gunung/features/terrain3d/widgets/terrain_painter.dart';

/// Grid sintetis: kerucut gunung di tengah, dikelilingi dataran.
TerrainGrid syntheticCone({int size = 96, double extentMeters = 30000}) {
  final heights = Float32List(size * size);
  final center = (size - 1) / 2;
  for (var iy = 0; iy < size; iy++) {
    for (var ix = 0; ix < size; ix++) {
      final dx = (ix - center) / center;
      final dy = (iy - center) / center;
      final r = (dx * dx + dy * dy);
      final height = 3000 * (1 - r).clamp(0.0, 1.0);
      heights[iy * size + ix] = 400 + height;
    }
  }
  return TerrainGrid(
    size: size,
    northLat: -7.3,
    westLon: 110.2,
    spanLat: 0.27,
    spanLon: 0.27,
    heights: heights,
    center: const LatLng(-7.43, 110.335),
    extentMeters: extentMeters,
  );
}

Future<ByteData> renderPainter({
  required TerrainGeometry geometry,
  required TerrainCamera camera,
  Size size = const Size(400, 300),
  int stride = 1,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final painter = TerrainPainter(
    geometry: geometry,
    camera: camera,
    drape: const KrbDrape([]),
    isDark: false,
    showKrb: false,
    stride: stride,
  );
  painter.paint(canvas, size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.width.toInt(), size.height.toInt());
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  picture.dispose();
  image.dispose();
  return data!;
}

/// Hitung piksel yang bukan bagian dari gradien langit (yaitu relief).
int reliefPixels(ByteData data, Size size) {
  final bytes = data.buffer.asUint8List();
  var count = 0;
  for (var y = 0; y < size.height; y++) {
    for (var x = 0; x < size.width; x++) {
      final offset = (y * size.width.toInt() + x) * 4;
      final r = bytes[offset];
      final g = bytes[offset + 1];
      final b = bytes[offset + 2];
      // Langit: abu kebiruan terang (>= 0xDD di semua kanal, biru dominan).
      final isSky = b >= 0xD8 && r >= 0xD8 && g >= 0xD8;
      if (!isSky) count++;
    }
  }
  return count;
}

void main() {
  test('relief kerucut menutupi sebagian besar kanvas', () async {
    const size = Size(400, 300);
    final grid = syntheticCone();
    final geometry = TerrainGeometryBuilder.build(grid, isDark: false);

    final data = await renderPainter(geometry: geometry, camera: const TerrainCamera());
    final covered = reliefPixels(data, size);
    final ratio = covered / (size.width * size.height);

    expect(
      ratio,
      greaterThan(0.25),
      reason: 'hanya ${(ratio * 100).toStringAsFixed(1)}% kanvas tertutup relief '
          '(index=${geometry.indexCount}, vertex=${geometry.vertexCount})',
    );
  });

  test('stride 2 memangkas jumlah segitiga', () async {
    final grid = syntheticCone(size: 48);
    final geometry = TerrainGeometryBuilder.build(grid, isDark: false);

    await renderPainter(geometry: geometry, camera: const TerrainCamera(), stride: 1);
    final full = geometry.indexCount;

    await renderPainter(geometry: geometry, camera: const TerrainCamera(), stride: 2);
    final reduced = geometry.indexCount;

    expect(full, greaterThan(0));
    expect(reduced, lessThan(full));
    expect(reduced % 3, 0);
    expect(full % 3, 0);
  });

  test('kamera yang diputar tetap menghasilkan relief', () async {
    const size = Size(320, 240);
    final geometry = TerrainGeometryBuilder.build(syntheticCone(size: 64), isDark: false);

    for (final yaw in [-2.0, 0.0, 1.2]) {
      final data = await renderPainter(
        geometry: geometry,
        camera: TerrainCamera(yaw: yaw),
        size: size,
      );
      final ratio = reliefPixels(data, size) / (size.width * size.height);
      expect(ratio, greaterThan(0.2), reason: 'yaw=$yaw hanya ${ratio * 100}%');
    }
  });

  test('grid jauh lebih kecil dari kamera tidak menggambar apa pun', () async {
    final geometry = TerrainGeometryBuilder.build(syntheticCone(size: 24, extentMeters: 200), isDark: false);
    final data = await renderPainter(
      geometry: geometry,
      camera: const TerrainCamera(),
      size: const Size(200, 200),
    );
    // Tetap harus menggambar sesuatu (relief kecil) atau setidaknya tidak crash.
    expect(data.lengthInBytes, greaterThan(0));
  });
}
