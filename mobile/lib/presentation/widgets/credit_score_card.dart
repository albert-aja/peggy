import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:peggy/data/models/credit_score_report.dart';
import 'package:peggy/domain/services/credit_bureau_service.dart';
import 'package:peggy/presentation/screens/credit_score_screen.dart';

/// Compact Credit Bureau Score card for embedding on Home Dashboard and Insights screen.
class CreditScoreCard extends StatefulWidget {
  final CreditBureauService? bureauService;

  const CreditScoreCard({super.key, this.bureauService});

  @override
  State<CreditScoreCard> createState() => _CreditScoreCardState();
}

class _CreditScoreCardState extends State<CreditScoreCard> {
  late final CreditBureauService _service;
  CreditScoreReport? _report;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _service = widget.bureauService ?? CreditBureauService();
    _loadScore();
  }

  Future<void> _loadScore() async {
    try {
      final rep = await _service.calculateCreditScoreReport();
      if (mounted) {
        setState(() {
          _report = rep;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
        ),
        child: const Center(
          child: SizedBox(
            height: 24,
            width: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (_report == null) return const SizedBox.shrink();

    final rep = _report!;
    final tier = rep.tier;
    final diff = rep.scoreDiffFromLastMonth;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tier.color.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: tier.color.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CreditScoreScreen(bureauService: _service),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top header row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: tier.color.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.verified_user_rounded, color: tier.color, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Credit Bureau Score',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'FICO 300-850 & SLIK OJK',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: tier.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tier.label,
                            style: TextStyle(
                              color: tier.color,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right, color: tier.color, size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Middle section: Dial / Score + Tier Details
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Semi-circle radial arc
                    SizedBox(
                      width: 90,
                      height: 60,
                      child: CustomPaint(
                        painter: _MiniBureauGaugePainter(
                          score: rep.overallScore,
                          color: tier.color,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '${rep.overallScore}',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  color: tier.color,
                                  letterSpacing: -1,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '/ 850',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const Spacer(),
                              if (diff != 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: (diff > 0 ? Colors.green : Colors.red).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        diff > 0 ? Icons.trending_up : Icons.trending_down,
                                        size: 13,
                                        color: diff > 0 ? Colors.green : Colors.red,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        '${diff > 0 ? "+" : ""}$diff pts',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: diff > 0 ? Colors.green : Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            rep.slikEquivalent,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tier.approvalEstimate,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Bottom 3 mini pillar metrics
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white.withValues(alpha: 0.05)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMiniPillarItem('Payment', rep.paymentHistory.metricSummary.split('%').first + '%', rep.paymentHistory.status),
                      Container(width: 1, height: 24, color: Colors.grey.withValues(alpha: 0.2)),
                      _buildMiniPillarItem('DTI', '${rep.dtiRatioPct.toStringAsFixed(0)}%', rep.amountsOwedDti.status.split('(').first.trim()),
                      Container(width: 1, height: 24, color: Colors.grey.withValues(alpha: 0.2)),
                      _buildMiniPillarItem('Runway', '${rep.runwayMonths.toStringAsFixed(1)} mo', rep.liquidityRunway.status.split('(').first.trim()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniPillarItem(String label, String value, String status) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _MiniBureauGaugePainter extends CustomPainter {
  final int score;
  final Color color;

  _MiniBureauGaugePainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = size.width / 2 - 4;

    const startAngle = math.pi;
    const sweepAngle = math.pi;

    // Track background
    final bgPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bgPaint,
    );

    // Active progress arc (normalized 300 -> 850)
    final double pct = ((score - 300) / 550.0).clamp(0.0, 1.0);
    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle * pct,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniBureauGaugePainter oldDelegate) {
    return oldDelegate.score != score || oldDelegate.color != color;
  }
}
