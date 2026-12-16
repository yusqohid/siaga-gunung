import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../terrain3d/domain/terrain_models.dart';
import '../../terrain3d/widgets/terrain_painter.dart';
import '../data/decision_bank.dart';
import '../data/exhibit_assets.dart';
import '../data/exhibit_config.dart';
import '../data/exhibit_models.dart';
import '../domain/expo_scoring.dart';
import '../domain/shake_engine.dart';
import '../providers/expo_providers.dart';
import '../widgets/ash_painter.dart';
import '../widgets/decision_overlay.dart';
import '../widgets/seismograph_painter.dart';

enum _Phase { shaking, decision, feedback, horizon }

/// Layar inti pameran: goncang gunung 3D, seismograf, keputusan petugas.
class ExpoShakeScreen extends ConsumerStatefulWidget {
  final String volcanoId;

  const ExpoShakeScreen({super.key, required this.volcanoId});

  @override
  ConsumerState<ExpoShakeScreen> createState() => _ExpoShakeScreenState();
}

class _ExpoShakeScreenState extends ConsumerState<ExpoShakeScreen>
    with SingleTickerProviderStateMixin {
  static const _baseCamera = TerrainCamera(
    yaw: -0.62,
    pitch: 0.62,
    zoom: 1.12,
    exaggeration: 1.75,
  );

  final ShakeEngine _engine = ShakeEngine();
  late final Ticker _ticker;
  final FocusNode _focusNode = FocusNode();

  ExpoStageAsset? _asset;
  String? _loadError;

  Duration? _lastElapsed;
  double _time = 0;

  _Phase _phase = _Phase.shaking;
  int _questionLevel = 2;
  DecisionQuestion? _question;
  int? _chosenIndex;
  bool _timedOut = false;
  bool _feedbackClosed = false;
  int _secondsLeft = ExhibitConfig.decisionWindowSeconds;
  final List<DecisionAnswer> _answers = [];

  Timer? _decisionTimer;
  Timer? _feedbackTimer;
  Timer? _horizonTimer;
  double _horizonElapsed = 0;

  final List<double> _samples = List<double>.filled(160, 0, growable: true);
  final List<AshParticle> _ash = createAshParticles(110);
  double _lastIntensity = 0;

  final Map<int, ExpoTerrainShape> _shapes = {};

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    ServicesBinding.instance.keyboard.addHandler(_onKeyEvent);
    _loadAsset();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _decisionTimer?.cancel();
    _feedbackTimer?.cancel();
    _horizonTimer?.cancel();
    ServicesBinding.instance.keyboard.removeHandler(_onKeyEvent);
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadAsset() async {
    try {
      final bundle = await ref.read(expoBundleProvider.future);
      final stages = bundle.stageList;
      final asset =
          bundle.stages[widget.volcanoId] ??
          (stages.isEmpty ? null : stages.first);
      if (!mounted) return;
      if (asset == null) {
        setState(() => _loadError = 'Aset gunung panggung tidak ditemukan.');
        return;
      }
      setState(() => _asset = asset);
    } catch (err) {
      if (!mounted) return;
      setState(() => _loadError = 'Gagal memuat aset pameran: $err');
    }
  }

  ExpoTerrainShape _shapeFor(int level) {
    return _shapes.putIfAbsent(level, () {
      final heat = ((level - 1) / 3).clamp(0.0, 1.0);
      return buildExpoTerrainShape(_asset!, isDark: true, heat: heat);
    });
  }

  // --- input ------------------------------------------------------------

  bool _onKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent && _phase == _Phase.shaking) {
      final key = event.logicalKey;
      if (key == LogicalKeyboardKey.arrowLeft ||
          key == LogicalKeyboardKey.arrowRight ||
          key == LogicalKeyboardKey.space) {
        _engine.addKeyPress();
      }
    }
    return false;
  }

  void _onPointerDelta(Offset delta) {
    if (_phase != _Phase.shaking) return;
    _engine.addPointerDistance(delta.dx.abs() + delta.dy.abs() * 0.35);
  }

  // --- loop -------------------------------------------------------------

  void _onTick(Duration elapsed) {
    final previous = _lastElapsed;
    _lastElapsed = elapsed;
    if (previous == null) return;
    final dt = ((elapsed - previous).inMicroseconds / 1e6).clamp(0.0, 0.1);
    if (dt <= 0) return;
    _time += dt;

    if (_asset != null) {
      switch (_phase) {
        case _Phase.shaking:
          final tick = _engine.tick(dt);
          _lastIntensity = tick.intensity;
          _pushSample(_waveform());
          if (tick.levelUpTo != null) {
            _handleLevelUp(tick.levelUpTo!);
          }
          break;
        case _Phase.horizon:
          _horizonElapsed += dt;
          _lastIntensity = 1;
          _pushSample(_waveform());
          break;
        case _Phase.decision:
        case _Phase.feedback:
          _lastIntensity = 0;
          _pushSample(0);
          break;
      }

      advanceAshParticles(
        _ash,
        dt,
        intensity: _lastIntensity,
        time: _time,
        heat: ((_engine.level - 1) / 3).clamp(0.0, 1.0),
      );
    }

    if (mounted) setState(() {});
  }

  double _waveform() {
    final level = _engine.level;
    if (_phase == _Phase.horizon) {
      final decay = (1 - _horizonElapsed / 4.2).clamp(0.0, 1.0);
      final amp = (0.35 + 0.65 * decay) * 0.95;
      return math.sin(_time * 47.0) *
          amp *
          (0.55 + 0.45 * math.sin(_time * 17.3));
    }
    final base = 0.05 + _lastIntensity * 0.95;
    final amp = base * (0.32 + 0.2 * level);
    return math.sin(_time * 44.0) * amp * (0.6 + 0.4 * math.sin(_time * 12.7));
  }

  void _pushSample(double value) {
    _samples.removeAt(0);
    _samples.add(value.clamp(-1.0, 1.0));
  }

  // --- keputusan petugas ------------------------------------------------

  void _handleLevelUp(int level) {
    setState(() {
      _questionLevel = level;
      _question = DecisionBank.forLevel(level);
      _chosenIndex = null;
      _timedOut = false;
      _feedbackClosed = false;
      _secondsLeft = ExhibitConfig.decisionWindowSeconds;
      _phase = _Phase.decision;
    });
    _decisionTimer?.cancel();
    _decisionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        timer.cancel();
        _submitAnswer(null, timedOut: true);
      }
    });
  }

  void _submitAnswer(int? index, {bool timedOut = false}) {
    if (_phase != _Phase.decision) return;
    final question = _question;
    if (question == null) return;
    _decisionTimer?.cancel();
    final correct = index != null && index == question.correctIndex;
    setState(() {
      _chosenIndex = index;
      _timedOut = timedOut;
      _phase = _Phase.feedback;
      _answers.add(
        DecisionAnswer(
          level: _questionLevel,
          question: question,
          chosenIndex: index,
          correct: correct,
          timedOut: timedOut,
        ),
      );
    });
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(ExhibitConfig.decisionFeedbackDuration, () {
      if (!mounted || _phase != _Phase.feedback) return;
      _continueAfterFeedback();
    });
  }

  void _continueAfterFeedback() {
    if (_phase != _Phase.feedback || _feedbackClosed) return;
    _feedbackClosed = true;
    _feedbackTimer?.cancel();
    if (_engine.finished) {
      _enterHorizon();
      return;
    }
    setState(() {
      _phase = _Phase.shaking;
      _question = null;
      _chosenIndex = null;
    });
    _engine.resume();
  }

  void _enterHorizon() {
    _horizonTimer?.cancel();
    setState(() {
      _phase = _Phase.horizon;
      _horizonElapsed = 0;
    });
    _horizonTimer = Timer(ExhibitConfig.horizonHold, _finish);
  }

  void _finish() {
    if (!mounted) return;
    final asset = _asset;
    if (asset == null) return;
    final correct = _answers.where((a) => a.correct).length;
    final score = expoScore(
      decisionsCorrect: correct,
      shakeSeconds: _engine.shakeSeconds,
    );
    final result = ExpoRunResult(
      volcano: asset.volcano,
      answers: List.unmodifiable(_answers),
      shakeSeconds: _engine.shakeSeconds,
      score: score,
      title: expoTitle(score),
      finishedAt: DateTime.now(),
    );
    ref.read(expoRunResultProvider.notifier).state = result;
    ref.read(expoStatsProvider.notifier).recordPlay(asset.volcano.id);
    context.go('/expo/hasil');
  }

  // --- render -----------------------------------------------------------

  TerrainCamera _cameraForFrame() {
    final level = _engine.level;
    double amp;
    switch (_phase) {
      case _Phase.shaking:
        amp = (0.0018 + 0.0055 * (level - 1)) * (0.3 + 0.7 * _lastIntensity);
        break;
      case _Phase.horizon:
        final decay = (1 - _horizonElapsed / 4.2).clamp(0.0, 1.0);
        amp = 0.004 + 0.02 * decay;
        break;
      default:
        amp = 0.0;
    }
    final yaw =
        _baseCamera.yaw +
        math.sin(_time * 0.22) * 0.16 +
        math.sin(_time * 43.0) * amp;
    final pitch = _baseCamera.pitch + math.sin(_time * 57.0 + 1.3) * amp;
    final zoom = _baseCamera.zoom * (1 + math.sin(_time * 31.0) * amp * 1.3);
    return _baseCamera.copyWith(yaw: yaw, pitch: pitch, zoom: zoom);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.darkTheme,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0D0B),
        body: LayoutBuilder(
          builder: (context, constraints) {
            if (_loadError != null) return _buildError(_loadError!);
            if (_asset == null) return _buildLoading();
            return _buildStage(constraints);
          },
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.amber),
          SizedBox(height: 18),
          Text(
            'Menyiapkan gunung…',
            style: TextStyle(color: Colors.white70, fontSize: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.levelII,
              size: 48,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => context.go('/expo/attract'),
              child: const Text('KEMBALI'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStage(BoxConstraints constraints) {
    final asset = _asset!;
    final level = _engine.level;
    final style = ExpoLevelStyle.forLevel(level);
    final shape = _shapeFor(_phase == _Phase.horizon ? 4 : level);
    final heat = ((level - 1) / 3).clamp(0.0, 1.0);
    final camera = _cameraForFrame();
    final narrow = constraints.maxWidth < 700;
    final compact = constraints.maxHeight < 720 || narrow;
    final stride = _lastIntensity > 0.55 ? 2 : 1;
    final seismoHeight = narrow ? 68.0 : (compact ? 84.0 : 104.0);

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerHover: (e) => _onPointerDelta(e.delta),
      onPointerMove: (e) => _onPointerDelta(e.delta),
      onPointerDown: (_) {
        if (_phase == _Phase.shaking) _engine.addKeyPress();
      },
      child: Focus(
        focusNode: _focusNode,
        autofocus: true,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: TerrainPainter(
                  geometry: shape.geometry,
                  camera: camera,
                  drape: shape.drape,
                  isDark: true,
                  showKrb: true,
                  stride: stride,
                ),
              ),
            ),
            IgnorePointer(
              child: CustomPaint(
                painter: AshPainter(
                  particles: _ash,
                  heat: _phase == _Phase.horizon ? 1.0 : heat,
                  time: _time,
                  activeCount: 14 + (level - 1) * 30,
                ),
              ),
            ),
            // Vignette agar HUD terbaca.
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xB3000000),
                      Color(0x00000000),
                      Color(0x00000000),
                      Color(0xB3000000),
                    ],
                    stops: [0.0, 0.22, 0.68, 1.0],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: compact ? 8 : 18,
                    left: narrow ? 8 : 18,
                    right: narrow ? 8 : 18,
                    child: _buildHud(asset, style, compact, narrow),
                  ),
                  Positioned(
                    left: narrow ? 6 : 16,
                    right: narrow ? 6 : 16,
                    bottom: narrow ? 6 : 16,
                    height: seismoHeight,
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: SeismographPainter(
                          samples: _samples,
                          color: _phase == _Phase.horizon
                              ? AppColors.levelIV
                              : style.color,
                          level: level,
                        ),
                      ),
                    ),
                  ),
                  if (_phase == _Phase.shaking && _engine.meter < 6)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: seismoHeight + (narrow ? 14 : 24),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: narrow ? 12 : 24,
                        ),
                        child: Center(child: _buildHint(narrow)),
                      ),
                    ),
                  if (_phase == _Phase.decision || _phase == _Phase.feedback)
                    Positioned.fill(
                      child: DecisionOverlay(
                        level: _questionLevel,
                        question: _question!,
                        secondsLeft: _secondsLeft,
                        chosenIndex: _chosenIndex,
                        feedback: _phase == _Phase.feedback,
                        timedOut: _timedOut,
                        onChoose: (index) => _submitAnswer(index),
                        onContinue: _continueAfterFeedback,
                      ),
                    ),
                  if (_phase == _Phase.horizon)
                    Positioned.fill(child: _buildHorizon()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelBadge(ExpoLevelStyle style, {required bool narrow}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: EdgeInsets.symmetric(
        horizontal: narrow ? 10 : 18,
        vertical: narrow ? 5 : 9,
      ),
      decoration: BoxDecoration(
        color: style.color,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: style.color.withValues(alpha: 0.55),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Text(
        'LEVEL ${style.roman} — ${style.label}',
        maxLines: 1,
        style: TextStyle(
          color: const Color(0xFF151513),
          fontWeight: FontWeight.w900,
          fontSize: narrow ? 12.5 : 18,
          letterSpacing: narrow ? 0.4 : 0.7,
        ),
      ),
    );
  }

  Widget _meterBar(ExpoLevelStyle style, {required double width}) {
    return Container(
      width: width,
      height: 12,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: (_engine.meter / 100).clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(
              color: style.color,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHud(
    ExpoStageAsset asset,
    ExpoLevelStyle style,
    bool compact,
    bool narrow,
  ) {
    final volcano = asset.volcano;
    final meter = _engine.meter;
    final realLevel = volcano.realLevel;
    final meta =
        '${volcano.elevationMeters} m · ${volcano.province}'
        '${realLevel != null ? ' · Status asli hari ini: ${realLevel.title} (${realLevel.label})' : ''}';

    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 34,
                height: 34,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => context.go('/expo/pilih'),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Colors.white70,
                    size: 22,
                  ),
                  tooltip: 'Batalkan',
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      volcano.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _buildLevelBadge(style, narrow: true),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Flexible(
                child: Text(
                  'AKTIVITAS SEISMIK ${meter.round()}%',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_engine.shakeSeconds.toStringAsFixed(1)} dtk',
                style: const TextStyle(
                  color: AppColors.amber,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _meterBar(style, width: double.infinity),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          onPressed: () => context.go('/expo/pilih'),
          icon: const Icon(Icons.close_rounded, color: Colors.white70),
          tooltip: 'Batalkan',
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                volcano.name,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 24 : 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _buildLevelBadge(style, narrow: false),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'AKTIVITAS SEISMIK ${meter.round()}%',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${_engine.shakeSeconds.toStringAsFixed(1)} dtk',
                  style: const TextStyle(
                    color: AppColors.amber,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            _meterBar(style, width: compact ? 220 : 260),
          ],
        ),
      ],
    );
  }

  Widget _buildHint(bool narrow) {
    final pulse = 0.65 + 0.35 * math.sin(_time * 6.0);
    return Opacity(
      opacity: pulse,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: narrow ? 14 : 26,
          vertical: narrow ? 9 : 14,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF1B1B19).withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.amber.withValues(alpha: 0.7)),
        ),
        child: Text(
          ExhibitConfig.touchUi
              ? 'GESER JARI KIRI-KANAN SEKUATNYA! (atau ketuk berulang)'
              : (narrow
                    ? 'GERAKKAN MOUSE KIRI-KANAN SEKUATNYA!'
                    : 'GERAKKAN MOUSE KIRI-KANAN SEKUATNYA!  (atau tekan ← → / SPASI)'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: narrow ? 12.5 : 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }

  Widget _buildHorizon() {
    final progress = (_horizonElapsed / 4.2).clamp(0.0, 1.0);
    final size = MediaQuery.sizeOf(context);
    final narrow = size.width < 700;

    return Container(
      color: const Color(0xFF2A0806)
          .withValues(alpha: 0.78 + 0.12 * math.sin(_time * 12)),
      alignment: Alignment.center,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(narrow ? 18 : 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 940),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: narrow ? 16 : 22,
                    vertical: narrow ? 8 : 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.levelIV,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'LEVEL IV — AWAS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: narrow ? 18 : 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: narrow ? 1.0 : 1.6,
                    ),
                  ),
                ),
                SizedBox(height: narrow ? 14 : 24),
                Text(
                  'Gunung di layar ini baru saja mencapai status tertinggi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: narrow ? 18 : 28,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: narrow ? 10 : 16),
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(
                        text: 'Ini simulasi. ',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const TextSpan(
                        text:
                            'Di dunia nyata, status gunung ditetapkan PVMBG dari pengamatan '
                            'seismik dan visual — bukan dari satu goncangan. '
                            'Saat status benar-benar naik, yang menyelamatkan adalah kesiapsiagaanmu.',
                      ),
                    ],
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: narrow ? 14 : 19,
                      height: 1.45,
                    ),
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: narrow ? 16 : 26),
                SizedBox(
                  width: math.min(360, size.width - 96),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation(AppColors.amber),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Menyiapkan hasil…',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: narrow ? 12 : 14,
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
