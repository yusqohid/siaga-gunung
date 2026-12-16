import 'dart:math' as math;

import '../data/exhibit_config.dart';

/// Ringkasan satu langkah simulasi goncangan.
class ShakeTick {
  /// Level baru bila barusan naik (2, 3, atau 4); null bila tidak berubah.
  final int? levelUpTo;

  /// True saat Level IV (Awas) tercapai — permainan selesai.
  final bool finished;

  /// Kekuatan gerakan pada langkah ini, 0..1 (untuk seismograf).
  final double intensity;

  const ShakeTick({this.levelUpTo, this.finished = false, this.intensity = 0});
}

/// Mesin inti "Goncang Gunung": akumulasi gerakan pointer menjadi meter
/// aktivitas seismik 0–100% dengan peluruhan, ambang level, dan jeda saat
/// keputusan petugas.
///
/// Fungsi murni tanpa Flutter agar mudah diuji.
class ShakeEngine {
  ShakeEngine({
    this.pxPerPercent = ExhibitConfig.pxPerPercent,
    this.decayPerSecond = ExhibitConfig.decayPerSecond,
    this.keyPressPx = ExhibitConfig.keyPressPx,
  });

  final double pxPerPercent;
  final double decayPerSecond;
  final double keyPressPx;

  double _meter = 0; // 0..100
  double _pendingPx = 0;
  double _shakeSeconds = 0;
  int _level = 1;
  bool _paused = false;
  bool _finished = false;
  double _lastIntensity = 0;

  double get meter => _meter;
  double get shakeSeconds => _shakeSeconds;
  int get level => _level;
  bool get paused => _paused;
  bool get finished => _finished;

  /// Lantai meter agar level yang sudah dicapai tidak turun lagi.
  double get _floor {
    switch (_level) {
      case 2:
        return ExhibitConfig.level2Threshold;
      case 3:
        return ExhibitConfig.level3Threshold;
      case 4:
        return ExhibitConfig.level4Threshold;
      default:
        return 0;
    }
  }

  /// Tambah jarak gerakan pointer (piksel, nilai absolut).
  void addPointerDistance(double px) {
    if (_paused || _finished) return;
    _pendingPx += px.abs();
  }

  /// Fallback tombol panah/spasi/klik berulang.
  void addKeyPress() {
    if (_paused || _finished) return;
    _pendingPx += keyPressPx;
  }

  /// Majukan simulasi sebanyak [dt] detik.
  ShakeTick tick(double dt) {
    if (dt <= 0) {
      return const ShakeTick();
    }
    if (_paused || _finished) {
      return const ShakeTick(intensity: 0);
    }

    final delta = _pendingPx;
    _pendingPx = 0;

    final gain = delta / pxPerPercent;
    final decay = decayPerSecond * dt;
    _meter = math.min(
      ExhibitConfig.level4Threshold,
      math.max(_floor, _meter + gain - decay),
    );

    _shakeSeconds += dt;

    // Kekuatan gerakan: jarak per detik dinormalisasi ke 0..1.
    final pxPerSecond = delta / dt;
    final intensity = (pxPerSecond / 2600.0).clamp(0.0, 1.0);
    // Sedikit riak dasar saat pemain sedang menggoncang pelan.
    _lastIntensity = intensity;

    int? levelUp;
    if (_level == 1 && _meter >= ExhibitConfig.level2Threshold) {
      _level = 2;
      _meter = ExhibitConfig.level2Threshold;
      levelUp = 2;
    } else if (_level == 2 && _meter >= ExhibitConfig.level3Threshold) {
      _level = 3;
      _meter = ExhibitConfig.level3Threshold;
      levelUp = 3;
    } else if (_level == 3 && _meter >= ExhibitConfig.level4Threshold) {
      _level = 4;
      _meter = ExhibitConfig.level4Threshold;
      levelUp = 4;
    }

    if (levelUp != null) {
      if (levelUp == 4) {
        _finished = true;
      } else {
        _paused = true;
      }
      return ShakeTick(
        levelUpTo: levelUp,
        finished: _finished,
        intensity: intensity,
      );
    }
    return ShakeTick(intensity: intensity);
  }

  /// Lanjutkan goncangan setelah pemain menjawab keputusan.
  void resume() {
    if (_finished) return;
    _paused = false;
  }

  /// Kekuatan gerakan terakhir (0..1) untuk animasi getaran.
  double get lastIntensity => _lastIntensity;
}
