import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../data/education_models.dart';

/// How long the answer feedback panel takes to expand. Callers that need to
/// scroll the panel into view wait for this before measuring the viewport.
const Duration kQuizFeedbackDuration = Duration(milliseconds: 200);

/// One quiz question with locked-in feedback and an explanation panel.
class QuizCard extends StatelessWidget {
  final QuizQuestion question;
  final int questionNumber;
  final int totalQuestions;
  final int? selectedIndex;
  final ValueChanged<int> onSelect;

  const QuizCard({
    super.key,
    required this.question,
    required this.questionNumber,
    required this.totalQuestions,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final answered = selectedIndex != null;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Caption(
            'SOAL $questionNumber DARI $totalQuestions',
            color: p.amb,
          ),
          const SizedBox(height: 10),
          Text(
            question.question,
            style: TextStyle(
              fontSize: 19,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < question.options.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
              child: _QuizOption(
                label: question.options[i],
                state: _stateFor(i, answered),
                enabled: !answered,
                onTap: () => onSelect(i),
              ),
            ),
          AnimatedSize(
            duration: kQuizFeedbackDuration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: answered
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: _FeedbackPanel(
                      isCorrect: selectedIndex == question.correctIndex,
                      correctOption: question.correctOption,
                      explanation: question.explanation,
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  _OptionState _stateFor(int index, bool answered) {
    if (!answered) return _OptionState.idle;
    if (index == question.correctIndex) return _OptionState.correct;
    if (index == selectedIndex) return _OptionState.wrong;
    return _OptionState.dimmed;
  }
}

enum _OptionState { idle, correct, wrong, dimmed }

class _QuizOption extends StatelessWidget {
  final String label;
  final _OptionState state;
  final bool enabled;
  final VoidCallback onTap;

  const _QuizOption({
    required this.label,
    required this.state,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    final Color background;
    final Color border;
    final Color foreground;

    switch (state) {
      case _OptionState.correct:
        background = AppColors.levelIBg;
        border = AppColors.levelI;
        foreground = p.ink;
        break;
      case _OptionState.wrong:
        background = AppColors.levelIVBg;
        border = AppColors.levelIV;
        foreground = p.ink;
        break;
      case _OptionState.dimmed:
        background = p.bg;
        border = Colors.transparent;
        foreground = p.mut;
        break;
      case _OptionState.idle:
        background = p.bg;
        border = Colors.transparent;
        foreground = p.ink;
        break;
    }

    return Semantics(
      button: true,
      selected: state == _OptionState.correct || state == _OptionState.wrong,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? onTap : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border, width: 1.2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      color: foreground,
                    ),
                  ),
                ),
                if (state == _OptionState.correct)
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: AppColors.levelI,
                  )
                else if (state == _OptionState.wrong)
                  const Icon(
                    Icons.cancel_rounded,
                    size: 20,
                    color: AppColors.levelIV,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackPanel extends StatelessWidget {
  final bool isCorrect;
  final String correctOption;
  final String explanation;

  const _FeedbackPanel({
    required this.isCorrect,
    required this.correctOption,
    required this.explanation,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = isCorrect ? AppColors.levelI : AppColors.levelIV;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isCorrect ? 'Tepat.' : 'Belum tepat.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color.lerp(p.ink, accent, 0.45),
            ),
          ),
          if (!isCorrect) ...[
            const SizedBox(height: 4),
            Text(
              'Jawaban benar: $correctOption',
              style: TextStyle(fontSize: 13, color: p.ink),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            explanation,
            style: TextStyle(fontSize: 13, height: 1.5, color: p.mut),
          ),
        ],
      ),
    );
  }
}
