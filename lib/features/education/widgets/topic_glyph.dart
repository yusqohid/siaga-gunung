import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/education_models.dart';

/// Hand-drawn topic marks in the same 24×24 stroke language as [NavGlyphIcon].
class TopicGlyphIcon extends StatelessWidget {
  final TopicGlyph glyph;
  final double size;
  final Color color;

  const TopicGlyphIcon({
    super.key,
    required this.glyph,
    required this.color,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TopicGlyphPainter(glyph: glyph, color: color),
      ),
    );
  }
}

class _TopicGlyphPainter extends CustomPainter {
  final TopicGlyph glyph;
  final Color color;

  const _TopicGlyphPainter({required this.glyph, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()..color = color;

    switch (glyph) {
      case TopicGlyph.levels:
        const heights = [7.0, 10.5, 14.0, 17.5];
        for (var i = 0; i < 4; i++) {
          final h = heights[i];
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(3.5 + i * 4.6, 20 - h, 3.4, h),
              const Radius.circular(1.7),
            ),
            i == 3 ? fill : stroke,
          );
        }
        break;
      case TopicGlyph.hazards:
        final path = Path()
          ..moveTo(3, 19)
          ..lineTo(21, 19)
          ..lineTo(14.5, 6)
          ..lineTo(11.5, 6)
          ..close()
          ..moveTo(11.5, 6)
          ..lineTo(10.5, 3)
          ..moveTo(14.5, 6)
          ..lineTo(15.5, 3);
        canvas.drawPath(path, stroke);
        canvas.drawCircle(const Offset(12, 3.2), 1.5, fill);
        canvas.drawCircle(const Offset(17.5, 4.6), 1.1, fill);
        break;
      case TopicGlyph.ash:
        canvas.drawCircle(const Offset(12, 6.5), 3.6, stroke);
        for (var i = 0; i < 3; i++) {
          canvas.drawLine(
            Offset(6 + i * 6.0, 14),
            Offset(5.4 + i * 6.0, 18.5),
            stroke,
          );
        }
        canvas.drawCircle(const Offset(6, 9), 0.9, fill);
        canvas.drawCircle(const Offset(18, 9.6), 0.9, fill);
        canvas.drawCircle(const Offset(12, 12.4), 0.9, fill);
        break;
      case TopicGlyph.prep:
        final path = Path()
          ..moveTo(12, 3.2)
          ..lineTo(20, 7)
          ..lineTo(20, 13)
          ..quadraticBezierTo(20, 18.5, 12, 21)
          ..quadraticBezierTo(4, 18.5, 4, 13)
          ..lineTo(4, 7)
          ..close();
        canvas.drawPath(path, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(8.6, 12)
            ..lineTo(11.2, 14.6)
            ..lineTo(15.8, 9.4),
          stroke,
        );
        break;
      case TopicGlyph.during:
        canvas.drawCircle(const Offset(8, 9), 3.2, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(2.8, 20)
            ..quadraticBezierTo(3.4, 14.4, 8, 14.4)
            ..quadraticBezierTo(12.6, 14.4, 13.2, 20),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(13.4, 13.6)
            ..lineTo(21.2, 13.6)
            ..moveTo(18.6, 11)
            ..lineTo(21.2, 13.6)
            ..lineTo(18.6, 16.2),
          stroke,
        );
        break;
      case TopicGlyph.after:
        canvas.drawPath(
          Path()
            ..moveTo(20.4, 12)
            ..arcTo(
              Rect.fromCircle(center: const Offset(12, 12), radius: 8.4),
              -math.pi / 2,
              -math.pi * 1.35,
              false,
            ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(5.4, 8.4)
            ..lineTo(4.2, 13.2)
            ..lineTo(8.6, 11.4),
          stroke,
        );
        canvas.drawCircle(const Offset(12, 12), 2.2, fill);
        break;
      case TopicGlyph.bag:
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(4.5, 8, 15, 12),
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
            bottomLeft: const Radius.circular(4),
            bottomRight: const Radius.circular(4),
          ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(9, 8)
            ..lineTo(9, 5.6)
            ..quadraticBezierTo(9, 3.4, 12, 3.4)
            ..quadraticBezierTo(15, 3.4, 15, 5.6)
            ..lineTo(15, 8),
          stroke,
        );
        canvas.drawLine(const Offset(4.5, 14), const Offset(19.5, 14), stroke);
        break;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TopicGlyphPainter oldDelegate) {
    return oldDelegate.glyph != glyph || oldDelegate.color != color;
  }
}
