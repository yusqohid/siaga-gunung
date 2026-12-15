import 'dart:typed_data';

import 'package:latlong2/latlong.dart';

/// Kualitas grid terrain (jumlah sampel per sisi).
///
/// Semakin tinggi, semakin halus relief tetapi semakin berat di GPU/CPU.
enum TerrainQuality {
  low(88, 'Rendah'),
  medium(112, 'Sedang'),
  high(176, 'Tinggi');

  final int gridSize;
  final String label;

  const TerrainQuality(this.gridSize, this.label);
}

/// Luas area yang dimuat di sekitar puncak.
enum TerrainExtent {
  km12(12, '12 km'),
  km30(30, '30 km'),
  km60(60, '60 km');

  final double kilometers;
  final String label;

  const TerrainExtent(this.kilometers, this.label);
}

/// Parameter satu permintaan terrain, dipakai sebagai kunci cache provider.
class TerrainRequest {
  final String volcanoId;
  final LatLng center;
  final TerrainExtent extent;
  final TerrainQuality quality;

  /// Warna relief berbeda untuk mode gelap, jadi ikut menjadi kunci cache.
  final bool isDark;

  const TerrainRequest({
    required this.volcanoId,
    required this.center,
    required this.extent,
    required this.quality,
    required this.isDark,
  });

  TerrainRequest copyWith({
    String? volcanoId,
    LatLng? center,
    TerrainExtent? extent,
    TerrainQuality? quality,
    bool? isDark,
  }) {
    return TerrainRequest(
      volcanoId: volcanoId ?? this.volcanoId,
      center: center ?? this.center,
      extent: extent ?? this.extent,
      quality: quality ?? this.quality,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TerrainRequest &&
      other.volcanoId == volcanoId &&
      other.center == center &&
      other.extent == extent &&
      other.quality == quality &&
      other.isDark == isDark;

  @override
  int get hashCode => Object.hash(volcanoId, center, extent, quality, isDark);
}

/// Grid elevasi hasil sampling DEM.
///
/// Sumbu: `iy = 0` adalah tepi utara, `ix = 0` adalah tepi barat, sehingga
/// tampilan dari atas sesuai peta.
class TerrainGrid {
  final int size;
  final double northLat;
  final double westLon;
  final double spanLat;
  final double spanLon;
  final Float32List heights;
  final LatLng center;
  final double extentMeters;

  final double minHeight;
  final double maxHeight;

  TerrainGrid({
    required this.size,
    required this.northLat,
    required this.westLon,
    required this.spanLat,
    required this.spanLon,
    required this.heights,
    required this.center,
    required this.extentMeters,
  })  : minHeight = _minOf(heights),
        maxHeight = _maxOf(heights);

  static double _minOf(Float32List values) {
    var min = double.infinity;
    for (final value in values) {
      if (value < min) min = value;
    }
    return min;
  }

  static double _maxOf(Float32List values) {
    var max = double.negativeInfinity;
    for (final value in values) {
      if (value > max) max = value;
    }
    return max;
  }

  double heightAt(int ix, int iy) => heights[iy * size + ix];

  LatLng latLngAt(int ix, int iy) {
    final lat = northLat - (iy / (size - 1)) * spanLat;
    final lon = westLon + (ix / (size - 1)) * spanLon;
    return LatLng(lat, lon);
  }

  /// Posisi pada bidang datar (meter) relatif titik tengah grid.
  /// `x` ke timur, `y` ke utara.
  void metersAt(int ix, int iy, Float64List out) {
    out[0] = ((ix / (size - 1)) - 0.5) * extentMeters;
    out[1] = (0.5 - (iy / (size - 1))) * extentMeters;
  }

  /// Tinggi (meter) pada koordinat apa pun di dalam bbox, bilinear.
  double heightAtLatLng(LatLng point) {
    const epsilon = 1e-9;
    var u = (point.longitude - westLon) / spanLon;
    var v = (northLat - point.latitude) / spanLat;
    if (u < -epsilon || u > 1 + epsilon || v < -epsilon || v > 1 + epsilon) {
      return 0;
    }
    // Titik tepat di tepi bisa meleset sedikit karena pembulatan float.
    u = u.clamp(0.0, 1.0);
    v = v.clamp(0.0, 1.0);

    final fx = u * (size - 1);
    final fy = v * (size - 1);
    final x0 = fx.floor().clamp(0, size - 1);
    final y0 = fy.floor().clamp(0, size - 1);
    final x1 = (x0 + 1).clamp(0, size - 1);
    final y1 = (y0 + 1).clamp(0, size - 1);
    final tx = fx - x0;
    final ty = fy - y0;

    final top = heightAt(x0, y0) * (1 - tx) + heightAt(x1, y0) * tx;
    final bottom = heightAt(x0, y1) * (1 - tx) + heightAt(x1, y1) * tx;
    return top * (1 - ty) + bottom * ty;
  }

  bool containsLatLng(LatLng point) {
    const epsilon = 1e-9;
    return point.longitude >= westLon - epsilon &&
        point.longitude <= westLon + spanLon + epsilon &&
        point.latitude <= northLat + epsilon &&
        point.latitude >= northLat - spanLat - epsilon;
  }
}

/// Posisi kamera orbit.
class TerrainCamera {
  final double yaw; // radian
  final double pitch; // radian, elevasi kamera
  final double zoom;
  final double exaggeration;

  const TerrainCamera({
    this.yaw = -0.6,
    this.pitch = 0.61,
    this.zoom = 1.0,
    this.exaggeration = 1.6,
  });

  static const double minPitch = 0.26; // ~15 derajat
  static const double maxPitch = 1.4; // ~80 derajat
  static const double minZoom = 0.55;
  static const double maxZoom = 3.2;
  static const double minExaggeration = 0.5;
  static const double maxExaggeration = 3.0;

  TerrainCamera copyWith({
    double? yaw,
    double? pitch,
    double? zoom,
    double? exaggeration,
  }) {
    return TerrainCamera(
      yaw: yaw ?? this.yaw,
      pitch: (pitch ?? this.pitch).clamp(minPitch, maxPitch),
      zoom: (zoom ?? this.zoom).clamp(minZoom, maxZoom),
      exaggeration:
          (exaggeration ?? this.exaggeration).clamp(minExaggeration, maxExaggeration),
    );
  }
}
