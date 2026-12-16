import 'package:latlong2/latlong.dart';

import '../../volcano/data/models/volcano_model.dart';

/// Satu gunung panggung beserta status ASLI hari ini (dari snapshot offline).
class StageVolcano {
  final String id;
  final String name;
  final String location;
  final String province;
  final int elevationMeters;
  final LatLng center;
  final ActivityLevel? realLevel;

  const StageVolcano({
    required this.id,
    required this.name,
    required this.location,
    required this.province,
    required this.elevationMeters,
    required this.center,
    this.realLevel,
  });
}

/// Snapshot satu gunung untuk ticker status (tanpa jaringan).
class SnapshotVolcano {
  final String id;
  final String name;
  final String? levelCode;
  final String? levelLabel;
  final String? location;

  const SnapshotVolcano({
    required this.id,
    required this.name,
    this.levelCode,
    this.levelLabel,
    this.location,
  });

  ActivityLevel? get level {
    try {
      return ActivityLevel.fromString(levelCode);
    } catch (_) {
      return null;
    }
  }
}

/// Pertanyaan "Keputusan Petugas" saat status naik level.
class DecisionQuestion {
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String sourceLabel;

  const DecisionQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.sourceLabel,
  });

  String get correctOption => options[correctIndex];
}

/// Jawaban pemain untuk satu keputusan.
class DecisionAnswer {
  final int level;
  final DecisionQuestion question;
  final int? chosenIndex;
  final bool correct;
  final bool timedOut;

  const DecisionAnswer({
    required this.level,
    required this.question,
    required this.chosenIndex,
    required this.correct,
    this.timedOut = false,
  });
}

/// Hasil akhir satu sesi (dipakai layar hasil & papan rekor).
class ExpoRunResult {
  final StageVolcano volcano;
  final List<DecisionAnswer> answers;
  final double shakeSeconds;
  final int score;
  final String title;
  final DateTime finishedAt;

  const ExpoRunResult({
    required this.volcano,
    required this.answers,
    required this.shakeSeconds,
    required this.score,
    required this.title,
    required this.finishedAt,
  });

  int get decisionsCorrect => answers.where((a) => a.correct).length;
}

/// Satu baris papan rekor lokal perangkat.
class LeaderEntry {
  final String initials;
  final int score;
  final double shakeSeconds;
  final String volcanoName;
  final DateTime achievedAt;

  const LeaderEntry({
    required this.initials,
    required this.score,
    required this.shakeSeconds,
    required this.volcanoName,
    required this.achievedAt,
  });

  Map<String, dynamic> toJson() => {
    'initials': initials,
    'score': score,
    'shake_seconds': shakeSeconds,
    'volcano': volcanoName,
    'at': achievedAt.toIso8601String(),
  };

  static LeaderEntry? fromJson(Map<String, dynamic> json) {
    final initials = json['initials'];
    final score = json['score'];
    final volcano = json['volcano'];
    if (initials is! String || score is! num) return null;
    return LeaderEntry(
      initials: initials,
      score: score.toInt(),
      shakeSeconds: (json['shake_seconds'] as num?)?.toDouble() ?? 0,
      volcanoName: volcano is String ? volcano : '-',
      achievedAt:
          DateTime.tryParse((json['at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
