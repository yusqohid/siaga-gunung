import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Satu partikel abu yang naik dari kawah.
class AshParticle {
  double x; // 0..1 lebar layar
  double y; // 0..1 tinggi layar (0 atas)
  double speed; // unit layar per detik
  double size;
  double wobble;
  double phase;

  AshParticle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.wobble,
    required this.phase,
  });
}

List<AshParticle> createAshParticles(int count, {int seed = 7}) {
  final rng = math.Random(seed);
  return List.generate(count, (_) {
    return AshParticle(
      x: rng.nextDouble(),
      y: rng.nextDouble(),
      speed: 0.05 + rng.nextDouble() * 0.16,
      size: 1.5 + rng.nextDouble() * 4.5,
      wobble: 0.02 + rng.nextDouble() * 0.05,
      phase: rng.nextDouble() * math.pi * 2,
    );
  });
}

void advanceAshParticles(
  List<AshParticle> particles,
  double dt, {
  required double intensity,
  required double time,
  required double heat,
}) {
  final speedFactor = 0.35 + intensity * 1.3 + heat * 0.9;
  for (final p in particles) {
    p.y -= p.speed * dt * speedFactor;
    if (p.y < -0.05) {
      p.y = 1.05;
    }
  }
}

/// Partikel abu + pendaran kawah. Jumlah aktif naik seiring level.
class AshPainter extends CustomPainter {
  final List<AshParticle> particles;
  final double heat; // 0..1 (level-1)/3
  final double time;
  final int activeCount;

  const AshPainter({
    required this.particles,
    required this.heat,
    required this.time,
    required this.activeCount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Pendaran hangat dari bawah tengah (kawah).
    final glowRadius = math.max(size.width, size.height) * 0.55;
    final glow = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0xFFFF6A1F).withValues(alpha: 0.26 * heat),
              const Color(0xFFFF6A1F).withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width / 2, size.height * 0.62),
              radius: glowRadius,
            ),
          );
    canvas.drawRect(Offset.zero & size, glow);

    final count = math.min(activeCount, particles.length);
    for (var i = 0; i < count; i++) {
      final p = particles[i];
      final sway = math.sin(time * 1.6 + p.phase) * p.wobble;
      final dx = (p.x + sway) * size.width;
      final dy = p.y * size.height;
      final alpha = (0.18 + 0.45 * heat + 0.2 * (i % 3) / 3).clamp(0.0, 0.85);
      final paint = Paint()
        ..color = Color.lerp(
          const Color(0xFFD8D8D2),
          const Color(0xFFFFB066),
          heat * 0.65,
        )!.withValues(alpha: alpha);
      canvas.drawCircle(Offset(dx, dy), p.size * (0.7 + heat * 0.9), paint);
    }
  }

  @override
  bool shouldRepaint(covariant AshPainter oldDelegate) => true;
}
