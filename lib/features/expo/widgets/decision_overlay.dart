import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/exhibit_models.dart';

class ExpoLevelStyle {
  final String roman;
  final String label;
  final Color color;

  const ExpoLevelStyle(this.roman, this.label, this.color);

  static ExpoLevelStyle forLevel(int level) {
    switch (level) {
      case 2:
        return const ExpoLevelStyle('II', 'WASPADA', AppColors.levelII);
      case 3:
        return const ExpoLevelStyle('III', 'SIAGA', AppColors.levelIII);
      case 4:
        return const ExpoLevelStyle('IV', 'AWAS', AppColors.levelIV);
      default:
        return const ExpoLevelStyle('I', 'NORMAL', AppColors.levelI);
    }
  }
}

/// Overlay "Keputusan Petugas" saat status naik level.
class DecisionOverlay extends StatelessWidget {
  final int level;
  final DecisionQuestion question;
  final int secondsLeft;
  final int? chosenIndex;
  final bool feedback;
  final bool timedOut;
  final ValueChanged<int> onChoose;
  final VoidCallback? onContinue;

  const DecisionOverlay({
    super.key,
    required this.level,
    required this.question,
    required this.secondsLeft,
    required this.chosenIndex,
    required this.feedback,
    required this.timedOut,
    required this.onChoose,
    this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final style = ExpoLevelStyle.forLevel(level);
    final correct = chosenIndex == question.correctIndex;

    return Container(
      color: Colors.black.withValues(alpha: 0.72),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.fromLTRB(32, 26, 32, 28),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E1B),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: feedback
                  ? (correct ? AppColors.levelI : AppColors.levelIV).withValues(
                      alpha: 0.8,
                    )
                  : style.color.withValues(alpha: 0.8),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    (feedback
                            ? (correct ? AppColors.levelI : AppColors.levelIV)
                            : style.color)
                        .withValues(alpha: 0.25),
                blurRadius: 48,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: style.color,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'KEPUTUSAN PETUGAS · LEVEL ${style.roman} ${style.label}',
                      style: const TextStyle(
                        color: Color(0xFF151513),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (!feedback)
                    Row(
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          color: Colors.white70,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$secondsLeft dtk',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 20),
              if (!feedback) ...[
                Text(
                  question.prompt,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 22),
                for (var i = 0; i < question.options.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _OptionButton(
                      letter: String.fromCharCode(65 + i),
                      text: question.options[i],
                      onTap: () => onChoose(i),
                    ),
                  ),
              ] else ...[
                Row(
                  children: [
                    Icon(
                      correct
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      color: correct ? AppColors.levelI : AppColors.levelIV,
                      size: 46,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            correct
                                ? 'BENAR! +300 poin'
                                : timedOut
                                ? 'WAKTU HABIS'
                                : 'BELUM TEPAT',
                            style: TextStyle(
                              color: correct
                                  ? AppColors.levelI
                                  : AppColors.levelIV,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                          if (!correct)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'Jawaban benar: ${question.correctOption}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w600,
                                  height: 1.3,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  question.explanation,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Sumber: ${question.sourceLabel}',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 13,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onContinue,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('LANJUT GONCANG'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF151513),
                      backgroundColor: AppColors.amber,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 14,
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionButton extends StatefulWidget {
  final String letter;
  final String text;
  final VoidCallback onTap;

  const _OptionButton({
    required this.letter,
    required this.text,
    required this.onTap,
  });

  @override
  State<_OptionButton> createState() => _OptionButtonState();
}

class _OptionButtonState extends State<_OptionButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: _hover ? const Color(0xFF34342F) : const Color(0xFF282824),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 62),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.amber,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    widget.letter,
                    style: const TextStyle(
                      color: Color(0xFF151513),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    widget.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
