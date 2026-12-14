import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Draws the Rate trend line chart with a Canvas, no chart package needed.
///
/// [progress] goes from 0 to 1 and reveals the line from left to right,
/// which gives the "drawing" animation when the range changes.
class TrendChartPainter extends CustomPainter {
  TrendChartPainter({required this.values, this.progress = 1});

  final List<double> values;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    _paintGrid(canvas, size);
    if (values.length < 2) return;

    // 1. Map each value to a point. Highest value near the top (12%),
    //    lowest value at 74% of the height, leaving room for the fill.
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final span = (high - low) == 0 ? 1.0 : high - low;

    final points = [
      for (var i = 0; i < values.length; i++)
        Offset(
          size.width * i / (values.length - 1),
          size.height * (0.12 + 0.62 * (1 - (values[i] - low) / span)),
        ),
    ];

    // 2. Build the line, then the area under it.
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    // 3. Only show the part that has been "drawn" so far.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(-8, -8, size.width * progress + 8, size.height + 16));

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.accent.withValues(alpha: 0.22),
            AppColors.accent.withValues(alpha: 0.10),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    // 4. A dot with a soft glow on the latest value.
    if (progress >= 1) {
      final last = points.last;
      canvas.drawCircle(
        last,
        11,
        Paint()..color = AppColors.accent.withValues(alpha: 0.18),
      );
      canvas.drawCircle(last, 5.5, Paint()..color = AppColors.accent);
    }
  }

  /// Three dashed horizontal guide lines.
  void _paintGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.textPrimary.withValues(alpha: 0.10)
      ..strokeWidth = 1;
    const dash = 5.0;
    const gap = 5.0;
    for (final fraction in const [0.2, 0.5, 0.8]) {
      final y = size.height * fraction;
      for (var x = 0.0; x < size.width; x += dash + gap) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + dash, size.width), y),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(TrendChartPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.progress != progress;
}
