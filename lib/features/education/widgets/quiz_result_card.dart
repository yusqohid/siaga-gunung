import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../data/education_models.dart';

class QuizResultCard extends StatelessWidget {
  final EducationTopic topic;
  final int score;
  final int total;
  final int? previousBest;
  final VoidCallback onRetry;

  const QuizResultCard({
    super.key,
    required this.topic,
    required this.score,
    required this.total,
    required this.previousBest,
    required this.onRetry,
  });

  bool get _isPerfect => score == total;

  /// Only celebrate a genuine improvement, not the very first attempt.
  bool get _isNewBest => previousBest != null && score > previousBest!;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _isPerfect
                        ? Icons.workspace_premium_rounded
                        : Icons.school_rounded,
                    size: 20,
                    color: p.amb,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Caption(
                      _isPerfect ? 'SKOR SEMPURNA' : 'KUIS SELESAI',
                      color: p.amb,
                    ),
                  ),
                  if (_isNewBest)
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
                        'REKOR BARU',
                        style: TextStyle(
                          fontSize: 9,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$score',
                    style: TextStyle(
                      fontSize: 96,
                      fontWeight: FontWeight.w200,
                      height: 0.9,
                      letterSpacing: -5,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '/ $total',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: p.ink,
                          ),
                        ),
                        Caption('BENAR', color: p.mut),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _isPerfect
                    ? 'Seluruh soal terjawab benar. Pemahamanmu sudah kuat.'
                    : 'Baca ulang bagian yang belum tepat, lalu coba lagi kapan saja.',
                style: TextStyle(fontSize: 14, height: 1.5, color: p.mut),
              ),
              if (previousBest != null) ...[
                const SizedBox(height: 8),
                Caption(
                  'Skor terbaik tersimpan: $previousBest/$total',
                  color: p.mut,
                  fontSize: 11,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('ULANGI KUIS'),
          style: OutlinedButton.styleFrom(
            foregroundColor: p.ink,
            side: BorderSide(color: p.line),
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () {
            Share.share(
              'Saya menyelesaikan materi "${topic.title}" di SiagaGunung — '
              'skor kuis $score/$total.\n\n'
              'Materi bersumber dari ${topic.officialSource}.',
              subject: 'SiagaGunung — ${topic.title}',
            );
          },
          icon: Icon(Icons.ios_share_rounded, size: 18, color: p.mut),
          label: Text(
            'BAGIKAN HASIL',
            style: TextStyle(fontSize: 12, color: p.mut),
          ),
        ),
      ],
    );
  }
}
