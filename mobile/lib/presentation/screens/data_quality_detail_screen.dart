import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/data_quality_issue.dart';
import 'package:peggy/domain/services/data_quality_service.dart';

class DataQualityDetailScreen extends StatefulWidget {
  final int issueId;
  final DataQualityIssue? initialIssue;

  const DataQualityDetailScreen({
    super.key,
    required this.issueId,
    this.initialIssue,
  });

  @override
  State<DataQualityDetailScreen> createState() => _DataQualityDetailScreenState();
}

class _DataQualityDetailScreenState extends State<DataQualityDetailScreen> {
  final DataQualityService _service = DataQualityService();
  late DataQualityIssue? _issue;
  bool _isLoading = false;
  bool _isActionInProgress = false;

  @override
  void initState() {
    super.initState();
    _issue = widget.initialIssue;
    _loadIssueDetails();
  }

  Future<void> _loadIssueDetails() async {
    setState(() => _isLoading = true);
    final fresh = await _service.fetchIssueDetail(widget.issueId);
    if (fresh != null && mounted) {
      setState(() => _issue = fresh);
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _handleAcknowledge() async {
    setState(() => _isActionInProgress = true);
    final updated = await _service.acknowledgeIssue(
      widget.issueId,
      note: 'Acknowledged via Peggy mobile app',
    );
    if (updated != null && mounted) {
      setState(() => _issue = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notice marked as reviewed.')),
      );
    }
    if (mounted) setState(() => _isActionInProgress = false);
  }

  Future<void> _handleDismiss() async {
    final noteController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Dismiss Quality Notice'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'If this financial record is intentional (e.g. repeated identical purchase), you can safely dismiss this notice without changing your balances.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Reason for dismissal (optional)',
                hintText: 'e.g., Intentional repeated transaction',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.darkBg),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Dismiss Notice'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isActionInProgress = true);
      final updated = await _service.dismissIssue(
        widget.issueId,
        note: noteController.text.trim().isNotEmpty ? noteController.text.trim() : 'Dismissed by user as intentional',
      );
      if (updated != null && mounted) {
        setState(() => _issue = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notice dismissed. Balances remain intact.')),
        );
      }
      if (mounted) setState(() => _isActionInProgress = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final issue = _issue;
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Issue Investigation'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadIssueDetails,
          ),
        ],
      ),
      body: _isLoading && issue == null
          ? const Center(child: CircularProgressIndicator())
          : issue == null
              ? const Center(child: Text('Unable to load issue details.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Header card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: issue.severityColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: issue.severityColor.withOpacity(0.3)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(issue.severityIcon, size: 14, color: issue.severityColor),
                                    const SizedBox(width: 4),
                                    Text(
                                      issue.humanSeverityTitle,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: issue.severityColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: issue.statusColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  issue.status.name.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: issue.statusColor,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '#${issue.id}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontFamily: 'monospace',
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            issue.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkBg,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            issue.description,
                            style: const TextStyle(fontSize: 14, color: Colors.black87),
                          ),
                          const SizedBox(height: 14),
                          // Friendly guidance container
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.amber.shade200),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.lightbulb_outline, size: 18, color: Colors.amber.shade800),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    issue.humanAdvice,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.amber.shade900,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Diagnostic Details Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Diagnostic Information',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkBg,
                            ),
                          ),
                          const Divider(height: 20),
                          _buildDetailRow('Check Code', issue.issueCode),
                          _buildDetailRow('Resource Scope', '${issue.scopeType} #${issue.scopeId ?? 'N/A'}'),
                          if (issue.resourceType != null)
                            _buildDetailRow('Affected Resource', '${issue.resourceType} #${issue.resourceId}'),
                          _buildDetailRow('First Detected', dateFormat.format(issue.firstDetectedAt)),
                          _buildDetailRow('Last Detected', dateFormat.format(issue.lastDetectedAt)),
                          if (issue.resolvedAt != null)
                            _buildDetailRow('Resolved At', dateFormat.format(issue.resolvedAt!)),
                          const SizedBox(height: 8),
                          if (issue.details != null && issue.details!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            const Text(
                              'Technical Findings:',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: issue.details!.entries.map((entry) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 2),
                                    child: RichText(
                                      text: TextSpan(
                                        style: const TextStyle(fontSize: 12, color: Colors.black87),
                                        children: [
                                          TextSpan(
                                            text: '${entry.key}: ',
                                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey),
                                          ),
                                          TextSpan(text: '${entry.value}'),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Audit events timeline
                    if (issue.events.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Lifecycle Audit History',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.darkBg,
                              ),
                            ),
                            const Divider(height: 20),
                            ...issue.events.map((evt) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.circle, size: 8, color: AppColors.darkBg),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${evt.action} ${evt.newStatus != null ? '→ ${evt.newStatus}' : ''}',
                                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                          ),
                                          if (evt.note != null && evt.note!.isNotEmpty)
                                            Text(
                                              evt.note!,
                                              style: const TextStyle(fontSize: 12, color: Colors.black54),
                                            ),
                                          Text(
                                            dateFormat.format(evt.createdAt),
                                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Action buttons
                    if (!issue.isResolved && !issue.isDismissed) ...[
                      Row(
                        children: [
                          if (issue.isOpen)
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.remove_red_eye_outlined, size: 18),
                                label: const Text('Acknowledge'),
                                onPressed: _isActionInProgress ? null : _handleAcknowledge,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                          if (issue.isOpen) const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.check_circle_outline, size: 18),
                              label: const Text('Dismiss Notice'),
                              onPressed: _isActionInProgress ? null : _handleDismiss,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.darkBg,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          'Dismissing marks this condition reviewed. It will not silently modify any balances.',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.black54)),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
          ),
        ],
      ),
    );
  }
}
