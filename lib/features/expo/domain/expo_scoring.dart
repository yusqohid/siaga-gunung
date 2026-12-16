import 'dart:math' as math;

import '../data/exhibit_config.dart';
import '../data/exhibit_models.dart';

/// Hitung skor sesi: 300 × keputusan benar + bonus kecepatan maks 600.
///
/// `shakeSeconds` hanya waktu saat goncangan berlangsung (jeda menjawab
/// keputusan tidak dihitung). Skor maksimum 1500.
int expoScore({required int decisionsCorrect, required double shakeSeconds}) {
  final clampedCorrect = decisionsCorrect.clamp(0, 3);
  final timeRatio = (shakeSeconds / ExhibitConfig.speedBonusFullSeconds).clamp(
    0.0,
    1.0,
  );
  final speedBonus = (ExhibitConfig.maxSpeedBonus * (1.0 - timeRatio)).round();
  return ExhibitConfig.pointsPerDecision * clampedCorrect + speedBonus;
}

/// Gelar pengunjung berdasarkan skor sesi.
String expoTitle(int score) {
  if (score >= ExhibitConfig.masterSiagaThreshold) return 'Master Siaga';
  if (score >= ExhibitConfig.ahliSiagaThreshold) return 'Ahli Siaga';
  if (score >= ExhibitConfig.penjagaSiagaThreshold) return 'Penjaga Siaga';
  return 'Relawan Siaga';
}

/// Urutan papan rekor: skor turun, lalu waktu goncang lebih cepat, lalu yang
/// lebih dulu mencapainya.
int compareLeaderEntries(LeaderEntry a, LeaderEntry b) {
  final byScore = b.score.compareTo(a.score);
  if (byScore != 0) return byScore;
  final byTime = a.shakeSeconds.compareTo(b.shakeSeconds);
  if (byTime != 0) return byTime;
  return a.achievedAt.compareTo(b.achievedAt);
}

/// Gabungkan entri baru ke papan rekor lalu potong ke [limit] teratas.
List<LeaderEntry> mergeLeaderboard(
  List<LeaderEntry> current,
  LeaderEntry entry, {
  int limit = ExhibitConfig.leaderboardSize,
}) {
  final next = [...current, entry]..sort(compareLeaderEntries);
  return next.take(math.max(1, limit)).toList(growable: false);
}
