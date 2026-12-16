import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_gunung/features/expo/data/exhibit_config.dart';
import 'package:siaga_gunung/features/expo/data/exhibit_models.dart';
import 'package:siaga_gunung/features/expo/domain/expo_scoring.dart';

LeaderEntry _entry({
  required int score,
  required double seconds,
  int minutesAgo = 0,
  String initials = 'AAA',
}) {
  return LeaderEntry(
    initials: initials,
    score: score,
    shakeSeconds: seconds,
    volcanoName: 'Merapi',
    achievedAt: DateTime(2026, 12, 16, 10, 0).add(Duration(minutes: minutesAgo)),
  );
}

void main() {
  test('skor maksimum 1500 saat 3 keputusan benar dan goncang instan', () {
    final score = expoScore(decisionsCorrect: 3, shakeSeconds: 0);
    expect(score, 1500);
  });

  test('tanpa keputusan benar, hanya bonus kecepatan yang tersisa', () {
    final score = expoScore(decisionsCorrect: 0, shakeSeconds: 17.5);
    expect(score, 300); // 600 * (1 - 0.5)
  });

  test('bonus kecepatan habis setelah 35 detik dan tidak negatif', () {
    expect(expoScore(decisionsCorrect: 1, shakeSeconds: 35), 300);
    expect(expoScore(decisionsCorrect: 1, shakeSeconds: 90), 300);
  });

  test('keputusan di luar 0..3 dijepit', () {
    expect(expoScore(decisionsCorrect: 9, shakeSeconds: 0), 1500);
    expect(expoScore(decisionsCorrect: -2, shakeSeconds: 0), 600);
  });

  test('gelar mengikuti ambang skor', () {
    expect(expoTitle(1300), 'Master Siaga');
    expect(expoTitle(1299), 'Ahli Siaga');
    expect(expoTitle(1000), 'Ahli Siaga');
    expect(expoTitle(999), 'Penjaga Siaga');
    expect(expoTitle(600), 'Penjaga Siaga');
    expect(expoTitle(599), 'Relawan Siaga');
    expect(expoTitle(0), 'Relawan Siaga');
  });

  test('papan rekor terurut: skor turun, waktu cepat, lalu lebih awal', () {
    final a = _entry(score: 1200, seconds: 12, minutesAgo: 5, initials: 'AAA');
    final b = _entry(score: 1400, seconds: 20, minutesAgo: 9, initials: 'BBB');
    final c = _entry(score: 1200, seconds: 10, minutesAgo: 8, initials: 'CCC');
    final merged = mergeLeaderboard([a, b], c);
    expect(merged.map((e) => e.initials).toList(), ['BBB', 'CCC', 'AAA']);
  });

  test('papan rekor dipotong ke batas ukuran', () {
    final entries = <LeaderEntry>[];
    for (var i = 0; i < ExhibitConfig.leaderboardSize + 4; i++) {
      entries.add(_entry(score: 500 + i * 10, seconds: 20));
    }
    final merged = mergeLeaderboard(
      entries.take(ExhibitConfig.leaderboardSize).toList(),
      _entry(score: 9999, seconds: 5, initials: 'WIN'),
    );
    expect(merged.length, ExhibitConfig.leaderboardSize);
    expect(merged.first.initials, 'WIN');
  });
}
