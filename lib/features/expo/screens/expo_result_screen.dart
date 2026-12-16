import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../data/exhibit_config.dart';
import '../data/exhibit_models.dart';
import '../providers/expo_providers.dart';
import '../widgets/decision_overlay.dart';

/// Layar hasil: skor, gelar, ringkasan keputusan, inisial arcade 3 huruf.
class ExpoResultScreen extends ConsumerStatefulWidget {
  const ExpoResultScreen({super.key});

  @override
  ConsumerState<ExpoResultScreen> createState() => _ExpoResultScreenState();
}

class _ExpoResultScreenState extends ConsumerState<ExpoResultScreen> {
  String _initials = '';
  bool _saved = false;
  int _secondsLeft = ExhibitConfig.resultIdle.inSeconds;
  Timer? _idleTimer;

  @override
  void initState() {
    super.initState();
    ServicesBinding.instance.keyboard.addHandler(_onKey);
    _idleTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        timer.cancel();
        _save();
      }
    });
  }

  @override
  void dispose() {
    ServicesBinding.instance.keyboard.removeHandler(_onKey);
    _idleTimer?.cancel();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.backspace) {
      if (_initials.isNotEmpty) {
        setState(
          () => _initials = _initials.substring(0, _initials.length - 1),
        );
      }
      return false;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _save();
      return false;
    }
    final ch = event.character?.toUpperCase();
    if (ch != null && RegExp(r'^[A-Z]$').hasMatch(ch)) {
      _appendLetter(ch);
    }
    return false;
  }

  void _appendLetter(String letter) {
    if (_initials.length >= ExhibitConfig.initialsLength) return;
    setState(() => _initials = '$_initials$letter');
  }

  void _backspace() {
    if (_initials.isEmpty) return;
    setState(() => _initials = _initials.substring(0, _initials.length - 1));
  }

  Future<void> _save() async {
    if (_saved) return;
    _saved = true;
    _idleTimer?.cancel();
    final result = ref.read(expoRunResultProvider);
    if (result == null) {
      if (mounted) context.go('/expo/attract');
      return;
    }
    final code = _initials.length == ExhibitConfig.initialsLength
        ? _initials
        : ExhibitConfig.defaultInitials;
    final entry = LeaderEntry(
      initials: code,
      score: result.score,
      shakeSeconds: result.shakeSeconds,
      volcanoName: result.volcano.name,
      achievedAt: result.finishedAt,
    );
    await ref.read(expoLeaderboardProvider.notifier).add(entry);
    ref.read(expoLastEntryProvider.notifier).state = entry;
    if (mounted) context.go('/expo/papan');
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(expoRunResultProvider);
    if (result == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/expo/attract');
      });
      return Theme(
        data: AppTheme.darkTheme,
        child: const Scaffold(
          backgroundColor: Color(0xFF101010),
          body: Center(
            child: CircularProgressIndicator(color: AppColors.amber),
          ),
        ),
      );
    }

    return Theme(
      data: AppTheme.darkTheme,
      child: Scaffold(
        backgroundColor: const Color(0xFF101010),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 720;
              final pad = compact ? 24.0 : 36.0;
              return Padding(
                padding: EdgeInsets.all(pad),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 5, child: _buildLeft(result, compact)),
                    SizedBox(width: compact ? 22 : 34),
                    Expanded(flex: 6, child: _buildRight(result, compact)),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLeft(ExpoRunResult result, bool compact) {
    final level = result.volcano.realLevel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'HASIL GUNCANGAN',
          style: TextStyle(
            color: AppColors.amber,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          result.volcano.name,
          style: TextStyle(
            color: Colors.white,
            fontSize: compact ? 34 : 44,
            fontWeight: FontWeight.w800,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${result.volcano.province}'
          '${level != null ? ' · status asli hari ini: ${level.title} (${level.label})' : ''}',
          style: const TextStyle(color: Colors.white60, fontSize: 13.5),
        ),
        SizedBox(height: compact ? 16 : 24),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${result.score}',
                style: TextStyle(
                  color: AppColors.amber,
                  fontSize: compact ? 96 : 128,
                  fontWeight: FontWeight.w900,
                  height: 0.9,
                  letterSpacing: -2,
                  shadows: const [
                    Shadow(color: Color(0x55FF6A1F), blurRadius: 30),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 16),
                child: Text(
                  'POIN',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: compact ? 16 : 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            _Chip(
              label: result.title.toUpperCase(),
              icon: Icons.military_tech_rounded,
              color: AppColors.amber,
              filled: true,
            ),
            _Chip(
              label: '${result.shakeSeconds.toStringAsFixed(1)} DETIK GONCANG',
              icon: Icons.timer_outlined,
              color: Colors.white70,
            ),
            _Chip(
              label: '${result.decisionsCorrect}/3 KEPUTUSAN BENAR',
              icon: Icons.verified_outlined,
              color: Colors.white70,
            ),
          ],
        ),
        SizedBox(height: compact ? 14 : 22),
        const Text(
          'Ini simulasi edukasi — bukan sistem peringatan dini. '
          'Status gunung asli ditetapkan PVMBG dari pengamatan data seismik & visual.',
          style: TextStyle(color: Colors.white38, fontSize: 12.5, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildRight(ExpoRunResult result, bool compact) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'KEPUTUSAN PETUGAS',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          for (final answer in result.answers) _DecisionRow(answer: answer),
          SizedBox(height: compact ? 8 : 14),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: BoxDecoration(
              color: const Color(0xFF1B1B18),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TULIS INISIALMU (3 HURUF) — ATAU KETIK DARI KEYBOARD',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (var i = 0; i < ExhibitConfig.initialsLength; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _InitialSlot(
                          letter: i < _initials.length ? _initials[i] : '',
                        ),
                      ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _backspace,
                      icon: const Icon(Icons.backspace_outlined, size: 16),
                      label: const Text('HAPUS'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _LetterGrid(onLetter: _appendLetter),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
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
              Expanded(
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.emoji_events_rounded),
                  label: const Text('SIMPAN & LIHAT PAPAN REKOR'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.amber,
                    foregroundColor: const Color(0xFF151513),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Otomatis lanjut ke papan rekor dalam $_secondsLeft dtk'
            '${_initials.length < ExhibitConfig.initialsLength ? ' · tanpa 3 huruf dipakai ${ExhibitConfig.defaultInitials}' : ''}',
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _DecisionRow extends StatelessWidget {
  final DecisionAnswer answer;

  const _DecisionRow({required this.answer});

  @override
  Widget build(BuildContext context) {
    final style = ExpoLevelStyle.forLevel(answer.level);
    final color = answer.correct ? AppColors.levelI : AppColors.levelIV;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFF1B1B18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              answer.correct
                  ? Icons.check_circle_rounded
                  : Icons.cancel_rounded,
              color: color,
              size: 20,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Naik ke Level ${style.roman} — ${style.label}'
                    '${answer.timedOut ? ' (waktu habis)' : ''}',
                    style: TextStyle(
                      color: style.color,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    answer.question.correctOption,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;

  const _Chip({
    required this.label,
    required this.icon,
    required this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: filled ? color : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: filled ? color : Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: filled ? const Color(0xFF151513) : color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: filled ? const Color(0xFF151513) : color,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _InitialSlot extends StatelessWidget {
  final String letter;

  const _InitialSlot({required this.letter});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: letter.isEmpty
            ? Colors.transparent
            : AppColors.amber.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: letter.isEmpty ? Colors.white24 : AppColors.amber,
          width: 2,
        ),
      ),
      child: Text(
        letter,
        style: const TextStyle(
          color: AppColors.amber,
          fontSize: 30,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _LetterGrid extends StatelessWidget {
  final ValueChanged<String> onLetter;

  const _LetterGrid({required this.onLetter});

  @override
  Widget build(BuildContext context) {
    const letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    return Column(
      children: [
        for (var row = 0; row < 2; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = row * 13; i < (row + 1) * 13; i++)
                  _LetterButton(
                    letter: letters[i],
                    onTap: () => onLetter(letters[i]),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _LetterButton extends StatefulWidget {
  final String letter;
  final VoidCallback onTap;

  const _LetterButton({required this.letter, required this.onTap});

  @override
  State<_LetterButton> createState() => _LetterButtonState();
}

class _LetterButtonState extends State<_LetterButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 40,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _hover ? AppColors.amber : const Color(0xFF26261F),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            widget.letter,
            style: TextStyle(
              color: _hover ? const Color(0xFF151513) : Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
