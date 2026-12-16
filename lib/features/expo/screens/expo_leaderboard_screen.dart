import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../data/exhibit_config.dart';
import '../data/exhibit_models.dart';
import '../providers/expo_providers.dart';

/// Papan rekor lokal booth: top 8, lalu otomatis kembali ke layar attract.
class ExpoLeaderboardScreen extends ConsumerStatefulWidget {
  const ExpoLeaderboardScreen({super.key});

  @override
  ConsumerState<ExpoLeaderboardScreen> createState() =>
      _ExpoLeaderboardScreenState();
}

class _ExpoLeaderboardScreenState extends ConsumerState<ExpoLeaderboardScreen> {
  int _secondsLeft = ExhibitConfig.leaderboardIdle.inSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        timer.cancel();
        context.go('/expo/attract');
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(expoLeaderboardProvider);
    final lastEntry = ref.watch(expoLastEntryProvider);
    final stats = ref.watch(expoStatsProvider);

    return Theme(
      data: AppTheme.darkTheme,
      child: Scaffold(
        backgroundColor: const Color(0xFF101010),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 760;
              final compact = constraints.maxHeight < 720 || narrow;
              final pad = narrow ? 14.0 : (compact ? 24.0 : 36.0);

              return Padding(
                padding: EdgeInsets.all(pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (narrow)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PAPAN REKOR BOOTH',
                            style: TextStyle(
                              color: AppColors.amber,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${stats.totalPlays} pengunjung sudah mengguncang gunung hari ini · '
                            'otomatis kembali dalam $_secondsLeft dtk',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11.5,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => context.go('/expo/pilih'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: const BorderSide(
                                      color: Colors.white24,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                  ),
                                  child: const Text(
                                    'MAIN LAGI',
                                    style: TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  onPressed: () => context.go('/expo/attract'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.amber,
                                    foregroundColor: const Color(0xFF151513),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                    textStyle: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.4,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  child: const Text('SELESAI'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PAPAN REKOR BOOTH',
                                  style: TextStyle(
                                    color: AppColors.amber,
                                    fontSize: compact ? 30 : 40,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2,
                                    height: 1.05,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${stats.totalPlays} pengunjung sudah mengguncang gunung hari ini · '
                                  'otomatis kembali dalam $_secondsLeft dtk',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          OutlinedButton(
                            onPressed: () => context.go('/expo/pilih'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white24),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 16,
                              ),
                            ),
                            child: const Text('MAIN LAGI'),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            onPressed: () => context.go('/expo/attract'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.amber,
                              foregroundColor: const Color(0xFF151513),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 16,
                              ),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                              ),
                            ),
                            child: const Text('SELESAI'),
                          ),
                        ],
                      ),
                    SizedBox(height: compact ? 10 : 22),
                    Expanded(
                      child: entries.isEmpty
                          ? const _EmptyBoard()
                          : ListView.separated(
                              physics: narrow
                                  ? const AlwaysScrollableScrollPhysics()
                                  : const NeverScrollableScrollPhysics(),
                              itemCount: entries.length,
                              separatorBuilder: (_, _) =>
                                  SizedBox(height: narrow ? 7 : 10),
                              itemBuilder: (context, index) {
                                final entry = entries[index];
                                return _LeaderRow(
                                  rank: index + 1,
                                  entry: entry,
                                  highlight:
                                      lastEntry != null &&
                                      entry.initials == lastEntry.initials &&
                                      entry.score == lastEntry.score &&
                                      entry.achievedAt == lastEntry.achievedAt,
                                  compact: compact,
                                  narrow: narrow,
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Ketik inisial 3 huruf di layar hasil untuk masuk papan ini. '
                      'Ini simulasi edukasi — bukan sistem peringatan dini.',
                      style: TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _EmptyBoard extends StatelessWidget {
  const _EmptyBoard();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.emoji_events_outlined, color: Colors.white24, size: 64),
          SizedBox(height: 12),
          Text(
            'Belum ada skor di booth ini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Jadilah yang pertama mengguncang gunung!',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white38, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _LeaderRow extends StatelessWidget {
  final int rank;
  final LeaderEntry entry;
  final bool highlight;
  final bool compact;
  final bool narrow;

  const _LeaderRow({
    required this.rank,
    required this.entry,
    required this.highlight,
    required this.compact,
    this.narrow = false,
  });

  String _when() {
    final diff = DateTime.now().difference(entry.achievedAt);
    if (diff.inMinutes < 1) return 'baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  @override
  Widget build(BuildContext context) {
    final rankColor = switch (rank) {
      1 => AppColors.amber,
      2 => const Color(0xFFC8C8C2),
      3 => const Color(0xFFC98A52),
      _ => Colors.white38,
    };

    final decoration = BoxDecoration(
      color: highlight ? const Color(0xFF2A2718) : const Color(0xFF1B1B18),
      borderRadius: BorderRadius.circular(narrow ? 13 : 16),
      border: Border.all(
        color: highlight
            ? AppColors.amber.withValues(alpha: 0.8)
            : Colors.white12,
        width: highlight ? 2 : 1,
      ),
    );

    if (narrow) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: decoration,
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '#$rank',
                style: TextStyle(
                  color: rankColor,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            SizedBox(
              width: 62,
              child: Text(
                entry.initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.volcanoName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    '${entry.shakeSeconds.toStringAsFixed(1)} dtk · ${_when()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${entry.score} poin',
              style: const TextStyle(
                color: AppColors.amber,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 18,
        vertical: compact ? 10 : 14,
      ),
      decoration: decoration,
      child: Row(
        children: [
          SizedBox(
            width: 46,
            child: Text(
              '#$rank',
              style: TextStyle(
                color: rankColor,
                fontSize: compact ? 22 : 26,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          SizedBox(
            width: 110,
            child: Text(
              entry.initials,
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 24 : 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
              ),
            ),
          ),
          Expanded(
            child: Text(
              entry.volcanoName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60, fontSize: 15),
            ),
          ),
          Text(
            '${entry.shakeSeconds.toStringAsFixed(1)} dtk',
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
          const SizedBox(width: 22),
          SizedBox(
            width: 190,
            child: Text(
              '${entry.score} poin',
              textAlign: TextAlign.right,
              style: TextStyle(
                color: AppColors.amber,
                fontSize: compact ? 22 : 26,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 92,
            child: Text(
              _when(),
              textAlign: TextAlign.right,
              style: const TextStyle(color: Colors.white38, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
