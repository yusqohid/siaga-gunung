import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_gunung/features/expo/data/exhibit_config.dart';
import 'package:siaga_gunung/features/expo/domain/shake_engine.dart';

ShakeEngine _engine() => ShakeEngine();

void main() {
  test('meter naik dari jarak pointer dan meluruh saat berhenti', () {
    final engine = _engine();
    engine.addPointerDistance(ExhibitConfig.pxPerPercent * 10);
    engine.tick(0.1);
    expect(engine.meter, closeTo(10 - ExhibitConfig.decayPerSecond * 0.1, 0.01));

    final before = engine.meter;
    engine.tick(0.1); // tanpa gerakan → meluruh
    expect(engine.meter, lessThan(before));
    expect(engine.meter, greaterThanOrEqualTo(0));
  });

  test('meter tidak pernah turun di bawah level yang sudah dicapai', () {
    final engine = _engine();
    engine.addPointerDistance(ExhibitConfig.pxPerPercent * 30);
    final tick = engine.tick(0.05);
    expect(tick.levelUpTo, 2);
    expect(engine.level, 2);
    expect(engine.paused, isTrue);

    engine.resume();
    engine.tick(5); // berhenti lama
    expect(engine.meter, greaterThanOrEqualTo(ExhibitConfig.level2Threshold));
    expect(engine.level, 2);
  });

  test('level naik berurutan II, III, lalu IV dan finished di IV', () {
    final engine = _engine();
    final levels = <int>[];

    // Level II
    engine.addPointerDistance(ExhibitConfig.pxPerPercent * 40);
    var tick = engine.tick(0.01);
    expect(tick.levelUpTo, 2);
    expect(tick.finished, isFalse);
    levels.add(tick.levelUpTo!);
    engine.resume();

    // Level III
    engine.addPointerDistance(ExhibitConfig.pxPerPercent * 80);
    tick = engine.tick(0.01);
    expect(tick.levelUpTo, 3);
    levels.add(tick.levelUpTo!);
    engine.resume();

    // Level IV
    engine.addPointerDistance(ExhibitConfig.pxPerPercent * 120);
    tick = engine.tick(0.01);
    expect(tick.levelUpTo, 4);
    expect(tick.finished, isTrue);
    expect(engine.finished, isTrue);
    levels.add(tick.levelUpTo!);

    expect(levels, [2, 3, 4]);
    expect(engine.level, 4);
    expect(engine.meter, ExhibitConfig.level4Threshold);
  });

  test('saat pause (keputusan petugas) input dan waktu tidak dihitung', () {
    final engine = _engine();
    engine.addPointerDistance(ExhibitConfig.pxPerPercent * 30);
    engine.tick(0.01);
    expect(engine.paused, isTrue);

    final secondsAtPause = engine.shakeSeconds;
    final meterAtPause = engine.meter;
    engine.addPointerDistance(99999);
    final tick = engine.tick(3.0);
    expect(tick.levelUpTo, isNull);
    expect(engine.meter, meterAtPause);
    expect(engine.shakeSeconds, secondsAtPause);
  });

  test('fallback tombol (addKeyPress) menambah meter', () {
    final engine = _engine();
    for (var i = 0; i < 20; i++) {
      engine.addKeyPress();
    }
    engine.tick(0.01);
    expect(engine.meter, greaterThan(1));
  });

  test('dt <= 0 tidak mengubah apa pun', () {
    final engine = _engine();
    engine.addPointerDistance(500);
    final tick = engine.tick(0);
    expect(tick.levelUpTo, isNull);
    expect(engine.meter, 0);
  });

  test('intensity mengikuti kecepatan gerakan (0..1)', () {
    final engine = _engine();
    engine.addPointerDistance(2600 * 0.05); // 2600 px/detik
    final fast = engine.tick(0.05);
    expect(fast.intensity, closeTo(1.0, 0.05));

    engine.resume();
    engine.addPointerDistance(100 * 0.05);
    final slow = engine.tick(0.05);
    expect(slow.intensity, lessThan(0.3));
  });
}
