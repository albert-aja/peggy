import 'package:peggy/domain/services/peep_shield_service.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:peggy/data/models/currency_history_models.dart';

/// Interactive historical line chart with touch inspection, gridlines,
/// smooth cubic bezier interpolation, and multi-currency comparison overlay.
class CurrencyHistoricalChart extends StatefulWidget {
  final List<CurrencyHistoryPoint> points;
  final String baseCurrency;
  final String targetCurrency;
  final String? overlayCurrency;
  final CurrencyTimeframe timeframe;
  final Color? primaryColor;
  final Color? overlayColor;
  final double height;
  final bool showFill;
  final ValueChanged<CurrencyHistoryPoint?>? onPointSelected;

  const CurrencyHistoricalChart({
    super.key,
    required this.points,
    required this.baseCurrency,
    required this.targetCurrency,
    this.overlayCurrency,
    this.timeframe = CurrencyTimeframe.week,
    this.primaryColor,
    this.overlayColor,
    this.height = 230,
    this.showFill = true,
    this.onPointSelected,
  });

  @override
  State<CurrencyHistoricalChart> createState() => _CurrencyHistoricalChartState();
}

class _CurrencyHistoricalChartState extends State<CurrencyHistoricalChart> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pColor = widget.primaryColor ?? theme.primaryColor;
    final oColor = widget.overlayColor ?? Colors.amber.shade700;

    if (widget.points.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            'No historical rate data available',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
          ),
        ),
      );
    }

    final hasOverlay = widget.overlayCurrency != null &&
        widget.points.any((p) => p.overlayRate != null);

    return LayoutBuilder(
      builder: (context, constraints) {
        final chartWidth = constraints.maxWidth;
        final selectedPoint = (_hoveredIndex != null &&
                _hoveredIndex! >= 0 &&
                _hoveredIndex! < widget.points.length)
            ? widget.points[_hoveredIndex!]
            : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Legend & Inspector Bar
            _buildInspectorBar(selectedPoint, pColor, oColor, hasOverlay),
            const SizedBox(height: 8),

            // Canvas Chart Area with Gesture Tracking
            GestureDetector(
              onHorizontalDragStart: (details) => _updateTouch(details.localPosition.dx, chartWidth),
              onHorizontalDragUpdate: (details) => _updateTouch(details.localPosition.dx, chartWidth),
              onHorizontalDragEnd: (_) => _clearTouch(),
              onTapDown: (details) => _updateTouch(details.localPosition.dx, chartWidth),
              onTapUp: (_) => _clearTouch(),
              onTapCancel: () => _clearTouch(),
              child: SizedBox(
                height: widget.height,
                width: chartWidth,
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: Size(chartWidth, widget.height),
                    painter: _CurrencyChartPainter(
                      points: widget.points,
                      hasOverlay: hasOverlay,
                      primaryColor: pColor,
                      overlayColor: oColor,
                      hoveredIndex: _hoveredIndex,
                      showFill: widget.showFill,
                      timeframe: widget.timeframe,
                      gridColor: theme.dividerColor.withValues(alpha: 0.15),
                      textColor: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.6) ?? Colors.grey,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _updateTouch(double localX, double totalWidth) {
    if (widget.points.length < 2) return;
    final step = totalWidth / (widget.points.length - 1);
    final rawIndex = (localX / step).round();
    final clampedIndex = rawIndex.clamp(0, widget.points.length - 1);
    if (_hoveredIndex != clampedIndex) {
      setState(() => _hoveredIndex = clampedIndex);
      widget.onPointSelected?.call(widget.points[clampedIndex]);
    }
  }

  void _clearTouch() {
    if (_hoveredIndex != null) {
      setState(() => _hoveredIndex = null);
      widget.onPointSelected?.call(null);
    }
  }

  Widget _buildInspectorBar(
    CurrencyHistoryPoint? point,
    Color pColor,
    Color oColor,
    bool hasOverlay,
  ) {
    final dateFormat = switch (widget.timeframe) {
      CurrencyTimeframe.day => DateFormat('HH:mm (d MMM)'),
      CurrencyTimeframe.week => DateFormat('EEE, d MMM'),
      CurrencyTimeframe.month => DateFormat('d MMM yyyy'),
      CurrencyTimeframe.year => DateFormat('d MMM yyyy'),
    };

    final activePoint = point ?? widget.points.last;
    final dateStr = dateFormat.format(activePoint.date);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Primary Target Currency badge
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: pColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                '${widget.targetCurrency}: ${_formatNumber(activePoint.rate)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: pColor,
                ),
              ),
            ],
          ),

          // Overlay Currency badge (if enabled)
          if (hasOverlay && activePoint.overlayRate != null)
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: oColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(
                  '${widget.overlayCurrency}: ${_formatNumber(activePoint.overlayRate!)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: oColor,
                  ),
                ),
              ],
            ),

          // Date / Time stamp
          Text(
            dateStr,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  String _formatNumber(double val) {
    if (val >= 1000) {
      return PeepMask.fmt(NumberFormat('#,##0.##'), val);
    } else if (val >= 1) {
      return val.toStringAsFixed(4);
    } else {
      return val.toStringAsPrecision(4);
    }
  }
}

class _CurrencyChartPainter extends CustomPainter {
  final List<CurrencyHistoryPoint> points;
  final bool hasOverlay;
  final Color primaryColor;
  final Color overlayColor;
  final int? hoveredIndex;
  final bool showFill;
  final CurrencyTimeframe timeframe;
  final Color gridColor;
  final Color textColor;

  _CurrencyChartPainter({
    required this.points,
    required this.hasOverlay,
    required this.primaryColor,
    required this.overlayColor,
    required this.hoveredIndex,
    required this.showFill,
    required this.timeframe,
    required this.gridColor,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    const topPad = 12.0;
    const bottomPad = 24.0;
    final chartHeight = size.height - topPad - bottomPad;
    final stepX = size.width / (points.length - 1);

    // If overlay is enabled, normalize both to % change from first point
    // so lines with disparate nominals (e.g. 15,800 vs 1.08) can coexist!
    final pFirst = points.first.rate;
    final oFirst = hasOverlay ? (points.first.overlayRate ?? 1.0) : 1.0;

    final primaryValues = hasOverlay
        ? points.map((p) => ((p.rate - pFirst) / (pFirst == 0 ? 1 : pFirst)) * 100).toList()
        : points.map((p) => p.rate).toList();

    final overlayValues = hasOverlay
        ? points.map((p) => (((p.overlayRate ?? oFirst) - oFirst) / (oFirst == 0 ? 1 : oFirst)) * 100).toList()
        : <double>[];

    // Determine scale bounds
    double minVal = primaryValues.reduce(math.min);
    double maxVal = primaryValues.reduce(math.max);

    if (hasOverlay && overlayValues.isNotEmpty) {
      minVal = math.min(minVal, overlayValues.reduce(math.min));
      maxVal = math.max(maxVal, overlayValues.reduce(math.max));
    }

    // Add breathing room padding (5% on top and bottom)
    final valRange = (maxVal - minVal == 0) ? 1.0 : (maxVal - minVal);
    final paddedMin = minVal - valRange * 0.08;
    final paddedMax = maxVal + valRange * 0.08;
    final effectiveRange = paddedMax - paddedMin;

    double getY(double val) {
      final normalized = (val - paddedMin) / effectiveRange;
      return topPad + (chartHeight - (normalized * chartHeight));
    }

    // 1. Draw horizontal gridlines (Min, Mid, Max)
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    final yTop = getY(maxVal);
    final yMid = getY(minVal + valRange / 2);
    final yBot = getY(minVal);

    _drawDashedLine(canvas, Offset(0, yTop), Offset(size.width, yTop), gridPaint);
    _drawDashedLine(canvas, Offset(0, yMid), Offset(size.width, yMid), gridPaint);
    _drawDashedLine(canvas, Offset(0, yBot), Offset(size.width, yBot), gridPaint);

    // Label for gridlines
    _drawLabel(canvas, Offset(4, yTop - 12), hasOverlay ? '+${maxVal.toStringAsFixed(1)}%' : _formatShort(maxVal));
    _drawLabel(canvas, Offset(4, yBot + 2), hasOverlay ? '${minVal.toStringAsFixed(1)}%' : _formatShort(minVal));

    // 2. Draw Overlay Curve (if present)
    if (hasOverlay && overlayValues.isNotEmpty) {
      final overlayPath = Path();
      for (int i = 0; i < points.length; i++) {
        final x = i * stepX;
        final y = getY(overlayValues[i]);
        if (i == 0) {
          overlayPath.moveTo(x, y);
        } else {
          final prevX = (i - 1) * stepX;
          final prevY = getY(overlayValues[i - 1]);
          final cx = (prevX + x) / 2;
          overlayPath.cubicTo(cx, prevY, cx, y, x, y);
        }
      }

      final overlayStroke = Paint()
        ..color = overlayColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(overlayPath, overlayStroke);
    }

    // 3. Draw Primary Curve & Area Gradient Fill
    final primaryPath = Path();
    final fillPath = Path();

    for (int i = 0; i < points.length; i++) {
      final x = i * stepX;
      final y = getY(primaryValues[i]);

      if (i == 0) {
        primaryPath.moveTo(x, y);
        fillPath.moveTo(x, topPad + chartHeight);
        fillPath.lineTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevY = getY(primaryValues[i - 1]);
        final cx = (prevX + x) / 2;
        primaryPath.cubicTo(cx, prevY, cx, y, x, y);
        fillPath.cubicTo(cx, prevY, cx, y, x, y);
      }
    }

    if (showFill) {
      fillPath.lineTo(size.width, topPad + chartHeight);
      fillPath.close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            primaryColor.withValues(alpha: 0.32),
            primaryColor.withValues(alpha: 0.0),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, topPad, size.width, chartHeight));
      canvas.drawPath(fillPath, fillPaint);
    }

    final primaryStroke = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(primaryPath, primaryStroke);

    // 4. Draw X-axis date anchors along bottom
    _drawXAxisDates(canvas, size, stepX);

    // 5. Draw Interactive Crosshair & Hover Tooltip Dot
    if (hoveredIndex != null && hoveredIndex! >= 0 && hoveredIndex! < points.length) {
      final hX = hoveredIndex! * stepX;
      final hYPrimary = getY(primaryValues[hoveredIndex!]);

      // Vertical guide line
      final crosshairPaint = Paint()
        ..color = primaryColor.withValues(alpha: 0.5)
        ..strokeWidth = 1.2;
      _drawDashedLine(canvas, Offset(hX, topPad), Offset(hX, topPad + chartHeight), crosshairPaint);

      // Primary dot
      canvas.drawCircle(Offset(hX, hYPrimary), 6, Paint()..color = primaryColor.withValues(alpha: 0.25));
      canvas.drawCircle(Offset(hX, hYPrimary), 4, Paint()..color = primaryColor);
      canvas.drawCircle(Offset(hX, hYPrimary), 2, Paint()..color = Colors.white);

      // Overlay dot (if active)
      if (hasOverlay && overlayValues.isNotEmpty) {
        final hYOverlay = getY(overlayValues[hoveredIndex!]);
        canvas.drawCircle(Offset(hX, hYOverlay), 6, Paint()..color = overlayColor.withValues(alpha: 0.25));
        canvas.drawCircle(Offset(hX, hYOverlay), 4, Paint()..color = overlayColor);
        canvas.drawCircle(Offset(hX, hYOverlay), 2, Paint()..color = Colors.white);
      }
    } else {
      // Glow dot at the latest point (present)
      final lastX = size.width;
      final lastY = getY(primaryValues.last);
      canvas.drawCircle(Offset(lastX, lastY), 4, Paint()..color = primaryColor);
      canvas.drawCircle(Offset(lastX, lastY), 2, Paint()..color = Colors.white);
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const dashWidth = 4.0;
    const dashSpace = 4.0;
    final totalDist = (p2 - p1).distance;
    final dir = (p2 - p1) / (totalDist == 0 ? 1 : totalDist);
    double current = 0;
    while (current < totalDist) {
      final start = p1 + dir * current;
      final end = p1 + dir * math.min(current + dashWidth, totalDist);
      canvas.drawLine(start, end, paint);
      current += dashWidth + dashSpace;
    }
  }

  void _drawLabel(Canvas canvas, Offset offset, String text) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: 10, color: textColor, fontWeight: FontWeight.w500),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  void _drawXAxisDates(Canvas canvas, Size size, double stepX) {
    if (points.isEmpty) return;
    final y = size.height - 14;

    final dateFormat = switch (timeframe) {
      CurrencyTimeframe.day => DateFormat('HH:mm'),
      CurrencyTimeframe.week => DateFormat('E'),
      CurrencyTimeframe.month => DateFormat('d MMM'),
      CurrencyTimeframe.year => DateFormat('MMM'),
    };

    // Pick 3 or 4 evenly spaced anchor dates
    final indices = [
      0,
      (points.length / 2).floor(),
      points.length - 1,
    ];

    for (final idx in indices) {
      if (idx >= points.length) continue;
      final x = idx * stepX;
      final dateText = dateFormat.format(points[idx].date);

      final tp = TextPainter(
        text: TextSpan(
          text: dateText,
          style: TextStyle(fontSize: 10, color: textColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      // Align: left for 0, center for middle, right for last
      double drawX = x - tp.width / 2;
      if (idx == 0) drawX = 0;
      if (idx == points.length - 1) drawX = size.width - tp.width;

      tp.paint(canvas, Offset(drawX, y));
    }
  }

  String _formatShort(double val) {
    if (val >= 1000) {
      return PeepMask.fmt(NumberFormat('#,##0'), val);
    } else {
      return val.toStringAsFixed(2);
    }
  }

  @override
  bool shouldRepaint(covariant _CurrencyChartPainter oldDelegate) {
    return oldDelegate.hoveredIndex != hoveredIndex ||
        oldDelegate.points != points ||
        oldDelegate.hasOverlay != hasOverlay ||
        oldDelegate.timeframe != timeframe;
  }
}
