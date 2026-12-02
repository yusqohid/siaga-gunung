import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Thin segmented bar showing how far the reader is inside a lesson.
class StepProgressBar extends StatelessWidget {
  final int count;
  final int currentIndex;
  final double height;

  const StepProgressBar({
    super.key,
    required this.count,
    required this.currentIndex,
    this.height = 3,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              height: height,
              decoration: BoxDecoration(
                color: i <= currentIndex ? p.amb : p.line,
                borderRadius: BorderRadius.circular(height),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
