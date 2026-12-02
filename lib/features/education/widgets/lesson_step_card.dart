import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../data/education_models.dart';

/// Renders a single [LessonStep] using the visual language of the rest of
/// the app: flat cards, amber accents, and hand-rolled transitions.
class LessonStepCard extends StatelessWidget {
  final LessonStep step;

  const LessonStepCard({super.key, required this.step});

  @override
  Widget build(BuildContext context) {
    switch (step.kind) {
      case StepKind.hook:
        return _HookCard(body: step.body);
      case StepKind.point:
        return _PointCard(step: step);
      case StepKind.reveal:
        return _RevealCard(step: step);
      case StepKind.action:
        return _ActionCard(step: step);
      case StepKind.warn:
        return _WarnCard(body: step.body);
    }
  }
}

class _HookCard extends StatelessWidget {
  final String body;

  const _HookCard({required this.body});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: p.dk,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: p.amb,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            body,
            style: const TextStyle(
              fontSize: 26,
              height: 1.25,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.3,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _PointCard extends StatelessWidget {
  final LessonStep step;

  const _PointCard({required this.step});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (step.title != null) ...[
            Text(
              step.title!,
              style: TextStyle(
                fontSize: 22,
                height: 1.2,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            step.body,
            style: TextStyle(fontSize: 15, height: 1.55, color: p.ink),
          ),
        ],
      ),
    );
  }
}

class _RevealCard extends StatelessWidget {
  final LessonStep step;

  const _RevealCard({required this.step});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (step.title != null) ...[
            Text(
              step.title!,
              style: TextStyle(
                fontSize: 20,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 6),
          ],
          Text(
            step.body,
            style: TextStyle(fontSize: 14, height: 1.45, color: p.mut),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < step.reveals.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            RevealTile(item: step.reveals[i]),
          ],
        ],
      ),
    );
  }
}

/// Collapsed-by-default row that reveals its explanation on tap.
class RevealTile extends StatefulWidget {
  final RevealItem item;

  const RevealTile({super.key, required this.item});

  @override
  State<RevealTile> createState() => _RevealTileState();
}

class _RevealTileState extends State<RevealTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Semantics(
      button: true,
      expanded: _expanded,
      label: widget.item.label,
      child: Material(
        color: p.bg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _expanded = !_expanded),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _expanded ? p.amb : Colors.transparent,
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.item.label,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: p.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 22,
                          color: p.mut,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 220),
                  sizeCurve: Curves.easeOutCubic,
                  crossFadeState: _expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      widget.item.value,
                      style: TextStyle(fontSize: 14, height: 1.5, color: p.mut),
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

class _ActionCard extends StatelessWidget {
  final LessonStep step;

  const _ActionCard({required this.step});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (step.title != null) ...[
            Text(
              step.title!,
              style: TextStyle(
                fontSize: 20,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 6),
          ],
          Text(
            step.body,
            style: TextStyle(fontSize: 14, height: 1.45, color: p.mut),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < step.actions.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.amb,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1,
                        color: AppColors.inkOnAmber,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      step.actions[i],
                      style: TextStyle(fontSize: 15, height: 1.5, color: p.ink),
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

class _WarnCard extends StatelessWidget {
  final String body;

  const _WarnCard({required this.body});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.dk,
        borderRadius: BorderRadius.circular(24),
        border: Border(left: BorderSide(color: p.amb, width: 3)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 18, 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: 20,
              color: p.amb,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                body,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
