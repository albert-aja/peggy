import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/zero_base_budget_plan.dart';
import 'package:peggy/domain/services/zero_base_budget_service.dart';
import 'package:peggy/presentation/screens/zero_base_budget_wizard_screen.dart';

/// Summary card displaying Zero-Base Budgeting ("Envelope Sweep") status for the selected month,
/// showing unallocated cash, allocation distribution, and 1-tap wizard launcher.
class ZeroBaseBudgetCard extends StatefulWidget {
  final DateTime selectedMonth;
  final VoidCallback? onPlanUpdated;
  final ZeroBaseBudgetService? customService;

  const ZeroBaseBudgetCard({
    super.key,
    required this.selectedMonth,
    this.onPlanUpdated,
    this.customService,
  });

  @override
  State<ZeroBaseBudgetCard> createState() => _ZeroBaseBudgetCardState();
}

class _ZeroBaseBudgetCardState extends State<ZeroBaseBudgetCard> {
  late final ZeroBaseBudgetService _service;
  ZeroBaseBudgetPlan? _plan;
  bool _isLoading = true;

  final NumberFormat _currencyFormat =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _service = widget.customService ?? ZeroBaseBudgetService();
    _loadPlan();
  }

  @override
  void didUpdateWidget(covariant ZeroBaseBudgetCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedMonth.year != widget.selectedMonth.year ||
        oldWidget.selectedMonth.month != widget.selectedMonth.month) {
      _loadPlan();
    }
  }

  Future<void> _loadPlan() async {
    setState(() => _isLoading = true);
    final monthKey = DateFormat('yyyy-MM').format(widget.selectedMonth);
    try {
      final plan = await _service.loadPlan(monthKey);
      if (mounted) setState(() => _plan = plan);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _launchWizard() async {
    HapticFeedback.lightImpact();
    final monthKey = DateFormat('yyyy-MM').format(widget.selectedMonth);
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ZeroBaseBudgetWizardScreen(
          initialMonthKey: monthKey,
          customService: _service,
        ),
      ),
    );

    if (result == true || mounted) {
      await _loadPlan();
      widget.onPlanUpdated?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_isLoading) {
      return Container(
        height: 100,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF15262B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
        ),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    final hasPlan = _plan != null;
    final isZero = _plan?.isZeroBaseAchieved ?? false;
    final unallocated = _plan?.unallocatedCash ?? 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF132226) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasPlan && isZero
              ? Colors.teal.withValues(alpha: 0.5)
              : (isDark ? Colors.white12 : Colors.black12),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.auto_awesome_mosaic_rounded,
                      color: AppColors.accent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Zero-Base Budget ("Envelope Sweep")',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      Text(
                        DateFormat('MMMM yyyy').format(widget.selectedMonth),
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isZero
                      ? Colors.teal.withValues(alpha: 0.2)
                      : Colors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isZero
                      ? 'Balanced Rp 0'
                      : (hasPlan ? 'Needs Sweep' : 'Not Configured'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isZero ? Colors.teal : Colors.amber.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Content body
          if (hasPlan) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Declared Income', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text(
                      _currencyFormat.format(_plan!.declaredIncome),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text('Total Allocated', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text(
                      _currencyFormat.format(_plan!.totalAllocated),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Unallocated Cash', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text(
                      _currencyFormat.format(unallocated),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: isZero
                            ? Colors.teal
                            : (unallocated < 0 ? Colors.redAccent : Colors.amber.shade800),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Segmented Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 6,
                child: Row(
                  children: [
                    if (_plan!.fixedBillsPercentage > 0)
                      Flexible(
                        flex: (_plan!.fixedBillsPercentage * 10).toInt(),
                        child: Container(color: Colors.blueAccent),
                      ),
                    if (_plan!.categoryExpensesPercentage > 0)
                      Flexible(
                        flex: (_plan!.categoryExpensesPercentage * 10).toInt(),
                        child: Container(color: Colors.orangeAccent),
                      ),
                    if (_plan!.goalSavingsPercentage > 0)
                      Flexible(
                        flex: (_plan!.goalSavingsPercentage * 10).toInt(),
                        child: Container(color: Colors.tealAccent.shade700),
                      ),
                    if (unallocated > 0)
                      Flexible(
                        flex: ((unallocated / _plan!.declaredIncome) * 1000).toInt(),
                        child: Container(color: isDark ? Colors.grey.shade800 : Colors.grey.shade300),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ] else ...[
            Text(
              'Allocate 100% of your net monthly income across fixed bills, category envelopes, and savings goals until unallocated cash reaches exactly Rp 0.',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Action Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: hasPlan ? AppColors.darkBg : AppColors.accent,
                foregroundColor: hasPlan ? AppColors.white : AppColors.darkBg,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: _launchWizard,
              icon: Icon(
                hasPlan ? Icons.edit_note_rounded : Icons.play_arrow_rounded,
                size: 18,
              ),
              label: Text(
                hasPlan ? 'Review & Adjust Envelope Sweep' : 'Start Zero-Base Budget Wizard',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
