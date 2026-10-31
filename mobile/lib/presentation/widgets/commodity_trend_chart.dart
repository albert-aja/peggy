import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/commodity_price_item.dart';

/// Lightweight sparkline curve for commodity cards
class CommoditySparkline extends StatelessWidget {
  final List<CommodityPriceHistoryPoint> points;
  final Color color;
  final double width;
  final double height;
  final bool showFill;

  const CommoditySparkline({
    super.key,
    required this.points,
    required this.color,
    this.width = 72,
    this.height = 28,
    this.showFill = true,
  });

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return SizedBox(width: width, height: height);
    }

    return SizedBox(
      width: width,
      height: height,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _SparklinePainter(
            points: points,
            color: color,
            showFill: showFill,
          ),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<CommodityPriceHistoryPoint> points;
  final Color color;
  final bool showFill;

  _SparklinePainter({
    required this.points,
    required this.color,
    required this.showFill,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final prices = points.map((p) => p.price).toList();
    final minPrice = prices.reduce((a, b) => a < b ? a : b);
    final maxPrice = prices.reduce((a, b) => a > b ? a : b);
    final range = (maxPrice - minPrice == 0) ? 1.0 : (maxPrice - minPrice);

    final path = Path();
    final fillPath = Path();
    final stepX = size.width / (points.length - 1);

    for (int i = 0; i < points.length; i++) {
      final x = i * stepX;
      final normalizedY = (points[i].price - minPrice) / range;
      final y = size.height - (normalizedY * (size.height - 6) + 3);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevNormY = (points[i - 1].price - minPrice) / range;
        final prevY = size.height - (prevNormY * (size.height - 6) + 3);
        final cx = (prevX + x) / 2;
        path.cubicTo(cx, prevY, cx, y, x, y);
        fillPath.cubicTo(cx, prevY, cx, y, x, y);
      }
    }

    if (showFill) {
      fillPath.lineTo(size.width, size.height);
      fillPath.close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0.0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      canvas.drawPath(fillPath, fillPaint);
    }

    final strokePaint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.color != color;
  }
}

/// Full interactive trend line chart with touch scrubbing and statistics
class CommodityTrendLineChart extends StatefulWidget {
  final CommodityPriceItem item;
  final List<CommodityPriceHistoryPoint> points;
  final int selectedDays;
  final ValueChanged<int>? onDaysChanged;

  const CommodityTrendLineChart({
    super.key,
    required this.item,
    required this.points,
    this.selectedDays = 14,
    this.onDaysChanged,
  });

  @override
  State<CommodityTrendLineChart> createState() => _CommodityTrendLineChartState();
}

class _CommodityTrendLineChartState extends State<CommodityTrendLineChart> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return Container(
        height: 180,
        alignment: Alignment.center,
        child: const Text('No historical data available', style: TextStyle(color: Colors.white54)),
      );
    }

    final prices = widget.points.map((p) => p.price).toList();
    final minPrice = prices.reduce((a, b) => a < b ? a : b);
    final maxPrice = prices.reduce((a, b) => a > b ? a : b);
    final avgPrice = prices.reduce((a, b) => a + b) / prices.length;

    final activePoint = _selectedIndex != null && _selectedIndex! < widget.points.length
        ? widget.points[_selectedIndex!]
        : widget.points.last;

    final lineColor = widget.item.isIncrease
        ? Colors.redAccent
        : widget.item.isDecrease
            ? Colors.greenAccent
            : Colors.tealAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Timeframe tabs & Price Callout
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.item.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###.##'), activePoint.price)} / ${widget.item.unit}',
                  style: GoogleFonts.inter(
                    color: const Color(0xFF0F172A),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  DateFormat('EEE, dd MMM yyyy').format(activePoint.date),
                  style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 11),
                ),
              ],
            ),
            Row(
              children: [7, 14, 30].map((d) {
                final isSelected = widget.selectedDays == d;
                return Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      setState(() => _selectedIndex = null);
                      widget.onDaysChanged?.call(d);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primaryNavy : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? AppColors.primaryNavy : AppColors.cardBorder,
                        ),
                      ),
                      child: Text(
                        '${d}D',
                        style: GoogleFonts.inter(
                          color: isSelected ? Colors.white : const Color(0xFF64748B),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Interactive Canvas Chart
        GestureDetector(
          onPanDown: (details) => _updateSelection(details.localPosition),
          onPanUpdate: (details) => _updateSelection(details.localPosition),
          onPanEnd: (_) => setState(() => _selectedIndex = null),
          child: Container(
            height: 140,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _InteractiveTrendChartPainter(
                    points: widget.points,
                    selectedIndex: _selectedIndex,
                    lineColor: lineColor,
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // High / Low / Average stat row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatPill('LOW', '${widget.item.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), minPrice)}', Colors.green),
            _buildStatPill('AVG', '${widget.item.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), avgPrice)}', Colors.amber.shade800),
            _buildStatPill('HIGH', '${widget.item.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), maxPrice)}', Colors.red),
          ],
        ),
      ],
    );
  }

  Widget _buildStatPill(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(label, style: GoogleFonts.inter(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(value, style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  void _updateSelection(Offset localPosition) {
    if (widget.points.length < 2) return;
    const double padding = 16.0;
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    final width = (box != null && box.hasSize) ? box.size.width : 300.0;
    final usableWidth = width - (padding * 2);
    final clampedX = (localPosition.dx - padding).clamp(0.0, usableWidth);
    final stepX = usableWidth / (widget.points.length - 1);
    final index = (clampedX / stepX).round().clamp(0, widget.points.length - 1);

    setState(() {
      _selectedIndex = index;
    });
  }
}

class _InteractiveTrendChartPainter extends CustomPainter {
  final List<CommodityPriceHistoryPoint> points;
  final int? selectedIndex;
  final Color lineColor;

  _InteractiveTrendChartPainter({
    required this.points,
    required this.selectedIndex,
    required this.lineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    const double padH = 16.0;
    const double padV = 20.0;
    final chartWidth = size.width - (padH * 2);
    final chartHeight = size.height - (padV * 2);

    final prices = points.map((p) => p.price).toList();
    final minPrice = prices.reduce((a, b) => a < b ? a : b);
    final maxPrice = prices.reduce((a, b) => a > b ? a : b);
    final range = (maxPrice - minPrice == 0) ? 1.0 : (maxPrice - minPrice);

    // Subtle horizontal gridlines
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1.0;
    for (int i = 1; i <= 3; i++) {
      final y = padV + (chartHeight * (i / 4.0));
      canvas.drawLine(Offset(padH, y), Offset(size.width - padH, y), gridPaint);
    }

    final path = Path();
    final fillPath = Path();
    final stepX = chartWidth / (points.length - 1);

    for (int i = 0; i < points.length; i++) {
      final x = padH + (i * stepX);
      final normalizedY = (points[i].price - minPrice) / range;
      final y = padV + chartHeight - (normalizedY * chartHeight);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, padV + chartHeight);
        fillPath.lineTo(x, y);
      } else {
        final prevX = padH + ((i - 1) * stepX);
        final prevNormY = (points[i - 1].price - minPrice) / range;
        final prevY = padV + chartHeight - (prevNormY * chartHeight);
        final cx = (prevX + x) / 2;
        path.cubicTo(cx, prevY, cx, y, x, y);
        fillPath.cubicTo(cx, prevY, cx, y, x, y);
      }
    }

    fillPath.lineTo(size.width - padH, padV + chartHeight);
    fillPath.close();

    // Gradient Area Under Line
    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [lineColor.withValues(alpha: 0.35), lineColor.withValues(alpha: 0.0)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    // Main Trend Line
    final strokePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, strokePaint);

    // Touch Indicator Scrubber
    if (selectedIndex != null && selectedIndex! < points.length) {
      final activeX = padH + (selectedIndex! * stepX);
      final normalizedY = (points[selectedIndex!].price - minPrice) / range;
      final activeY = padV + chartHeight - (normalizedY * chartHeight);

      // Vertical guide line
      final cursorPaint = Paint()
        ..color = const Color(0xFF94A3B8)
        ..strokeWidth = 1.0;
      canvas.drawLine(Offset(activeX, padV), Offset(activeX, padV + chartHeight), cursorPaint);

      // Glowing dot
      final dotGlowPaint = Paint()
        ..color = lineColor.withValues(alpha: 0.3)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(activeX, activeY), 8.0, dotGlowPaint);

      final dotPaint = Paint()
        ..color = lineColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(activeX, activeY), 4.5, dotPaint);

      final dotInnerPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(activeX, activeY), 2.0, dotInnerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _InteractiveTrendChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.lineColor != lineColor;
  }
}
