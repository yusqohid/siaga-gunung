import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../data/exhibit_assets.dart';
import '../data/exhibit_config.dart';
import '../providers/expo_providers.dart';

/// Pilih gunung panggung (5 gunung dengan bundel offline).
class ExpoVolcanoPickScreen extends ConsumerStatefulWidget {
  const ExpoVolcanoPickScreen({super.key});

  @override
  ConsumerState<ExpoVolcanoPickScreen> createState() =>
      _ExpoVolcanoPickScreenState();
}

class _ExpoVolcanoPickScreenState extends ConsumerState<ExpoVolcanoPickScreen> {
  Timer? _idleTimer;

  @override
  void initState() {
    super.initState();
    _armIdle();
  }

  void _armIdle() {
    _idleTimer?.cancel();
    _idleTimer = Timer(ExhibitConfig.pickIdle, () {
      if (mounted) context.go('/expo/attract');
    });
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bundleAsync = ref.watch(expoBundleProvider);

    return Theme(
      data: AppTheme.darkTheme,
      child: Scaffold(
        backgroundColor: const Color(0xFF101010),
        body: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _armIdle(),
          onPointerHover: (_) => _armIdle(),
          child: SafeArea(
            child: bundleAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.amber),
              ),
              error: (err, _) => Center(
                child: Text(
                  'Gagal memuat aset: $err',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              data: (bundle) => _buildContent(bundle),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(ExpoBundle bundle) {
    final stages = bundle.stageList;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 720;
        final cross = constraints.maxWidth >= 1100 ? 3 : 2;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 28 : 40,
            compact ? 14 : 22,
            compact ? 28 : 40,
            compact ? 12 : 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.go('/expo/attract'),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white70,
                    ),
                    tooltip: 'Kembali',
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PILIH GUNUNGMU',
                          style: TextStyle(
                            color: AppColors.amber,
                            fontSize: compact ? 30 : 38,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Status di bawah ini data asli hari ini (snapshot offline · sumber PVMBG/MAGMA Indonesia).',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white60, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 12 : 18),
              Expanded(
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: stages.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cross,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: compact ? 2.15 : 1.7,
                  ),
                  itemBuilder: (context, index) =>
                      _StageCard(asset: stages[index]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StageCard extends StatefulWidget {
  final ExpoStageAsset asset;

  const _StageCard({required this.asset});

  @override
  State<_StageCard> createState() => _StageCardState();
}

class _StageCardState extends State<_StageCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final volcano = widget.asset.volcano;
    final level = volcano.realLevel;
    final color = level?.color ?? AppColors.amber;
    final levelText = level == null
        ? 'Status belum tersedia'
        : 'Status asli hari ini: ${level.title} — ${level.label}';

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        transform: Matrix4.translationValues(0, _hover ? -4 : 0, 0),
        decoration: BoxDecoration(
          color: _hover ? const Color(0xFF26261F) : const Color(0xFF1D1D1A),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: _hover ? AppColors.amber : Colors.white12,
            width: _hover ? 2 : 1,
          ),
          boxShadow: _hover
              ? [
                  BoxShadow(
                    color: AppColors.amber.withValues(alpha: 0.22),
                    blurRadius: 26,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => context.go('/expo/goncang/${volcano.id}'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          volcano.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: color.withValues(alpha: 0.8),
                          ),
                        ),
                        child: Text(
                          level?.title ?? '—',
                          style: TextStyle(
                            color: color,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${volcano.elevationMeters} m · ${volcano.province}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                  const Spacer(),
                  Text(
                    levelText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: level == null ? Colors.white54 : color,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.vibration_rounded,
                        color: AppColors.amber,
                        size: 18,
                      ),
                      const SizedBox(width: 7),
                      const Text(
                        'KLIK UNTUK GONCANG',
                        style: TextStyle(
                          color: AppColors.amber,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: AppColors.amber.withValues(
                            alpha: _hover ? 1 : 0.18,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: _hover
                              ? const Color(0xFF151513)
                              : AppColors.amber,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
