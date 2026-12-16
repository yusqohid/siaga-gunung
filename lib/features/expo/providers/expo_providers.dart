import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/exhibit_assets.dart';
import '../data/exhibit_config.dart';
import '../data/exhibit_models.dart';
import '../domain/expo_scoring.dart';

const String _kLeaderboardKey = 'siaga_gunung_expo_leaderboard';
const String _kStatsKey = 'siaga_gunung_expo_stats';
const String _kOperatorKey = 'siaga_gunung_expo_operator';

/// Bundel aset offline pameran (snapshot gunung, terrain, KRB).
final expoBundleProvider = FutureProvider<ExpoBundle>((ref) async {
  return loadExpoBundle();
});

/// Hasil sesi terakhir yang akan ditampilkan layar hasil & papan rekor.
final expoRunResultProvider = StateProvider<ExpoRunResult?>((ref) => null);

/// Entri yang baru saja ditambahkan ke papan rekor (untuk disorot).
final expoLastEntryProvider = StateProvider<LeaderEntry?>((ref) => null);

class ExpoLeaderboardNotifier extends StateNotifier<List<LeaderEntry>> {
  ExpoLeaderboardNotifier() : super(const []) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kLeaderboardKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final entries = <LeaderEntry>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final entry = LeaderEntry.fromJson(item);
          if (entry != null) entries.add(entry);
        }
      }
      entries.sort(compareLeaderEntries);
      state = entries
          .take(ExhibitConfig.leaderboardSize)
          .toList(growable: false);
    } catch (_) {
      // Papan rekor rusak bukan alasan menggagalkan booth.
    }
  }

  Future<void> add(LeaderEntry entry) async {
    state = mergeLeaderboard(state, entry);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kLeaderboardKey,
        jsonEncode(state.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> reset() async {
    state = const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kLeaderboardKey);
    } catch (_) {}
  }
}

final expoLeaderboardProvider =
    StateNotifierProvider<ExpoLeaderboardNotifier, List<LeaderEntry>>((ref) {
      return ExpoLeaderboardNotifier();
    });

/// Statistik ringan untuk laporan pameran & social proof di layar attract.
class ExpoStats {
  final String day;
  final int totalPlays;
  final Map<String, int> byVolcano;

  const ExpoStats({
    required this.day,
    this.totalPlays = 0,
    this.byVolcano = const {},
  });

  factory ExpoStats.today() {
    final now = DateTime.now();
    return ExpoStats(day: _dayKey(now));
  }

  static String _dayKey(DateTime time) =>
      '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
    'day': day,
    'total': totalPlays,
    'by_volcano': byVolcano,
  };

  static ExpoStats fromJson(Map<String, dynamic> json) {
    final byVolcano = <String, int>{};
    final rawMap = json['by_volcano'];
    if (rawMap is Map) {
      rawMap.forEach((key, value) {
        if (key is String && value is num) byVolcano[key] = value.toInt();
      });
    }
    return ExpoStats(
      day: (json['day'] as String?) ?? _dayKey(DateTime.now()),
      totalPlays: (json['total'] as num?)?.toInt() ?? 0,
      byVolcano: byVolcano,
    );
  }
}

class ExpoStatsNotifier extends StateNotifier<ExpoStats> {
  ExpoStatsNotifier() : super(ExpoStats.today()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kStatsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      final loaded = ExpoStats.fromJson(decoded);
      // Hari baru = statistik booth mulai dari nol.
      state = loaded.day == ExpoStats.today().day ? loaded : ExpoStats.today();
    } catch (_) {}
  }

  Future<void> recordPlay(String volcanoId) async {
    final today = ExpoStats.today();
    final base = state.day == today.day ? state : today;
    final next = ExpoStats(
      day: today.day,
      totalPlays: base.totalPlays + 1,
      byVolcano: {
        ...base.byVolcano,
        volcanoId: (base.byVolcano[volcanoId] ?? 0) + 1,
      },
    );
    state = next;
    await _persist(next);
  }

  Future<void> reset() async {
    state = ExpoStats.today();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kStatsKey);
    } catch (_) {}
  }

  Future<void> _persist(ExpoStats stats) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kStatsKey, jsonEncode(stats.toJson()));
    } catch (_) {}
  }
}

final expoStatsProvider = StateNotifierProvider<ExpoStatsNotifier, ExpoStats>((
  ref,
) {
  return ExpoStatsNotifier();
});

/// PIN menu operator (default 2468, bisa diubah).
class ExpoOperatorNotifier extends StateNotifier<String> {
  ExpoOperatorNotifier() : super(ExhibitConfig.defaultOperatorPin) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kOperatorKey);
      if (saved != null && saved.isNotEmpty) state = saved;
    } catch (_) {}
  }

  Future<void> setPin(String pin) async {
    if (pin.length < 4) return;
    state = pin;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kOperatorKey, pin);
    } catch (_) {}
  }
}

final expoOperatorPinProvider =
    StateNotifierProvider<ExpoOperatorNotifier, String>((ref) {
      return ExpoOperatorNotifier();
    });
