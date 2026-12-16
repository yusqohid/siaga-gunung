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
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final narrow = width < 640;
        final compact = height < 720 || narrow;
        final cross = width >= 1100 ? 3 : (narrow ? 1 : 2);
        final hPad = narrow ? 14.0 : (compact ? 28.0 : 40.0);
        final vPad = narrow ? 10.0 : (compact ? 14.0 : 22.0);
        final ratio = narrow
            ? 2.35
            : (width >= 1100 ? (compact ? 2.15 : 1.7) : 1.9);

        return Padding(
          padding: EdgeInsets.fromLTRB(hPad, vPad, hPad, narrow ? 8 : 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    onPressed: () => context.go('/expo/attract'),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white70,
                    ),
                    tooltip: 'Kembali',
                    visualDensity: narrow ? VisualDensity.compact : null,
                  ),
                  if (!ExhibitConfig.kioskBuild)
                    IconButton(
                      onPressed: () => context.go('/'),
                      icon: const Icon(
                        Icons.home_outlined,
                        color: Colors.white70,
                      ),
                      tooltip: 'Beranda',
                      visualDensity: narrow ? VisualDensity.compact : null,
                    ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'PILIH GUNUNGMU',
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: AppColors.amber,
                              fontSize: narrow ? 24 : (compact ? 30 : 38),
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              height: 1.05,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Status di bawah ini data asli hari ini (snapshot offline · sumber PVMBG/MAGMA Indonesia).',
                          maxLines: narrow ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: narrow ? 11.5 : 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 8 : 18),
              Expanded(
                child: GridView.builder(
                  physics: narrow
                      ? const AlwaysScrollableScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  itemCount: stages.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cross,
                    crossAxisSpacing: narrow ? 10 : 16,
                    mainAxisSpacing: narrow ? 10 : 16,
                    childAspectRatio: ratio,
                  ),
                  itemBuilder: (context, index) =>
                      _StageCard(asset: stages[index], narrow: narrow),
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
  final bool narrow;

  const _StageCard({required this.asset, this.narrow = false});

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
              padding: EdgeInsets.fromLTRB(
                widget.narrow ? 14 : 20,
                widget.narrow ? 12 : 16,
                widget.narrow ? 14 : 20,
                widget.narrow ? 10 : 14,
              ),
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
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: widget.narrow ? 21 : 28,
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
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: widget.narrow ? 11.5 : 13,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    levelText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: level == null ? Colors.white54 : color,
                      fontSize: widget.narrow ? 12 : 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: widget.narrow ? 6 : 10),
                  Row(
                    children: [
                      Icon(
                        Icons.vibration_rounded,
                        color: AppColors.amber,
                        size: widget.narrow ? 16 : 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          ExhibitConfig.touchUi
                              ? 'TAP UNTUK GONCANG'
                              : 'KLIK UNTUK GONCANG',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.amber,
                            fontSize: widget.narrow ? 11.5 : 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      Container(
                        width: widget.narrow ? 26 : 30,
                        height: widget.narrow ? 26 : 30,
                        decoration: BoxDecoration(
                          color: AppColors.amber.withValues(
                            alpha: _hover ? 1 : 0.18,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: widget.narrow ? 15 : 18,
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
