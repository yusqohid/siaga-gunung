import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../data/education_data.dart';
import '../data/education_models.dart';
import '../providers/education_providers.dart';
import '../widgets/lesson_step_card.dart';
import '../widgets/quiz_card.dart';
import '../widgets/quiz_result_card.dart';
import '../widgets/step_progress_bar.dart';

class LessonScreen extends ConsumerStatefulWidget {
  final String topicId;

  const LessonScreen({super.key, required this.topicId});

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  final PageController _controller = PageController();
  int _index = 0;
  bool _quizStarted = false;
  List<int?> _answers = const [];
  int? _previousBest;
  int? _finalScore;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0) return;
    HapticFeedback.selectionClick();
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _exit() {
    final router = GoRouter.maybeOf(context);
    if (router == null) {
      Navigator.maybePop(context);
      return;
    }
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/education');
    }
  }

  int _scoreFor(EducationTopic topic) {
    var score = 0;
    for (var i = 0; i < topic.quiz.length; i++) {
      if (_answers[i] == topic.quiz[i].correctIndex) score++;
    }
    return score;
  }

  void _startQuiz(EducationTopic topic) {
    setState(() {
      _quizStarted = true;
      _answers = List<int?>.filled(topic.quiz.length, null);
      _finalScore = null;
    });
    _goTo(topic.steps.length);
  }

  Future<void> _completeQuiz(EducationTopic topic) async {
    final notifier = ref.read(educationProgressProvider.notifier);
    _previousBest = ref.read(educationProgressProvider).bestScore(topic.id);
    final score = _scoreFor(topic);

    await notifier.saveQuizScore(topic.id, score);
    await notifier.markCompleted(topic.id);

    if (!mounted) return;
    setState(() => _finalScore = score);
  }

  @override
  Widget build(BuildContext context) {
    final topic = EducationData.byId(widget.topicId);

    if (topic == null) {
      return Scaffold(
        body: SafeArea(
          child: EmptyStateView(
            title: 'Materi tidak ditemukan',
            message: 'Materi edukasi ini tidak tersedia atau sudah dipindahkan.',
            action: FilledButton(
              onPressed: () => context.go('/education'),
              child: const Text('KEMBALI'),
            ),
          ),
        ),
      );
    }

    final stepCount = topic.steps.length;
    final quizCount = topic.quiz.length;
    final resultIndex = stepCount + quizCount;
    final pageCount = _quizStarted ? resultIndex + 1 : stepCount;

    final onLastStep = !_quizStarted && _index == stepCount - 1;
    final onQuizPage =
        _quizStarted && _index >= stepCount && _index < resultIndex;
    final onResultPage = _quizStarted && _index == resultIndex;
    final answered = onQuizPage && _answers[_index - stepCount] != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;
        final contentWidth = isDesktop ? 1000.0 : double.infinity;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: PopScope(
              canPop: _index == 0,
              onPopInvokedWithResult: (didPop, _) {
                if (didPop) return;
                _goTo(_index - 1);
              },
              child: Column(
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: isDesktop ? 1200 : double.infinity),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 14, 8, isDesktop ? 32 : 20, 0),
                        child: Row(
                          children: [
                            RoundIconButton(
                              icon: Icons.arrow_back_rounded,
                              size: 42,
                              tooltip: 'Kembali',
                              onPressed: () {
                                if (_index == 0) {
                                  _exit();
                                } else {
                                  _goTo(_index - 1);
                                }
                              },
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Caption('${_index + 1} / $pageCount', color: context.palette.amb),
                                  const SizedBox(height: 2),
                                  Text(topic.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: context.palette.ink)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: contentWidth),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 12, isDesktop ? 32 : 20, 0),
                        child: StepProgressBar(count: pageCount, currentIndex: _index),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: contentWidth),
                        child: PageView.builder(
                          controller: _controller,
                          physics: const BouncingScrollPhysics(),
                          itemCount: pageCount,
                          onPageChanged: (value) {
                            HapticFeedback.selectionClick();
                            setState(() => _index = value);
                          },
                          itemBuilder: (context, index) => _page(topic, index),
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: isDesktop ? 600 : double.infinity),
                      child: _LessonFooter(
                        primaryLabel: _primaryLabel(
                          onLastStep: onLastStep,
                          onResultPage: onResultPage,
                          isLastQuestion: onQuizPage && _index == resultIndex - 1,
                        ),
                        primaryEnabled: !onQuizPage || answered,
                        secondaryLabel: onLastStep ? 'COBA KUIS' : null,
                        onSecondary: onLastStep ? () => _startQuiz(topic) : null,
                        onPrimary: () => _onPrimary(topic, stepCount, resultIndex),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }


  String _primaryLabel({
    required bool onLastStep,
    required bool onResultPage,
    required bool isLastQuestion,
  }) {
    if (onResultPage || onLastStep) return 'SELESAI';
    if (isLastQuestion) return 'LIHAT SKOR';
    return 'LANJUT';
  }

  Widget _page(EducationTopic topic, int index) {
    final stepCount = topic.steps.length;
    final resultIndex = stepCount + topic.quiz.length;

    final Widget content;
    if (index < stepCount) {
      content = _StepPage(
        topic: topic,
        step: topic.steps[index],
        isLastStep: index == stepCount - 1,
      );
    } else if (index < resultIndex) {
      final questionIndex = index - stepCount;
      content = _QuizPage(
        question: topic.quiz[questionIndex],
        questionNumber: questionIndex + 1,
        totalQuestions: topic.quiz.length,
        selectedIndex: _answers[questionIndex],
        onSelect: (value) {
          if (_answers[questionIndex] != null) return;
          HapticFeedback.selectionClick();
          setState(() => _answers[questionIndex] = value);
        },
      );
    } else {
      content = QuizResultCard(
        topic: topic,
        score: _finalScore ?? _scoreFor(topic),
        total: topic.quiz.length,
        previousBest: _previousBest,
        onRetry: () => _startQuiz(topic),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 50),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [content],
            ),
          ),
        );
      },
    );
  }

  Future<void> _onPrimary(
    EducationTopic topic,
    int stepCount,
    int resultIndex,
  ) async {
    if (!_quizStarted) {
      if (_index == stepCount - 1) {
        await ref
            .read(educationProgressProvider.notifier)
            .markCompleted(topic.id);
        if (!mounted) return;
        _exit();
        return;
      }
      _goTo(_index + 1);
      return;
    }

    if (_index == resultIndex) {
      _exit();
      return;
    }

    if (_index == resultIndex - 1) {
      await _completeQuiz(topic);
      if (!mounted) return;
      _goTo(resultIndex);
      return;
    }

    _goTo(_index + 1);
  }
}

class _StepPage extends StatelessWidget {
  final EducationTopic topic;
  final LessonStep step;
  final bool isLastStep;

  const _StepPage({
    required this.topic,
    required this.step,
    required this.isLastStep,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LessonStepCard(step: step),
        if (isLastStep) ...[
          const SizedBox(height: 14),
          _SourceFooter(
            source: topic.officialSource,
            category: topic.category,
          ),
        ],
      ],
    );
  }
}

/// Scrolls the explanation into view once the question is answered, so the
/// feedback is never stranded below the fold.
class _QuizPage extends StatefulWidget {
  final QuizQuestion question;
  final int questionNumber;
  final int totalQuestions;
  final int? selectedIndex;
  final ValueChanged<int> onSelect;

  const _QuizPage({
    required this.question,
    required this.questionNumber,
    required this.totalQuestions,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  State<_QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<_QuizPage> {
  @override
  void didUpdateWidget(covariant _QuizPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex == null && widget.selectedIndex != null) {
      _revealFeedback();
    }
  }

  /// Waits for the feedback panel to finish expanding, then brings it into view.
  Future<void> _revealFeedback() async {
    await Future<void>.delayed(kQuizFeedbackDuration);
    if (!mounted) return;

    final position = Scrollable.maybeOf(context)?.position;
    if (position == null || !position.hasContentDimensions) return;

    await position.animateTo(
      position.maxScrollExtent,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return QuizCard(
      question: widget.question,
      questionNumber: widget.questionNumber,
      totalQuestions: widget.totalQuestions,
      selectedIndex: widget.selectedIndex,
      onSelect: widget.onSelect,
    );
  }
}

class _SourceFooter extends StatelessWidget {
  final String source;
  final String category;

  const _SourceFooter({required this.source, required this.category});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_user_rounded, size: 16, color: p.ink),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Caption('SUMBER RESMI · $category', color: p.mut, fontSize: 10),
                const SizedBox(height: 3),
                Text(
                  source,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                    color: p.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LessonFooter extends StatelessWidget {
  final String primaryLabel;
  final bool primaryEnabled;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const _LessonFooter({
    required this.primaryLabel,
    required this.primaryEnabled,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: primaryEnabled ? onPrimary : null,
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Text(primaryLabel),
            ),
          ),
          if (secondaryLabel != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton(
                onPressed: onSecondary,
                child: Text(
                  secondaryLabel!,
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w600,
                    color: p.mut,
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Caption(
              'Materi ini bukan instruksi resmi. Ikuti arahan PVMBG/BPBD setempat.',
              color: p.mut,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
