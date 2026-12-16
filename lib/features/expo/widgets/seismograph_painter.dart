import 'package:flutter/material.dart';

/// Seismograf panggung: garis getaran yang digambar dari gerakan pemain.
///
/// [samples] bernilai -1..1 (negatif ke atas), urut dari lama ke baru.
class SeismographPainter extends CustomPainter {
  final List<double> samples;
  final Color color;
  final int level;

  const SeismographPainter({
    required this.samples,
    required this.color,
    required this.level,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xCC121210);
    final radius = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(16),
    );
    canvas.drawRRect(radius, bg);

    // Garis bantu horizontal & vertikal.
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(12, y), Offset(size.width - 12, y), grid);
    }

    final mid = size.height / 2;
    final pad = 14.0;
    final width = size.width - pad * 2;
    if (samples.isEmpty || width <= 0) return;

    final trace = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final glow = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    final glowPath = Path();
    final count = samples.length;
    final stepX = width / (count - 1);
    for (var i = 0; i < count; i++) {
      final x = pad + stepX * i;
      final amp = (size.height * 0.42) * samples[i].clamp(-1.0, 1.0);
      final y = mid - amp;
      if (i == 0) {
        path.moveTo(x, y);
        glowPath.moveTo(x, y);
      } else {
        path.lineTo(x, y);
        glowPath.lineTo(x, y);
      }
    }
    canvas.drawPath(glowPath, glow);
    canvas.drawPath(path, trace);

    // Label kecil di pojok.
    final label = TextPainter(
      text: TextSpan(
        text: 'SEISMOGRAF · GETARAN PEMAIN',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.45),
          fontSize: 10,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, const Offset(16, 10));
  }

  @override
  bool shouldRepaint(covariant SeismographPainter oldDelegate) => true;
}
