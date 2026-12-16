import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../terrain3d/domain/terrain_models.dart';
import '../../terrain3d/widgets/terrain_painter.dart';
import '../data/exhibit_assets.dart';
import '../data/exhibit_config.dart';
import '../data/exhibit_models.dart';
import '../providers/expo_providers.dart';
import '../widgets/operator_sheet.dart';

/// Layar tarik perhatian: berputar pelan, menunggu pengunjung menyentuh.
class ExpoAttractScreen extends ConsumerStatefulWidget {
  const ExpoAttractScreen({super.key});

  @override
  ConsumerState<ExpoAttractScreen> createState() => _ExpoAttractScreenState();
}

class _ExpoAttractScreenState extends ConsumerState<ExpoAttractScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _time = 0;
  ExpoTerrainShape? _shape;
  String? _shapeKey;

  Timer? _holdTimer;
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _holdTimer?.cancel();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = elapsed;
    _time += dt;
    if (mounted) setState(() {});
  }

  ExpoTerrainShape? _previewShape(ExpoBundle bundle) {
    final asset = bundle.stages['merapi'] ?? bundle.stageList.first;
    final key = asset.volcano.id;
    if (_shapeKey != key) {
      _shapeKey = key;
      _shape = buildExpoTerrainShape(asset, isDark: true, heat: 0.18);
    }
    return _shape;
  }

  void _startHold() {
    _holding = true;
    _holdTimer?.cancel();
    _holdTimer = Timer(ExhibitConfig.operatorHoldDuration, () {
      if (!mounted || !_holding) return;
      _holding = false;
      showOperatorDialog(context, ref);
    });
  }

  void _cancelHold() {
    _holding = false;
    _holdTimer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final bundleAsync = ref.watch(expoBundleProvider);

    return Theme(
      data: AppTheme.darkTheme,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0D0B),
        body: bundleAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.amber),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                'Gagal memuat aset pameran.\n$err',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
          ),
          data: (bundle) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.go('/expo/pilih'),
            child: _buildContent(bundle),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(ExpoBundle bundle) {
    final shape = _previewShape(bundle);
    final stats = ref.watch(expoStatsProvider);
    final leaderboard = ref.watch(expoLeaderboardProvider);
    final record = leaderboard.isEmpty ? null : leaderboard.first;
    final top = bundle.topLevels(limit: 3);

    final camera = TerrainCamera(
      yaw: -0.62 + _time * 0.12,
      pitch: 0.6 + math.sin(_time * 0.3) * 0.03,
      zoom: 1.05 + math.sin(_time * 0.22) * 0.03,
      exaggeration: 1.75,
    );
    final pulse = 0.7 + 0.3 * math.sin(_time * 3.4);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final narrow = width < 700;
        final short = height < 620;
        final horizontal = narrow ? 20.0 : 48.0;
        final titleFont = narrow
            ? (width < 380 ? 34.0 : 42.0)
            : (short ? 52.0 : 76.0);

        return Stack(
          fit: StackFit.expand,
          children: [
            if (shape != null)
              IgnorePointer(
                child: CustomPaint(
                  painter: TerrainPainter(
                    geometry: shape.geometry,
                    camera: camera,
                    drape: shape.drape,
                    isDark: true,
                    showKrb: true,
                    stride: 1,
                  ),
                ),
              ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: narrow
                      ? const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xF2000000),
                            Color(0xB3000000),
                            Color(0xCC000000),
                          ],
                          stops: [0.0, 0.5, 1.0],
                        )
                      : const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Color(0xD9000000),
                            Color(0x66000000),
                            Color(0x1A000000),
                          ],
                          stops: [0.0, 0.58, 1.0],
                        ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      narrow ? 12 : 18,
                      narrow ? 8 : 14,
                      narrow ? 12 : 18,
                      0,
                    ),
                    child: Row(
                      children: [
                        Listener(
                          onPointerDown: (_) => _startHold(),
                          onPointerUp: (_) => _cancelHold(),
                          onPointerCancel: (_) => _cancelHold(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.local_fire_department_rounded,
                                  color: AppColors.amber,
                                  size: 15,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  narrow
                                      ? 'Operator'
                                      : 'SiagaGunung · Operator: tahan 3 dtk',
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (!ExhibitConfig.kioskBuild)
                          TextButton.icon(
                            onPressed: () => context.go('/'),
                            icon: const Icon(Icons.home_outlined, size: 17),
                            label: const Text('Beranda'),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white70,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              textStyle: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, viewport) {
                        return SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: viewport.maxHeight,
                            ),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontal,
                                vertical: narrow ? 10 : 18,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 880,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: narrow ? 11 : 14,
                                          vertical: narrow ? 5 : 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.amber.withValues(
                                            alpha: 0.16,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: AppColors.amber.withValues(
                                              alpha: 0.55,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          'BOOTH PAMERAN · SIMULASI EDUKASI',
                                          style: TextStyle(
                                            color: AppColors.amber,
                                            fontSize: narrow ? 10 : 12.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: narrow ? 0.9 : 1.4,
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: narrow ? 10 : 18),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          ExhibitConfig.title,
                                          maxLines: 1,
                                          softWrap: false,
                                          style: TextStyle(
                                            color: AppColors.amber,
                                            fontSize: titleFont,
                                            height: 0.98,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.5,
                                            shadows: const [
                                              Shadow(
                                                color: Color(0x66FF6A1F),
                                                blurRadius: 28,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: narrow ? 8 : 12),
                                      Text(
                                        ExhibitConfig.tagline,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: narrow
                                              ? 15
                                              : (short ? 19 : 24),
                                          height: 1.25,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      SizedBox(height: narrow ? 12 : 22),
                                      _IntroStep(
                                        number: '1',
                                        narrow: narrow,
                                        text: ExhibitConfig.touchUi
                                            ? 'Pilih gunung, lalu GESER jari kiri-kanan sekuatnya.'
                                            : 'Pilih gunung, lalu GONCANG mouse kiri-kanan sekuatnya.',
                                      ),
                                      _IntroStep(
                                        number: '2',
                                        narrow: narrow,
                                        text: 'Seismograf naik → status naik Level I sampai IV.',
                                      ),
                                      _IntroStep(
                                        number: '3',
                                        narrow: narrow,
                                        text: 'Ambil 3 keputusan penyelamatan. Skormu masuk papan rekor!',
                                      ),
                                      SizedBox(height: narrow ? 12 : 26),
                                      Opacity(
                                        opacity: pulse,
                                        child: Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: narrow ? 18 : 28,
                                            vertical: narrow ? 13 : 16,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.amber,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppColors.amber
                                                    .withValues(alpha: 0.45),
                                                blurRadius: 30,
                                                spreadRadius: 2,
                                              ),
                                            ],
                                          ),
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              'KLIK DI MANA SAJA UNTUK MULAI',
                                              maxLines: 1,
                                              softWrap: false,
                                              style: TextStyle(
                                                color: const Color(0xFF151513),
                                                fontSize: narrow ? 14.5 : 20,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 1.1,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      narrow ? 12 : 20,
                      0,
                      narrow ? 12 : 20,
                      narrow ? 10 : 16,
                    ),
                    child: _buildTicker(
                      bundle,
                      stats.totalPlays,
                      record,
                      top,
                      narrow: narrow,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTicker(
    ExpoBundle bundle,
    int plays,
    LeaderEntry? record,
    List<SnapshotVolcano> top, {
    required bool narrow,
  }) {
    final counts = [
      ('IV', bundle.countLevel('IV'), AppColors.levelIV),
      ('III', bundle.countLevel('III'), AppColors.levelIII),
      ('II', bundle.countLevel('II'), AppColors.levelII),
      ('I', bundle.countLevel('I'), AppColors.levelI),
    ];
    final names = top
        .map((v) => '${v.name} (${v.level?.label ?? '-'})')
        .join(' · ');

    Widget chip(String text, {Color? color, bool dot = false}) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 5),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          Text(
            text,
            style: TextStyle(
              color: color ?? Colors.white,
              fontSize: narrow ? 11.5 : 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: narrow ? 13 : 18,
        vertical: narrow ? 9 : 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xE61A1A17),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sensors_rounded,
                color: AppColors.amber,
                size: 17,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  'PANTAUAN GUNUNG API HARI INI',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: narrow ? 10.5 : 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: narrow ? 0.7 : 1.1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: narrow ? 9 : 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final entry in counts)
                _countChip(entry.$2, entry.$1, entry.$3),
              chip('$plays pengunjung sudah mencoba', color: Colors.white70),
              if (record != null)
                chip(
                  'REKOR ${record.score} · ${record.initials} · '
                  '${record.shakeSeconds.toStringAsFixed(1)} dtk',
                  color: AppColors.amber,
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            names.isEmpty
                ? 'Data status tersimpan lokal (snapshot).'
                : '$names — data snapshot lokal, sumber PVMBG/MAGMA Indonesia.',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white54,
              fontSize: narrow ? 10.5 : 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _countChip(int count, String roman, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(right: 5),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        Text(
          '$count $roman',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _IntroStep extends StatelessWidget {
  final String number;
  final String text;
  final bool narrow;

  const _IntroStep({
    required this.number,
    required this.text,
    this.narrow = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = narrow ? 22.0 : 26.0;
    return Padding(
      padding: EdgeInsets.only(bottom: narrow ? 6 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFF2C2C27),
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: TextStyle(
                color: AppColors.amber,
                fontSize: narrow ? 11.5 : 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(width: narrow ? 8 : 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white70,
                fontSize: narrow ? 14 : 16.5,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
