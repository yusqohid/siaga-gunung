import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/dem_tile_source.dart';
import '../data/terrain_mesh_builder.dart';
import '../data/terrain_sampler.dart';
import '../domain/terrain_models.dart';

const String _kExtentKey = 'siaga_gunung_terrain_extent_km';
const String _kQualityKey = 'siaga_gunung_terrain_quality';
const String _kExaggerationKey = 'siaga_gunung_terrain_exaggeration';
const String _kShowKrbKey = 'siaga_gunung_terrain_show_krb';

/// Sumber tile DEM dipakai bersama agar cache memori tidak berlipat.
final demTileSourceProvider = Provider<DemTileSource>((ref) => DemTileSource());

final terrainSamplerProvider = Provider<TerrainSampler>((ref) {
  return TerrainSampler(source: ref.watch(demTileSourceProvider));
});

/// Grid elevasi (unduh + sampling DEM).
final terrainGridProvider =
    FutureProvider.family<TerrainGrid, TerrainRequest>((ref, request) async {
  final grid = await ref.watch(terrainSamplerProvider).load(
        center: request.center,
        extent: request.extent,
        quality: request.quality,
      );
  return grid;
});

/// Geometri siap-render (posisi + warna hillshade).
final terrainGeometryProvider =
    FutureProvider.family<TerrainGeometry, TerrainRequest>((ref, request) async {
  final grid = await ref.watch(terrainGridProvider(request).future);
  return TerrainGeometryBuilder.build(grid, isDark: request.isDark);
});

/// Preferensi tampilan 3D yang bertahan antar sesi.
class TerrainPreferences {
  final TerrainExtent extent;
  final TerrainQuality quality;
  final double exaggeration;
  final bool showKrb;

  const TerrainPreferences({
    this.extent = TerrainExtent.km30,
    this.quality = TerrainQuality.medium,
    this.exaggeration = 1.6,
    this.showKrb = true,
  });

  TerrainPreferences copyWith({
    TerrainExtent? extent,
    TerrainQuality? quality,
    double? exaggeration,
    bool? showKrb,
  }) {
    return TerrainPreferences(
      extent: extent ?? this.extent,
      quality: quality ?? this.quality,
      exaggeration: exaggeration ?? this.exaggeration,
      showKrb: showKrb ?? this.showKrb,
    );
  }
}

class TerrainPreferencesNotifier extends StateNotifier<TerrainPreferences> {
  TerrainPreferencesNotifier() : super(const TerrainPreferences()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final extentKm = prefs.getDouble(_kExtentKey);
      final qualityIndex = prefs.getInt(_kQualityKey);
      final exaggeration = prefs.getDouble(_kExaggerationKey);
      final showKrb = prefs.getBool(_kShowKrbKey);

      state = TerrainPreferences(
        extent: TerrainExtent.values.firstWhere(
          (value) => value.kilometers == extentKm,
          orElse: () => state.extent,
        ),
        quality: qualityIndex != null &&
                qualityIndex >= 0 &&
                qualityIndex < TerrainQuality.values.length
            ? TerrainQuality.values[qualityIndex]
            : state.quality,
        exaggeration: (exaggeration ?? state.exaggeration)
            .clamp(TerrainCamera.minExaggeration, TerrainCamera.maxExaggeration),
        showKrb: showKrb ?? state.showKrb,
      );
    } catch (_) {
      // Preferensi gagal dibaca bukan alasan untuk menggagalkan layar.
    }
  }

  Future<void> update(TerrainPreferences next) async {
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kExtentKey, next.extent.kilometers);
      await prefs.setInt(_kQualityKey, next.quality.index);
      await prefs.setDouble(_kExaggerationKey, next.exaggeration);
      await prefs.setBool(_kShowKrbKey, next.showKrb);
    } catch (_) {
      // Diamkan: preferensi bersifat kenyamanan, bukan data kritis.
    }
  }
}

final terrainPreferencesProvider =
    StateNotifierProvider<TerrainPreferencesNotifier, TerrainPreferences>((ref) {
  return TerrainPreferencesNotifier();
});
