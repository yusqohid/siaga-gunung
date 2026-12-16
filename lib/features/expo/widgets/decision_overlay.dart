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

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 640;
        final tight = constraints.maxHeight < 720 || narrow;
        final accent = feedback
            ? (correct ? AppColors.levelI : AppColors.levelIV)
            : style.color;

        return Container(
          color: Colors.black.withValues(alpha: 0.74),
          alignment: Alignment.center,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(narrow ? 10 : 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    narrow ? 16 : 32,
                    narrow ? 14 : 26,
                    narrow ? 16 : 32,
                    narrow ? 16 : 28,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1B),
                    borderRadius: BorderRadius.circular(narrow ? 20 : 28),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.8),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.25),
                        blurRadius: narrow ? 26 : 48,
                        spreadRadius: narrow ? 1 : 4,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: narrow ? 9 : 14,
                                vertical: narrow ? 5 : 7,
                              ),
                              decoration: BoxDecoration(
                                color: style.color,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'KEPUTUSAN PETUGAS · LEVEL ${style.roman} ${style.label}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: const Color(0xFF151513),
                                  fontWeight: FontWeight.w800,
                                  fontSize: narrow ? 9.5 : 13,
                                  letterSpacing: narrow ? 0.4 : 0.8,
                                ),
                              ),
                            ),
                          ),
                          if (!feedback) ...[
                            const SizedBox(width: 8),
                            Icon(
                              Icons.timer_outlined,
                              color: Colors.white70,
                              size: narrow ? 16 : 20,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$secondsLeft dtk',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: narrow ? 13 : 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: tight ? 12 : 20),
                      if (!feedback) ...[
                        Text(
                          question.prompt,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: narrow ? 18 : 28,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: tight ? 12 : 22),
                        for (var i = 0; i < question.options.length; i++)
                          Padding(
                            padding: EdgeInsets.only(bottom: narrow ? 7 : 10),
                            child: _OptionButton(
                              letter: String.fromCharCode(65 + i),
                              text: question.options[i],
                              narrow: narrow,
                              onTap: () => onChoose(i),
                            ),
                          ),
                      ] else ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              correct
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              color: correct
                                  ? AppColors.levelI
                                  : AppColors.levelIV,
                              size: narrow ? 32 : 46,
                            ),
                            SizedBox(width: narrow ? 10 : 14),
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
                                      fontSize: narrow ? 19 : 26,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  if (!correct)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 5),
                                      child: Text(
                                        'Jawaban benar: ${question.correctOption}',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: narrow ? 14.5 : 19,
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
                        SizedBox(height: tight ? 10 : 16),
                        Text(
                          question.explanation,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: narrow ? 14 : 19,
                            height: 1.45,
                          ),
                        ),
                        SizedBox(height: tight ? 10 : 14),
                        Text(
                          'Sumber: ${question.sourceLabel}',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: narrow ? 11 : 13,
                            letterSpacing: 0.3,
                          ),
                        ),
                        SizedBox(height: tight ? 10 : 16),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: onContinue,
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: const Text('LANJUT GONCANG'),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF151513),
                              backgroundColor: AppColors.amber,
                              padding: EdgeInsets.symmetric(
                                horizontal: narrow ? 14 : 22,
                                vertical: narrow ? 10 : 14,
                              ),
                              minimumSize: const Size(0, 40),
                              textStyle: TextStyle(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                fontSize: narrow ? 12.5 : 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OptionButton extends StatefulWidget {
  final String letter;
  final String text;
  final bool narrow;
  final VoidCallback onTap;

  const _OptionButton({
    required this.letter,
    required this.text,
    required this.onTap,
    this.narrow = false,
  });

  @override
  State<_OptionButton> createState() => _OptionButtonState();
}

class _OptionButtonState extends State<_OptionButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final narrow = widget.narrow;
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
            constraints: BoxConstraints(minHeight: narrow ? 48 : 62),
            padding: EdgeInsets.symmetric(
              horizontal: narrow ? 10 : 16,
              vertical: narrow ? 8 : 12,
            ),
            child: Row(
              children: [
                Container(
                  width: narrow ? 28 : 36,
                  height: narrow ? 28 : 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.amber,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    widget.letter,
                    style: TextStyle(
                      color: const Color(0xFF151513),
                      fontWeight: FontWeight.w800,
                      fontSize: narrow ? 14 : 18,
                    ),
                  ),
                ),
                SizedBox(width: narrow ? 10 : 14),
                Expanded(
                  child: Text(
                    widget.text,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: narrow ? 14.5 : 20,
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
