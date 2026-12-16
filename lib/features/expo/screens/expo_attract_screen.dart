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
        final compact = constraints.maxHeight < 720;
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
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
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
            Positioned(
              top: 16,
              left: 18,
              child: Listener(
                onPointerDown: (_) => _startHold(),
                onPointerUp: (_) => _cancelHold(),
                onPointerCancel: (_) => _cancelHold(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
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
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'SiagaGunung · Operator: tahan 3 dtk',
                        style: TextStyle(color: Colors.white54, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (!ExhibitConfig.kioskBuild)
              Positioned(
                top: 14,
                right: 18,
                child: TextButton.icon(
                  onPressed: () => context.go('/'),
                  icon: const Icon(Icons.home_outlined, size: 18),
                  label: const Text('Ke aplikasi'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white70),
                ),
              ),
            Positioned(
              left: compact ? 36 : 56,
              top: 0,
              bottom: 0,
              width: math.min(constraints.maxWidth * 0.62, 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.amber.withValues(alpha: 0.55),
                      ),
                    ),
                    child: const Text(
                      'BOOTH PAMERAN · SIMULASI EDUKASI',
                      style: TextStyle(
                        color: AppColors.amber,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 14 : 20),
                  Text(
                    ExhibitConfig.title,
                    style: TextStyle(
                      color: AppColors.amber,
                      fontSize: compact ? 58 : 84,
                      height: 0.98,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      shadows: const [
                        Shadow(color: Color(0x66FF6A1F), blurRadius: 28),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ExhibitConfig.tagline,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 20 : 26,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: compact ? 18 : 26),
                  _IntroStep(
                    number: '1',
                    text: 'Pilih gunung, lalu GONCANG mouse kiri-kanan sekuatnya.',
                  ),
                  _IntroStep(
                    number: '2',
                    text: 'Seismograf naik → status naik Level I sampai IV.',
                  ),
                  _IntroStep(
                    number: '3',
                    text: 'Ambil 3 keputusan penyelamatan. Skormu masuk papan rekor!',
                  ),
                  SizedBox(height: compact ? 20 : 30),
                  Opacity(
                    opacity: pulse,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.amber,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.amber.withValues(alpha: 0.45),
                            blurRadius: 30,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Text(
                        'KLIK DI MANA SAJA UNTUK MULAI',
                        style: TextStyle(
                          color: Color(0xFF151513),
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 16,
              child: _buildTicker(bundle, stats.totalPlays, record, top),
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
    List<SnapshotVolcano> top,
  ) {
    final counts = [
      ('IV', bundle.countLevel('IV'), AppColors.levelIV),
      ('III', bundle.countLevel('III'), AppColors.levelIII),
      ('II', bundle.countLevel('II'), AppColors.levelII),
      ('I', bundle.countLevel('I'), AppColors.levelI),
    ];
    final names = top
        .map((v) => '${v.name} (${v.level?.label ?? '-'})')
        .join(' · ');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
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
                size: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'PANTAUAN GUNUNG API HARI INI',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(width: 14),
              for (final entry in counts)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: entry.$3,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${entry.$2} ${entry.$1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              const Spacer(),
              Text(
                '$plays pengunjung sudah mencoba',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (record != null) ...[
                const SizedBox(width: 16),
                const Icon(
                  Icons.emoji_events_rounded,
                  color: AppColors.amber,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  'REKOR ${record.score} · ${record.initials} · ${record.shakeSeconds.toStringAsFixed(1)} dtk',
                  style: const TextStyle(
                    color: AppColors.amber,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            names.isEmpty
                ? 'Data status tersimpan lokal (snapshot).'
                : '$names — data snapshot lokal, sumber PVMBG/MAGMA Indonesia.',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _IntroStep extends StatelessWidget {
  final String number;
  final String text;

  const _IntroStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFF2C2C27),
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: const TextStyle(
                color: AppColors.amber,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16.5,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
