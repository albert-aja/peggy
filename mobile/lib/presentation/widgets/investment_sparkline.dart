import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Lightweight custom-painted sparkline chart for displaying 7-day asset price trends.
class InvestmentSparkline extends StatelessWidget {
  final List<double> data;
  final bool isPositive;
  final double height;
  final double width;
  final bool fillGradient;

  const InvestmentSparkline({
    super.key,
    required this.data,
    required this.isPositive,
    this.height = 36.0,
    this.width = 80.0,
    this.fillGradient = true,
  });

  @override
  Widget build(BuildContext context) {
    if (data.length < 2) {
      return SizedBox(
        height: height,
        width: width,
        child: Center(
          child: Container(
            height: 2,
            color: Colors.white24,
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      width: width,
      child: CustomPaint(
        painter: _SparklinePainter(
          data: data,
          lineColor: isPositive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
          fillGradient: fillGradient,
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> data;
  final Color lineColor;
  final bool fillGradient;

  _SparklinePainter({
    required this.data,
    required this.lineColor,
    required this.fillGradient,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final minVal = data.reduce((a, b) => a < b ? a : b);
    final maxVal = data.reduce((a, b) => a > b ? a : b);
    final range = (maxVal - minVal) == 0 ? 1.0 : (maxVal - minVal);

    final points = <Offset>[];
    final stepX = size.width / (data.length - 1);

    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      // Invert Y so highest price is at top
      final normalized = (data[i] - minVal) / range;
      final y = size.height - (normalized * (size.height * 0.8) + (size.height * 0.1));
      points.add(Offset(x, y));
    }

    final path = Path();
    path.moveTo(points[0].dx, points[0].dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final controlX = (p0.dx + p1.dx) / 2;
      path.cubicTo(controlX, p0.dy, controlX, p1.dy, p1.dx, p1.dy);
    }

    // Optional gradient fill under the curve
    if (fillGradient) {
      final fillPath = Path.from(path);
      fillPath.lineTo(size.width, size.height);
      fillPath.lineTo(0, size.height);
      fillPath.close();

      final fillPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          [
            lineColor.withOpacity(0.25),
            lineColor.withOpacity(0.0),
          ],
        );
      canvas.drawPath(fillPath, fillPaint);
    }

    // Draw main stroke line
    final strokePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, strokePaint);

    // Draw subtle end dot on the latest price point
    final lastPoint = points.last;
    final dotPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(lastPoint, 3.0, dotPaint);

    final dotOuterPaint = Paint()
      ..color = lineColor.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawCircle(lastPoint, 5.0, dotOuterPaint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.lineColor != lineColor;
  }
}
