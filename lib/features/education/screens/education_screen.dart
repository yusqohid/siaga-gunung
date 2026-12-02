import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../data/education_data.dart';
import '../data/education_models.dart';
import '../providers/education_providers.dart';
import '../widgets/topic_glyph.dart';

class EducationScreen extends ConsumerWidget {
  const EducationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final progress = ref.watch(educationProgressProvider);
    final visibleTopics = ref.watch(educationVisibleTopicsProvider);
    final filter = ref.watch(educationFilterProvider);
    final categories = educationCategories();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 900;
            final categoryFilters = Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in categories)
                  PillChip(
                    label: category,
                    selected: filter == category,
                    onTap: () => ref.read(educationFilterProvider.notifier).state = category,
                  ),
              ],
            );
            final topics = visibleTopics.isEmpty
                ? EmptyStateView(
                    title: 'Tidak ada materi',
                    message: filter == kEducationFilterUnfinished
                        ? 'Semua materi sudah selesai dibaca. Kerja bagus.'
                        : 'Belum ada materi pada kategori ini.',
                    action: filter == kEducationFilterUnfinished
                        ? TextButton(
                            onPressed: () => ref.read(educationFilterProvider.notifier).state = kEducationFilterAll,
                            child: const Text('LIHAT SEMUA MATERI'),
                          )
                        : null,
                  )
                : Column(
                    children: [
                      for (final topic in visibleTopics)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _TopicCard(
                            topic: topic,
                            tintIndex: EducationData.topics.indexOf(topic),
                            isCompleted: progress.isCompleted(topic.id),
                            bestScore: progress.bestScore(topic.id),
                            onTap: () => context.push('/education/${topic.id}'),
                          ),
                        ),
                    ],
                  );

            return ListView(
              padding: EdgeInsets.fromLTRB(isDesktop ? 0 : 20, 16, isDesktop ? 0 : 20, isDesktop ? 24 : 120),
              children: [
                const ScreenHeader(eyebrow: 'Edukasi &', title: 'Panduan Mitigasi'),
                const SizedBox(height: 18),
                if (isDesktop)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: [
                            _ContinueCard(progress: progress, onTap: (topic) => context.push('/education/${topic.id}')),
                            const SizedBox(height: 12),
                            _ProgressHero(progress: progress),
                          ],
                        ),
                      ),
                      const SizedBox(width: 28),
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [categoryFilters, const SizedBox(height: 14), topics],
                        ),
                      ),
                    ],
                  )
                else ...[
                  _ProgressHero(progress: progress),
                  const SizedBox(height: 16),
                  _ContinueCard(progress: progress, onTap: (topic) => context.push('/education/${topic.id}')),
                  const SizedBox(height: 18),
                  SingleChildScrollView(scrollDirection: Axis.horizontal, child: categoryFilters),
                  const SizedBox(height: 14),
                  topics,
                ],
                if (visibleTopics.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Icon(Icons.verified_user_rounded, size: 15, color: p.mut),
                      const SizedBox(width: 6),
                      Expanded(child: Caption('Materi bersumber dari PVMBG, BNPB, dan Kementerian Kesehatan RI.', color: p.mut, fontSize: 10)),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProgressHero extends StatelessWidget {
  final EducationProgress progress;

  const _ProgressHero({required this.progress});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress.completed.toDouble()),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return Text(
                  '${value.round()}',
                  style: TextStyle(
                    fontSize: 150,
                    fontWeight: FontWeight.w200,
                    height: 0.9,
                    letterSpacing: -7,
                    color: p.ink,
                  ),
                );
              },
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '/ ${progress.total}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    'MATERI\nSELESAI',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.2,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w500,
                      color: p.mut,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 8,
            child: Stack(
              children: [
                Container(color: p.line),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: progress.percentage),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return FractionallySizedBox(
                      widthFactor: value,
                      child: Container(color: p.amb),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ContinueCard extends StatelessWidget {
  final EducationProgress progress;
  final void Function(EducationTopic topic) onTap;

  const _ContinueCard({required this.progress, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final next = progress.nextTopic;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.dk,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: p.amb,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              progress.isComplete ? 'SEMUA MATERI TUNTAS' : 'LANJUTKAN BELAJAR',
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w600,
                color: AppColors.inkOnAmber,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            next?.title ?? 'Semua materi sudah kamu selesaikan.',
            style: const TextStyle(
              fontSize: 19,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          if (next != null) ...[
            const SizedBox(height: 6),
            Text(
              next.summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Colors.white.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () => onTap(next),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'LANJUT BACA',
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w600,
                        color: p.amb,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, size: 16, color: p.amb),
                  ],
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              'Materi baru akan ditambahkan secara berkala.',
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Colors.white.withValues(alpha: 0.72),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  final EducationTopic topic;
  final int tintIndex;
  final bool isCompleted;
  final int? bestScore;
  final VoidCallback onTap;

  const _TopicCard({
    required this.topic,
    required this.tintIndex,
    required this.isCompleted,
    required this.bestScore,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tints = [
      p.lime,
      p.amb.withValues(alpha: 0.3),
      p.blu.withValues(alpha: 0.45),
    ];
    final tint = tints[tintIndex % tints.length];

    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 58),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.bg,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    topic.category,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: p.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: isCompleted ? p.lime : tint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: isCompleted
                        ? Icon(Icons.check_rounded, size: 24, color: p.ink)
                        : Semantics(
                            label: topic.category,
                            child: TopicGlyphIcon(
                              glyph: topic.glyph,
                              size: 24,
                              color: p.ink,
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      topic.title,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                topic.summary,
                style: TextStyle(fontSize: 14, height: 1.45, color: p.mut),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      topic.officialSource,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 0.4,
                        color: p.mut,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (isCompleted) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: p.lime,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'SELESAI',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (bestScore != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: p.amb,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'KUIS $bestScore/${topic.quiz.length}',
                        style: const TextStyle(
                          fontSize: 10,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkOnAmber,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Icon(Icons.schedule_rounded, size: 13, color: p.mut),
                  const SizedBox(width: 4),
                  Caption(topic.readTimeMinutes),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
