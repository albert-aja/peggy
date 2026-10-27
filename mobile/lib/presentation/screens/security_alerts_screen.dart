import 'package:flutter/material.dart';
import 'package:peggy/domain/services/fraud_detection_service.dart';

/// Lists suspicious-activity alerts raised by behavioural fraud detection.
class SecurityAlertsScreen extends StatefulWidget {
  const SecurityAlertsScreen({super.key});

  @override
  State<SecurityAlertsScreen> createState() => _SecurityAlertsScreenState();
}

class _SecurityAlertsScreenState extends State<SecurityAlertsScreen> {
  final FraudDetectionService _service = FraudDetectionService();
  List<SecurityAlert> _alerts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Attempt best-effort background sync with review center
    await _service.syncWithServer();
    final alerts = await _service.getAlerts();
    if (mounted) {
      setState(() {
        _alerts = alerts;
        _loading = false;
      });
    }
  }

  Color _color(FraudRiskLevel l) {
    switch (l) {
      case FraudRiskLevel.high:
        return Colors.red;
      case FraudRiskLevel.medium:
        return Colors.orange;
      case FraudRiskLevel.low:
        return Colors.green;
    }
  }

  Widget _buildVerdictBanner(SecurityAlert a) {
    if (a.reviewStatus == null) {
      if (a.synced) {
        return Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_done_outlined, size: 14, color: Colors.blue),
              SizedBox(width: 4),
              Text(
                'Synced with Fraud Review Center',
                style: TextStyle(fontSize: 11, color: Colors.blue, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        );
      }
      return const SizedBox.shrink();
    }

    Color bannerColor;
    IconData icon;
    String statusTitle;

    switch (a.reviewStatus!) {
      case FraudReviewStatus.confirmedFraud:
        bannerColor = Colors.red;
        icon = Icons.gavel_rounded;
        statusTitle = 'Admin Review: Confirmed Fraud';
        break;
      case FraudReviewStatus.falsePositive:
        bannerColor = Colors.green;
        icon = Icons.verified_rounded;
        statusTitle = 'Admin Review: Cleared (False Positive)';
        break;
      case FraudReviewStatus.escalated:
        bannerColor = Colors.purple;
        icon = Icons.policy_rounded;
        statusTitle = 'Admin Review: Escalated Investigation';
        break;
      case FraudReviewStatus.pending:
        bannerColor = Colors.amber;
        icon = Icons.hourglass_top_rounded;
        statusTitle = 'Pending Admin Review';
        break;
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: bannerColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: bannerColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: bannerColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  statusTitle,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: bannerColor,
                  ),
                ),
              ),
            ],
          ),
          if (a.reviewNote != null && a.reviewNote!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Note: "${a.reviewNote}"',
              style: TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: bannerColor.withValues(alpha: 0.9),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Security Alerts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Sync & Refresh',
            onPressed: () {
              setState(() => _loading = true);
              _load();
            },
          ),
          if (_alerts.isNotEmpty)
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'ack') await _service.acknowledgeAll();
                if (v == 'clear') await _service.clear();
                await _load();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'ack', child: Text('Mark all reviewed')),
                PopupMenuItem(value: 'clear', child: Text('Clear all')),
              ],
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _alerts.isEmpty
              ? Center(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      shrinkWrap: true,
                      children: const [
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.verified_user_outlined, size: 56, color: Colors.green),
                              SizedBox(height: 12),
                              Text('No suspicious activity detected'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _alerts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final a = _alerts[i];
                      final c = _color(a.level);
                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: c.withValues(alpha: a.acknowledged ? 0.2 : 0.8)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.warning_amber_rounded, color: c),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${a.level.name.toUpperCase()} risk · ${a.title}',
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  Text('${a.score}', style: TextStyle(color: c, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text('Amount ${a.amount.toStringAsFixed(2)} · '
                                  '${a.createdAt.toLocal().toString().substring(0, 16)}'),
                              const SizedBox(height: 6),
                              for (final r in a.reasons) Text('• $r'),
                              _buildVerdictBanner(a),
                              if (!a.acknowledged)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () async {
                                      await _service.acknowledge(a.id);
                                      await _load();
                                    },
                                    child: const Text("It's me"),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

