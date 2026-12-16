import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/hazard_repository.dart';
import '../domain/hazard_models.dart';

final hazardRepositoryProvider = Provider<HazardRepository>((ref) {
  return HazardRepository();
});

/// Zona KRB per gunung. Diambil hanya saat dibutuhkan (saat gunung dipilih),
/// karena snapshot per gunung berukuran belasan sampai puluhan kilobyte.
final hazardZonesProvider =
    FutureProvider.family<HazardZoneCollection, String>((ref, volcanoId) async {
  return ref.watch(hazardRepositoryProvider).getZones(volcanoId);
});

/// Apakah layer zona KRB ditampilkan di peta 2D.
final krbLayerVisibleProvider = StateProvider<bool>((ref) => true);

/// Apakah lingkaran radius rekomendasi PVMBG ditampilkan.
final recommendationRadiusVisibleProvider = StateProvider<bool>((ref) => true);
