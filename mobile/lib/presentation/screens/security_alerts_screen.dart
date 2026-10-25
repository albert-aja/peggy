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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Security Alerts'),
        actions: [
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
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_user_outlined, size: 56, color: Colors.green),
                      SizedBox(height: 12),
                      Text('No suspicious activity detected'),
                    ],
                  ),
                )
              : ListView.separated(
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
    );
  }
}
