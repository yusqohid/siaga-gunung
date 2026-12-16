import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_gunung/features/expo/data/exhibit_models.dart';
import 'package:siaga_gunung/features/expo/providers/expo_providers.dart';

LeaderEntry _entry(int score, {String initials = 'AAA', int minute = 0}) {
  return LeaderEntry(
    initials: initials,
    score: score,
    shakeSeconds: 20,
    volcanoName: 'Merapi',
    achievedAt: DateTime(2026, 12, 16, 10).add(Duration(minutes: minute)),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('papan rekor menyimpan top 8 dan bisa dimuat ulang dari storage',
      () async {
    final first = ExpoLeaderboardNotifier();
    await Future<void>.delayed(Duration.zero);
    for (var i = 0; i < 12; i++) {
      await first.add(_entry(500 + i * 50, initials: 'P$i', minute: i));
    }
    expect(first.state.length, 8);
    expect(first.state.first.score, 1050);
    expect(first.state.last.score, 700);

    final reloaded = ExpoLeaderboardNotifier();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(reloaded.state.length, 8);
    expect(reloaded.state.first.initials, 'P11');
    expect(reloaded.state.map((e) => e.score).toList(),
        [1050, 1000, 950, 900, 850, 800, 750, 700]);
  });

  test('reset mengosongkan papan rekor dan storage', () async {
    final notifier = ExpoLeaderboardNotifier();
    await Future<void>.delayed(Duration.zero);
    await notifier.add(_entry(900));
    expect(notifier.state, isNotEmpty);
    await notifier.reset();
    expect(notifier.state, isEmpty);

    final reloaded = ExpoLeaderboardNotifier();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(reloaded.state, isEmpty);
  });

  test('statistik harian mencatat jumlah main per gunung', () async {
    final stats = ExpoStatsNotifier();
    await Future<void>.delayed(Duration.zero);
    await stats.recordPlay('merapi');
    await stats.recordPlay('merapi');
    await stats.recordPlay('semeru');
    expect(stats.state.totalPlays, 3);
    expect(stats.state.byVolcano['merapi'], 2);
    expect(stats.state.byVolcano['semeru'], 1);

    await stats.reset();
    expect(stats.state.totalPlays, 0);
  });
}
