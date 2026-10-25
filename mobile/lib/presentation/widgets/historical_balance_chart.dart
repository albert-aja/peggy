import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/historical_balance.dart';

/// Interactive chart displaying historical balance trajectory curves.
///
/// Wrapped in [RepaintBoundary] to isolate dynamic canvas painting and prevent
/// continuous GPU canvas invalidation during parent feed and list scrolling.
class HistoricalBalanceChart extends StatelessWidget {
  final List<HistoricalBalancePoint> points;
  final HistoricalBalancePoint? selectedPoint;
  final Color lineColor;
  final Color accentColor;
  final ValueChanged<HistoricalBalancePoint>? onPointSelected;

  const HistoricalBalanceChart({
    super.key,
    required this.points,
    this.selectedPoint,
    this.lineColor = AppColors.darkBg,
    this.accentColor = AppColors.accent,
    this.onPointSelected,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => _handleTouch(details.localPosition, constraints.maxWidth),
          onHorizontalDragUpdate: (details) => _handleTouch(details.localPosition, constraints.maxWidth),
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: HistoricalBalanceChartPainter(
                points: points,
                selectedPoint: selectedPoint,
                lineColor: lineColor,
                accentColor: accentColor,
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleTouch(Offset localPos, double width) {
    if (points.isEmpty || width <= 0) return;
    final double ratio = (localPos.dx / width).clamp(0.0, 1.0);
    final index = (ratio * (points.length - 1)).round().clamp(0, points.length - 1);
    onPointSelected?.call(points[index]);
  }
}

/// Custom painter rendering smooth historical balance curves with gradient fill and scrubber highlights.
class HistoricalBalanceChartPainter extends CustomPainter {
  final List<HistoricalBalancePoint> points;
  final HistoricalBalancePoint? selectedPoint;
  final Color lineColor;
  final Color accentColor;

  HistoricalBalanceChartPainter({
    required this.points,
    this.selectedPoint,
    required this.lineColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final double minBal = points.map((p) => p.balance).reduce((a, b) => a < b ? a : b);
    final double maxBal = points.map((p) => p.balance).reduce((a, b) => a > b ? a : b);
    final double range = (maxBal - minBal == 0) ? 1.0 : (maxBal - minBal);

    // Draw subtle grid lines
    final gridPaint = Paint()
      ..color = Colors.grey[200]!
      ..strokeWidth = 1.0;

    for (int i = 1; i <= 3; i++) {
      final y = size.height * (i / 4.0);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final path = Path();
    final fillPath = Path();

    final stepX = points.length > 1 ? size.width / (points.length - 1) : 0.0;

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final x = i * stepX;
      final normalizedY = (p.balance - minBal) / range;
      final y = size.height - (normalizedY * (size.height - 30) + 15);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    // Gradient fill under curve
    final gradient = LinearGradient(
      colors: [lineColor.withValues(alpha: 0.2), lineColor.withValues(alpha: 0.0)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    final fillPaint = Paint()
      ..shader = gradient.createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    // Stroke line
    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    // Highlight selected point
    if (selectedPoint != null) {
      final index = points.indexOf(selectedPoint!);
      if (index >= 0) {
        final x = index * stepX;
        final normalizedY = (selectedPoint!.balance - minBal) / range;
        final y = size.height - (normalizedY * (size.height - 30) + 15);

        // Vertical indicator line
        final scrubberPaint = Paint()
          ..color = accentColor.withValues(alpha: 0.5)
          ..strokeWidth = 1.5;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), scrubberPaint);

        // Outer glow
        final glowPaint = Paint()..color = accentColor.withValues(alpha: 0.3);
        canvas.drawCircle(Offset(x, y), 8, glowPaint);

        // Core dot
        final dotPaint = Paint()..color = accentColor;
        canvas.drawCircle(Offset(x, y), 4, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant HistoricalBalanceChartPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.selectedPoint != selectedPoint;
  }
}
