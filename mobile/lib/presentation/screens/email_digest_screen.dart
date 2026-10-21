import 'package:flutter/material.dart';
import 'package:peggy/domain/entities/email_digest_model.dart';
import 'package:peggy/domain/services/email_digest_service.dart';

class EmailDigestScreen extends StatefulWidget {
  final EmailDigestService? digestService;

  const EmailDigestScreen({super.key, this.digestService});

  @override
  State<EmailDigestScreen> createState() => _EmailDigestScreenState();
}

class _EmailDigestScreenState extends State<EmailDigestScreen> {
  late final EmailDigestService _service;
  UserEmailPreference? _preference;
  MonthlyDigest? _previewDigest;
  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _service = widget.digestService ?? EmailDigestService();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final pref = await _service.getPreferences();
      final preview = await _service.previewDigest();
      if (mounted) {
        setState(() {
          _preference = pref;
          _previewDigest = preview;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _updatePreference(UserEmailPreference updated) async {
    setState(() => _preference = updated);
    await _service.updatePreferences(updated);
  }

  Future<void> _sendTestEmail() async {
    if (_preference == null) return;
    setState(() => _isSending = true);
    final success = await _service.sendDigestEmail(
      targetEmail: _preference!.email,
    );
    if (!mounted) return;
    setState(() => _isSending = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Digest email sent to ${_preference!.email}!'
              : 'Failed to dispatch email. Please check your network.',
        ),
        backgroundColor: success ? const Color(0xFF10B981) : Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showEditEmailDialog() {
    final controller = TextEditingController(text: _preference?.email ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Destination Email'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email Address',
            hintText: 'e.g. name@example.com',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final newEmail = controller.text.trim();
              if (newEmail.isNotEmpty && _preference != null) {
                _updatePreference(_preference!.copyWith(email: newEmail));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Email & Monthly Digest'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Preview',
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeroHeader(theme),
                  const SizedBox(height: 20),
                  _buildPreferencesCard(theme),
                  const SizedBox(height: 24),
                  if (_previewDigest != null) ...[
                    _buildPreviewHeader(theme),
                    const SizedBox(height: 12),
                    _buildKpiGrid(theme),
                    const SizedBox(height: 16),
                    _buildHealthScoreCard(theme),
                    const SizedBox(height: 16),
                    _buildTopCategoriesCard(theme),
                    const SizedBox(height: 16),
                    _buildAiInsightCard(theme),
                    const SizedBox(height: 24),
                  ],
                  _buildDispatchButton(theme),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildHeroHeader(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF10B981)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.25),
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
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.mark_email_read_rounded, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Intelligence Digest',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    Text(
                      'Delivered on 1st of every month',
                      style: TextStyle(color: Color(0xFFA7F3D0), fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Peggy aggregates your monthly earnings, spending categories, and savings metrics into a high-fidelity visual statement with AI recommendations.',
            style: TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesCard(ThemeData theme) {
    final pref = _preference;
    if (pref == null) return const SizedBox.shrink();

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            SwitchListTile(
              secondary: const Icon(Icons.insights, color: Color(0xFF10B981)),
              title: const Text('Monthly Financial Digest', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Comprehensive statement and AI spending insights'),
              value: pref.monthlyDigestEnabled,
              activeColor: const Color(0xFF10B981),
              onChanged: (val) {
                _updatePreference(pref.copyWith(monthlyDigestEnabled: val));
              },
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
              title: const Text('Budget Limit Alerts', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Notify when envelopes exceed 80% threshold'),
              value: pref.budgetAlertsEnabled,
              activeColor: const Color(0xFF10B981),
              onChanged: (val) {
                _updatePreference(pref.copyWith(budgetAlertsEnabled: val));
              },
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.calendar_month, color: Colors.blue),
              title: const Text('Bill & Recurrence Reminders', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('24 hours advance notification before scheduled debits'),
              value: pref.billRemindersEnabled,
              activeColor: const Color(0xFF10B981),
              onChanged: (val) {
                _updatePreference(pref.copyWith(billRemindersEnabled: val));
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.alternate_email, color: Colors.grey),
              title: const Text('Delivery Email', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(pref.email.isNotEmpty ? pref.email : 'No email configured'),
              trailing: TextButton(
                onPressed: _showEditEmailDialog,
                child: const Text('Change'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewHeader(ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Preview: ${_previewDigest?.periodTitle ?? "This Month"}',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFA7F3D0)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.remove_red_eye, size: 14, color: Color(0xFF047857)),
              SizedBox(width: 4),
              Text('Live Digest', style: TextStyle(color: Color(0xFF047857), fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKpiGrid(ThemeData theme) {
    final d = _previewDigest!;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                title: 'TOTAL INFLOW',
                amount: _formatCurrency(d.totalIncome),
                icon: Icons.arrow_downward,
                color: const Color(0xFF10B981),
                bgColor: const Color(0xFFECFDF5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricTile(
                title: 'TOTAL OUTFLOW',
                amount: _formatCurrency(d.totalExpense),
                icon: Icons.arrow_upward,
                color: Colors.redAccent,
                bgColor: const Color(0xFFFEF2F2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                title: 'NET SAVINGS',
                amount: _formatCurrency(d.netSavings),
                icon: Icons.savings_outlined,
                color: Colors.blueAccent,
                bgColor: const Color(0xFFEFF6FF),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricTile(
                title: 'SAVINGS RATE',
                amount: '${d.savingsRate.toStringAsFixed(1)}%',
                icon: Icons.trending_up,
                color: Colors.purple,
                bgColor: const Color(0xFFF5F3FF),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String amount,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
              Icon(icon, size: 16, color: color),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            amount,
            style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w800),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildHealthScoreCard(ThemeData theme) {
    final d = _previewDigest!;
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFECFDF5),
                border: Border.all(color: const Color(0xFF10B981), width: 3),
              ),
              child: Center(
                child: Text(
                  '${d.financialHealthScore}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF047857),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Financial Health Score', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 2),
                  Text(
                    d.financialHealthBadge,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF065F46)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Budget status: ${d.budgetStatus}',
                    style: TextStyle(fontSize: 12, color: d.budgetStatus == 'HEALTHY' ? Colors.green[700] : Colors.orange[800]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopCategoriesCard(ThemeData theme) {
    final d = _previewDigest!;
    if (d.topCategories.isEmpty) return const SizedBox.shrink();

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Top Spending Categories',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 12),
            for (final cat in d.topCategories) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(cat.categoryName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        Text('${_formatCurrency(cat.amount)} (${cat.percentage.toStringAsFixed(1)}%)',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (cat.percentage / 100).clamp(0.05, 1.0),
                        backgroundColor: Colors.grey[200],
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAiInsightCard(ThemeData theme) {
    final d = _previewDigest!;
    if (d.keyInsightSummary.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: Color(0xFF059669), size: 18),
              SizedBox(width: 8),
              Text(
                'Peggy AI Smart Observation',
                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF065F46), fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            d.keyInsightSummary,
            style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF1F2937)),
          ),
          if (d.actionableTips.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            for (final tip in d.actionableTips) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF059669))),
                    Expanded(
                      child: Text(tip, style: const TextStyle(fontSize: 12, color: Color(0xFF374151))),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildDispatchButton(ThemeData theme) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF10B981),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: _isSending ? null : _sendTestEmail,
        icon: _isSending
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : const Icon(Icons.send_rounded),
        label: Text(
          _isSending ? 'Dispatching...' : 'Send Digest to My Email Now',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  String _formatCurrency(double amount) {
    final currency = _previewDigest?.currency ?? 'IDR';
    if (currency == 'IDR') {
      final formatted = amount.toInt().toString().replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (Match m) => '${m[1]},',
          );
      return 'Rp $formatted';
    }
    return '$currency ${amount.toStringAsFixed(2)}';
  }
}
