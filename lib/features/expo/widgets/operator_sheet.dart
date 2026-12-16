import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../providers/expo_providers.dart';

/// Dialog PIN lalu menu operator booth: reset papan rekor & statistik.
Future<void> showOperatorDialog(BuildContext context, WidgetRef ref) async {
  final pin = await showDialog<bool>(
    context: context,
    builder: (context) => const _PinDialog(),
  );
  if (pin != true || !context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => const _OperatorMenuDialog(),
  );
}

class _PinDialog extends ConsumerStatefulWidget {
  const _PinDialog();

  @override
  ConsumerState<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends ConsumerState<_PinDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final expected = ref.read(expoOperatorPinProvider);
    if (_controller.text.trim() == expected) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = 'PIN salah');
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF232320),
      title: const Text('Menu Operator', style: TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Masukkan PIN operator booth.',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 8,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              letterSpacing: 8,
            ),
            decoration: InputDecoration(
              errorText: _error,
              hintText: '••••',
              hintStyle: const TextStyle(color: Colors.white24),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('BATAL'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(backgroundColor: AppColors.amber),
          child: const Text('MASUK'),
        ),
      ],
    );
  }
}

class _OperatorMenuDialog extends ConsumerWidget {
  const _OperatorMenuDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(expoStatsProvider);
    final leaderboard = ref.watch(expoLeaderboardProvider);

    return AlertDialog(
      backgroundColor: const Color(0xFF232320),
      title: const Text(
        'Operator Booth',
        style: TextStyle(color: Colors.white),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengunjung hari ini: ${stats.totalPlays} · Entri papan rekor: ${leaderboard.length}',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.home_outlined, color: Colors.white70),
            title: const Text(
              'Buka Beranda aplikasi',
              style: TextStyle(color: Colors.white),
            ),
            onTap: () {
              final router = GoRouter.of(context);
              Navigator.of(context).pop();
              router.go('/');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.emoji_events_outlined,
              color: Colors.white70,
            ),
            title: const Text(
              'Reset papan rekor',
              style: TextStyle(color: Colors.white),
            ),
            onTap: () async {
              await ref.read(expoLeaderboardProvider.notifier).reset();
              ref.read(expoLastEntryProvider.notifier).state = null;
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Papan rekor dikosongkan.')),
                );
              }
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.bar_chart_rounded, color: Colors.white70),
            title: const Text(
              'Reset statistik pengunjung',
              style: TextStyle(color: Colors.white),
            ),
            onTap: () async {
              await ref.read(expoStatsProvider.notifier).reset();
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Statistik pengunjung direset.'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('TUTUP'),
        ),
      ],
    );
  }
}
