import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/domain/models/money_availability_summary.dart';
import 'package:peggy/domain/services/money_availability_service.dart';

/// Interactive modal sheet displaying the Money Availability Engine breakdown,
/// waterfall deductions, deduplication analysis, and purchase affordability testing.
class MoneyAvailabilitySheet extends StatefulWidget {
  final String currencySymbol;

  const MoneyAvailabilitySheet({
    super.key,
    this.currencySymbol = 'Rp',
  });

  static Future<void> show(BuildContext context, {String currencySymbol = 'Rp'}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MoneyAvailabilitySheet(currencySymbol: currencySymbol),
    );
  }

  @override
  State<MoneyAvailabilitySheet> createState() => _MoneyAvailabilitySheetState();
}

class _MoneyAvailabilitySheetState extends State<MoneyAvailabilitySheet> {
  final MoneyAvailabilityService _service = MoneyAvailabilityService();
  final TextEditingController _affordabilityController = TextEditingController();

  MoneyAvailabilitySummary? _summary;
  bool _isLoading = true;
  AffordabilityCheckResult? _affordabilityResult;
  int _selectedHorizonDays = 30;

  @override
  void initState() {
    super.initState();
    _loadAvailability();
    _affordabilityController.addListener(_onAmountChanged);
  }

  @override
  void dispose() {
    _affordabilityController.dispose();
    super.dispose();
  }

  Future<void> _loadAvailability() async {
    setState(() => _isLoading = true);
    final summary = await _service.recalculate(horizonDays: _selectedHorizonDays);
    if (mounted) {
      setState(() {
        _summary = summary;
        _isLoading = false;
      });
      _onAmountChanged();
    }
  }

  void _onAmountChanged() {
    final clean = _affordabilityController.text.replaceAll(',', '').replaceAll('.', '').trim();
    final amt = double.tryParse(clean) ?? 0.0;
    if (amt > 0) {
      final res = _service.checkAffordability(amt);
      setState(() => _affordabilityResult = res);
    } else {
      setState(() => _affordabilityResult = null);
    }
  }

  String _format(double amount) {
    final formatter = NumberFormat('#,###');
    return '${widget.currencySymbol} ${formatter.format(amount)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.shield_outlined, color: Colors.teal.shade700, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Money Availability Engine',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'True Safe-to-Spend Liquidity',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Body
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _summary == null
                    ? const Center(child: Text('Unable to calculate availability'))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Hero Availability Card
                            _buildHeroCard(_summary!),

                            const SizedBox(height: 16),

                            // 2. Horizon Filter Chips
                            _buildHorizonChips(),

                            const SizedBox(height: 20),

                            // 3. Waterfall Reconciliation
                            _buildWaterfallSection(_summary!),

                            const SizedBox(height: 24),

                            // 4. Interactive Affordability Checker
                            _buildAffordabilityTester(),

                            const SizedBox(height: 24),

                            // 5. Itemized Deductions Ledger
                            _buildItemizedLedger(_summary!),

                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(MoneyAvailabilitySummary summary) {
    final isDeficit = summary.isDeficit;
    final primaryColor = isDeficit ? Colors.red.shade700 : Colors.teal.shade700;
    final bgColor = isDeficit ? Colors.red.shade50 : Colors.teal.shade50;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: primaryColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SAFE TO SPEND',
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  fontSize: 12,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${(summary.availabilityRatio * 100).toStringAsFixed(1)}% of Cash',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _format(summary.safeToSpend),
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.calendar_today_outlined, size: 14, color: Colors.grey.shade700),
              const SizedBox(width: 6),
              Text(
                'Daily Pace: ${_format(summary.safeDailySpendRate)} / day',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade800, fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              Text(
                'Next ${summary.daysInHorizon} Days',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Progress ratio bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: summary.availabilityRatio,
              minHeight: 8,
              backgroundColor: Colors.grey.shade300,
              valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizonChips() {
    return Row(
      children: [
        const Text(
          'Horizon: ',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 8),
        _horizonChip(14, '14 Days'),
        const SizedBox(width: 8),
        _horizonChip(30, '30 Days (Month)'),
        const SizedBox(width: 8),
        _horizonChip(60, '60 Days'),
      ],
    );
  }

  Widget _horizonChip(int days, String label) {
    final selected = _selectedHorizonDays == days;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, color: selected ? Colors.white : Colors.black87)),
      selected: selected,
      selectedColor: Colors.teal.shade700,
      backgroundColor: Colors.grey.shade200,
      onSelected: (val) {
        if (val) {
          setState(() => _selectedHorizonDays = days);
          _loadAvailability();
        }
      },
    );
  }

  Widget _buildWaterfallSection(MoneyAvailabilitySummary summary) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Liquidity Reconciliation Waterfall',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _waterfallRow(
            label: 'Total Liquid Cash Across Pockets',
            amount: summary.totalEligibleCash,
            isPositive: true,
            icon: Icons.account_balance_wallet_outlined,
            iconColor: Colors.blue,
          ),
          const Divider(height: 16),
          _waterfallRow(
            label: 'Reserved Savings & Protected Goals',
            amount: summary.totalReservedSavings,
            isPositive: false,
            icon: Icons.lock_clock_outlined,
            iconColor: Colors.amber.shade700,
          ),
          const Divider(height: 16),
          _waterfallRow(
            label: 'Upcoming Scheduled Bills (Net)',
            amount: summary.netCommittedBills,
            isPositive: false,
            icon: Icons.receipt_long_outlined,
            iconColor: Colors.purple,
            subtitle: summary.overlappingDeduplicationAmount > 0
                ? 'Deduplicated: ${_format(summary.overlappingDeduplicationAmount)} covered by envelopes'
                : null,
          ),
          if (summary.totalDebtObligations > 0) ...[
            const Divider(height: 16),
            _waterfallRow(
              label: 'Outstanding Credit / Pocket Liabilities',
              amount: summary.totalDebtObligations,
              isPositive: false,
              icon: Icons.credit_card_off_outlined,
              iconColor: Colors.red,
            ),
          ],
          const Divider(height: 20, thickness: 1.5),
          _waterfallRow(
            label: 'Estimated Available to Spend',
            amount: summary.safeToSpend,
            isPositive: !summary.isDeficit,
            isTotal: true,
            icon: Icons.check_circle_outline,
            iconColor: summary.isDeficit ? Colors.red : Colors.teal,
          ),
        ],
      ),
    );
  }

  Widget _waterfallRow({
    required String label,
    required double amount,
    required bool isPositive,
    required IconData icon,
    required Color iconColor,
    String? subtitle,
    bool isTotal = false,
  }) {
    final prefix = isTotal ? '' : (isPositive ? '+' : '-');
    final formatted = '$prefix${_format(amount)}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: isTotal ? 14 : 13,
                  fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: Colors.teal.shade700, fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
        Text(
          formatted,
          style: TextStyle(
            fontSize: isTotal ? 15 : 13,
            fontWeight: FontWeight.bold,
            color: isTotal
                ? (isPositive ? Colors.teal.shade800 : Colors.red.shade800)
                : (isPositive ? Colors.green.shade700 : Colors.black87),
          ),
        ),
      ],
    );
  }

  Widget _buildAffordabilityTester() {
    final res = _affordabilityResult;
    Color? bannerColor;
    Color? textColor;
    IconData? bannerIcon;

    if (res != null) {
      switch (res.level) {
        case AffordabilityLevel.safe:
          bannerColor = Colors.green.shade50;
          textColor = Colors.green.shade800;
          bannerIcon = Icons.check_circle;
          break;
        case AffordabilityLevel.caution:
          bannerColor = Colors.amber.shade50;
          textColor = Colors.amber.shade900;
          bannerIcon = Icons.warning_amber_rounded;
          break;
        case AffordabilityLevel.warning:
          bannerColor = Colors.red.shade50;
          textColor = Colors.red.shade900;
          bannerIcon = Icons.cancel;
          break;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bolt, color: Colors.amber.shade700, size: 20),
              const SizedBox(width: 6),
              const Text(
                'Affordability Simulator',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Test if you can safely afford a planned purchase right now:',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _affordabilityController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: 'e.g. 500000',
              prefixText: '${widget.currencySymbol} ',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          if (res != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bannerColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: textColor!.withOpacity(0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(bannerIcon, color: textColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          res.message,
                          style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        if (res.warnings.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              res.warnings.join('\n'),
                              style: TextStyle(color: textColor, fontSize: 11),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemizedLedger(MoneyAvailabilitySummary summary) {
    if (summary.deductions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Commitments & Deductions Ledger',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            Text(
              '${summary.deductions.length} Items',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: summary.deductions.length,
          separatorBuilder: (_, __) => const Divider(height: 12),
          itemBuilder: (context, index) {
            final item = summary.deductions[index];
            return Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: _deductionColor(item.type).withOpacity(0.15),
                  child: Icon(_deductionIcon(item.type), color: _deductionColor(item.type), size: 16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      if (item.note != null)
                        Text(
                          item.note!,
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                    ],
                  ),
                ),
                Text(
                  _format(item.effectiveDeduction),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Color _deductionColor(DeductionType type) {
    switch (type) {
      case DeductionType.bill:
        return Colors.purple;
      case DeductionType.savingsReserve:
        return Colors.amber.shade800;
      case DeductionType.goalMilestone:
        return Colors.blue;
      case DeductionType.debtObligation:
        return Colors.red;
      case DeductionType.externalTransfer:
        return Colors.indigo;
    }
  }

  IconData _deductionIcon(DeductionType type) {
    switch (type) {
      case DeductionType.bill:
        return Icons.receipt_long;
      case DeductionType.savingsReserve:
        return Icons.lock;
      case DeductionType.goalMilestone:
        return Icons.flag;
      case DeductionType.debtObligation:
        return Icons.credit_card_off;
      case DeductionType.externalTransfer:
        return Icons.sync_alt;
    }
  }
}
