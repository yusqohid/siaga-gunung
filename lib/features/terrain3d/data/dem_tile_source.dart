import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';

/// Tile DEM dalam skema slippy map.
@immutable
class DemTileCoord {
  final int z;
  final int x;
  final int y;

  const DemTileCoord(this.z, this.x, this.y);

  @override
  bool operator ==(Object other) =>
      other is DemTileCoord && other.z == z && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(z, x, y);

  @override
  String toString() => '$z/$x/$y';
}

/// Sumber elevasi berbasis tile Terrarium (AWS Terrain Tiles), diambil lewat
/// proxy backend agar di-cache dan tidak membebani sumber.
///
/// Format Terrarium: elevasi meter = (R*256 + G + B/256) - 32768.
class DemTileSource {
  static const int tileSize = 256;

  /// Batas jumlah tile yang disimpan di memori (1 tile = 256x256 float = 256 KB).
  static const int _maxCachedTiles = 12;

  final ApiClient client;
  final Map<DemTileCoord, Float32List> _cache = {};
  final Map<DemTileCoord, Future<Float32List>> _inFlight = {};

  DemTileSource({ApiClient? client}) : client = client ?? ApiClient();

  // --- matematika tile -------------------------------------------------

  static int lonToTileX(double lon, int z) {
    final n = 1 << z;
    return (((lon + 180.0) / 360.0) * n).floor().clamp(0, n - 1);
  }

  static int latToTileY(double lat, int z) {
    final n = 1 << z;
    final clamped = lat.clamp(-85.05112878, 85.05112878);
    final rad = clamped * math.pi / 180.0;
    final value = (1.0 - math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) / 2.0;
    return (value * n).floor().clamp(0, n - 1);
  }

  static double tileToLon(int x, int z) {
    final n = 1 << z;
    return x / n * 360.0 - 180.0;
  }

  static double tileToLat(int y, int z) {
    final n = 1 << z;
    final n2 = math.pi - 2.0 * math.pi * y / n;
    return 180.0 / math.pi * math.atan(0.5 * (math.exp(n2) - math.exp(-n2)));
  }

  /// Meter per piksel pada lintang tertentu.
  static double metersPerPixel(double lat, int z) {
    return 156543.03392804097 * math.cos(lat * math.pi / 180.0) / (1 << z);
  }

  // --- pengambilan data ------------------------------------------------

  Future<Float32List> elevationTile(DemTileCoord coord) {
    final cached = _cache[coord];
    if (cached != null) return Future.value(cached);

    final pending = _inFlight[coord];
    if (pending != null) return pending;

    final future = _load(coord).then((data) {
      _inFlight.remove(coord);
      _store(coord, data);
      return data;
    }).catchError((Object error) {
      _inFlight.remove(coord);
      throw error;
    });

    _inFlight[coord] = future;
    return future;
  }

  void _store(DemTileCoord coord, Float32List data) {
    if (_cache.length >= _maxCachedTiles) {
      _cache.remove(_cache.keys.first);
    }
    _cache[coord] = data;
  }

  void clearCache() {
    _cache.clear();
    _inFlight.clear();
  }

  Future<Float32List> _load(DemTileCoord coord) async {
    final response = await client.dio.get<List<int>>(
      ApiConstants.terrainTilePath(coord.z, coord.x, coord.y),
      options: _binaryOptions,
    );
    final bytes = Uint8List.fromList(response.data ?? const []);
    if (bytes.isEmpty) {
      throw StateError('Tile elevasi kosong: $coord');
    }
    return decodeTerrarium(bytes);
  }

  static final _binaryOptions = Options(responseType: ResponseType.bytes);

  /// Dekode PNG Terrarium menjadi grid elevasi.
  @visibleForTesting
  static Future<Float32List> decodeTerrarium(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) {
        throw StateError('Gagal membaca piksel tile elevasi');
      }
      final raw = data.buffer.asUint8List();
      final count = image.width * image.height;
      final heights = Float32List(count);
      for (var i = 0; i < count; i++) {
        final offset = i * 4;
        final r = raw[offset];
        final g = raw[offset + 1];
        final b = raw[offset + 2];
        heights[i] = (r * 256.0 + g + b / 256.0) - 32768.0;
      }
      return heights;
    } finally {
      image.dispose();
      codec.dispose();
    }
  }

  /// Bbox (utara/barat + rentang) untuk pusat dan luas tertentu.
  static TerrainBounds boundsFor(LatLng center, double extentKm) {
    final halfMeters = extentKm * 1000.0 / 2.0;
    final dLat = halfMeters / 110574.0;
    final cosLat = math.cos(center.latitude * math.pi / 180.0).abs().clamp(0.05, 1.0);
    final dLon = halfMeters / (111320.0 * cosLat);
    return TerrainBounds(
      northLat: center.latitude + dLat,
      westLon: center.longitude - dLon,
      spanLat: dLat * 2,
      spanLon: dLon * 2,
    );
  }

  /// Zoom sumber terbesar yang membuat bbox tidak melebihi [maxPixels] piksel.
  static int pickSourceZoom(double centerLat, double extentKm, {int maxPixels = 768}) {
    for (var z = 14; z >= 8; z--) {
      final mpp = metersPerPixel(centerLat, z);
      if (extentKm * 1000.0 / mpp <= maxPixels) return z;
    }
    return 8;
  }
}

class TerrainBounds {
  final double northLat;
  final double westLon;
  final double spanLat;
  final double spanLon;

  const TerrainBounds({
    required this.northLat,
    required this.westLon,
    required this.spanLat,
    required this.spanLon,
  });

  double get southLat => northLat - spanLat;
  double get eastLon => westLon + spanLon;
}
