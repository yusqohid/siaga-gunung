import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/education_data.dart';
import '../data/education_models.dart';

const String _kEducationProgressKey = 'siaga_gunung_education_progress';
const String kEducationFilterAll = 'Semua';
const String kEducationFilterUnfinished = 'Belum selesai';

class EducationProgress {
  final Set<String> completedTopicIds;
  final Map<String, int> bestQuizScores;

  const EducationProgress({
    required this.completedTopicIds,
    this.bestQuizScores = const <String, int>{},
  });

  const EducationProgress.empty()
      : completedTopicIds = const <String>{},
        bestQuizScores = const <String, int>{};

  int get completed => completedTopicIds.length;
  int get total => EducationData.topics.length;
  double get percentage => total == 0 ? 0 : completed / total;
  bool get isComplete => total > 0 && completed >= total;

  bool isCompleted(String topicId) => completedTopicIds.contains(topicId);

  int? bestScore(String topicId) => bestQuizScores[topicId];

  EducationTopic? get nextTopic {
    for (final topic in EducationData.topics) {
      if (!isCompleted(topic.id)) return topic;
    }
    return null;
  }
}

class EducationProgressNotifier extends StateNotifier<EducationProgress> {
  bool _isLoaded = false;
  final Set<String> _pendingCompletion = {};
  final Map<String, int> _pendingScores = {};

  EducationProgressNotifier() : super(const EducationProgress.empty()) {
    _loadFromStorage();
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kEducationProgressKey);
      final validIds = EducationData.topics.map((t) => t.id).toSet();
      final loaded = <String>{};
      final scores = <String, int>{};

      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final completed = decoded['completed'];
          if (completed is List) {
            loaded.addAll(
              completed.whereType<String>().where(validIds.contains),
            );
          }
          final savedScores = decoded['scores'];
          if (savedScores is Map) {
            savedScores.forEach((key, value) {
              if (key is String && value is int && validIds.contains(key)) {
                scores[key] = value;
              }
            });
          }
        }
      }

      loaded.addAll(_pendingCompletion.where(validIds.contains));
      _pendingCompletion.clear();

      _pendingScores.forEach((id, score) {
        if (!validIds.contains(id)) return;
        final existing = scores[id] ?? 0;
        scores[id] = score > existing ? score : existing;
      });
      _pendingScores.clear();

      _isLoaded = true;
      state = EducationProgress(
        completedTopicIds: loaded,
        bestQuizScores: scores,
      );
    } catch (_) {
      _isLoaded = true;
      state = EducationProgress(
        completedTopicIds: {..._pendingCompletion},
        bestQuizScores: {..._pendingScores},
      );
      _pendingCompletion.clear();
      _pendingScores.clear();
    }
  }

  Future<void> markCompleted(String topicId) async {
    if (!_isLoaded) _pendingCompletion.add(topicId);
    if (state.isCompleted(topicId)) return;
    final updated = {...state.completedTopicIds, topicId};
    state = EducationProgress(
      completedTopicIds: updated,
      bestQuizScores: state.bestQuizScores,
    );
    await _persist(updated, state.bestQuizScores);
  }

  /// Stores the best score only: a worse retake never lowers a saved result.
  Future<void> saveQuizScore(String topicId, int score) async {
    final existing = state.bestScore(topicId) ?? -1;
    if (score <= existing) return;

    if (!_isLoaded) {
      final pending = _pendingScores[topicId] ?? -1;
      if (score > pending) _pendingScores[topicId] = score;
    }

    final updatedScores = {...state.bestQuizScores, topicId: score};
    state = EducationProgress(
      completedTopicIds: state.completedTopicIds,
      bestQuizScores: updatedScores,
    );
    await _persist(state.completedTopicIds, updatedScores);
  }

  Future<void> reset() async {
    _pendingCompletion.clear();
    _pendingScores.clear();
    state = const EducationProgress.empty();
    await _persist(<String>{}, const <String, int>{});
  }

  Future<void> _persist(
    Set<String> completedIds,
    Map<String, int> scores,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kEducationProgressKey,
        jsonEncode({
          'completed': completedIds.toList(),
          'scores': scores,
        }),
      );
    } catch (_) {}
  }
}

final educationProgressProvider =
    StateNotifierProvider<EducationProgressNotifier, EducationProgress>((ref) {
  return EducationProgressNotifier();
});

final educationFilterProvider = StateProvider<String>(
  (ref) => kEducationFilterAll,
);

List<String> educationCategories() => [
      kEducationFilterAll,
      kEducationFilterUnfinished,
      ...{for (final topic in EducationData.topics) topic.category},
    ];

final educationVisibleTopicsProvider = Provider<List<EducationTopic>>((ref) {
  final filter = ref.watch(educationFilterProvider);
  final progress = ref.watch(educationProgressProvider);

  return EducationData.topics.where((topic) {
    if (filter == kEducationFilterUnfinished) {
      return !progress.isCompleted(topic.id);
    }
    if (filter == kEducationFilterAll) return true;
    return topic.category == filter;
  }).toList();
});
