import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/zero_base_budget_plan.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/zero_base_budget_service.dart';

/// Full interactive monthly wizard guiding users to allocate 100% of declared
/// net monthly income across fixed obligations, variable envelopes, and goals
/// until unallocated cash reaches exactly Rp 0.
class ZeroBaseBudgetWizardScreen extends StatefulWidget {
  final String? initialMonthKey;
  final double? initialIncome;
  final ZeroBaseBudgetService? customService;

  const ZeroBaseBudgetWizardScreen({
    super.key,
    this.initialMonthKey,
    this.initialIncome,
    this.customService,
  });

  @override
  State<ZeroBaseBudgetWizardScreen> createState() =>
      _ZeroBaseBudgetWizardScreenState();
}

class _ZeroBaseBudgetWizardScreenState
    extends State<ZeroBaseBudgetWizardScreen> {
  late final ZeroBaseBudgetService _budgetService;
  final PocketService _pocketService = PocketService();
  final PageController _pageController = PageController();

  int _currentStep = 0;
  bool _isLoading = true;
  bool _isSaving = false;

  late String _monthKey;
  late ZeroBaseBudgetPlan _plan;
  List<Pocket> _pockets = [];
  final TextEditingController _incomeCtrl = TextEditingController();

  final NumberFormat _currencyFormat =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _budgetService = widget.customService ?? ZeroBaseBudgetService();
    final now = DateTime.now();
    _monthKey = widget.initialMonthKey ?? DateFormat('yyyy-MM').format(now);
    _loadData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _incomeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      _pockets = _pocketService.getAll();
      final draft = await _budgetService.generateDraftPlan(
        monthKey: _monthKey,
        declaredIncome: widget.initialIncome,
      );
      _plan = draft;
      _incomeCtrl.text = _plan.declaredIncome.toStringAsFixed(0);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onIncomeChanged(String text) {
    final clean = text.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = double.tryParse(clean) ?? 0.0;
    setState(() {
      _plan = _plan.copyWith(
        declaredIncome: parsed,
        updatedAt: DateTime.now(),
      );
    });
  }

  void _updateAllocationAmount(String id, double newAmount) {
    HapticFeedback.selectionClick();
    final updated = _plan.allocations.map((a) {
      if (a.id == id) {
        return a.copyWith(allocatedAmount: newAmount.clamp(0.0, double.infinity));
      }
      return a;
    }).toList();

    setState(() {
      _plan = _plan.copyWith(
        allocations: updated,
        updatedAt: DateTime.now(),
      );
    });
  }

  void _removeAllocationItem(String id) {
    HapticFeedback.lightImpact();
    setState(() {
      final updated = _plan.allocations.where((a) => a.id != id).toList();
      _plan = _plan.copyWith(
        allocations: updated,
        updatedAt: DateTime.now(),
      );
    });
  }

  void _addNewAllocationItem(ZeroBaseBucketType bucketType) {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add ${bucketType.shortName} Line Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Item Name',
                hintText: 'e.g. Gym Membership / Book Fund',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Monthly Nominal',
                prefixText: 'Rp ',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
              final name = nameCtrl.text.trim();
              if (name.isNotEmpty && amt >= 0) {
                final newItem = ZeroBaseAllocationItem(
                  id: const Uuid().v4(),
                  targetId: 'custom_${name.toLowerCase().replaceAll(' ', '_')}',
                  name: name,
                  bucketType: bucketType,
                  allocatedAmount: amt,
                  icon: bucketType == ZeroBaseBucketType.fixedBill
                      ? 'receipt_long_rounded'
                      : (bucketType == ZeroBaseBucketType.categoryExpense
                          ? 'shopping_bag_rounded'
                          : 'flag_rounded'),
                );
                setState(() {
                  _plan = _plan.copyWith(
                    allocations: [..._plan.allocations, newItem],
                    updatedAt: DateTime.now(),
                  );
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _sweepRemainderTo(String targetId) {
    HapticFeedback.mediumImpact();
    setState(() {
      _plan = _budgetService.sweepRemainderToTarget(
        plan: _plan,
        targetId: targetId,
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '100% of unallocated cash swept into target envelope! Zero-Base achieved: Rp 0.',
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.teal.shade700,
      ),
    );
  }

  void _applyRatioPreset(ZeroBaseRatioPreset preset) {
    HapticFeedback.lightImpact();
    setState(() {
      _plan = _budgetService.applyRatioPreset(plan: _plan, preset: preset);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Applied ${preset.label} strategy.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _autoTrimToZero() {
    HapticFeedback.mediumImpact();
    setState(() {
      _plan = _budgetService.autoScaleDiscretionaryToZero(plan: _plan);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Variable envelopes auto-trimmed to balance Rp 0.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _commitAndApply() async {
    if (!_plan.isZeroBaseAchieved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _plan.unallocatedCash > 0
                ? 'Unallocated cash remaining! Sweep ${_currencyFormat.format(_plan.unallocatedCash)} before committing.'
                : 'Over-allocated! Trim ${_currencyFormat.format(-_plan.unallocatedCash)} to reach Rp 0.',
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _budgetService.applyPlanToSystem(_plan);
      HapticFeedback.heavyImpact();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Zero-Base Budget Committed! Monthly caps successfully allocated.',
            ),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context, true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _nextPage() {
    if (_currentStep < 4) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _prevPage() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0C191D) : const Color(0xFFF7F9FA),
      appBar: AppBar(
        title: const Text('Zero-Base Budget Wizard'),
        actions: [
          IconButton(
            tooltip: 'Strategic Split Presets',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _showPresetsSheet(context),
          ),
          IconButton(
            tooltip: 'Save Draft',
            icon: const Icon(Icons.save_outlined),
            onPressed: () async {
              await _budgetService.savePlan(_plan);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Budget draft saved successfully.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // 1. Persistent Sticky Real-Time Balancing HUD
                _buildBalancingHud(isDark),

                // 2. Interactive Step Header Indicator
                _buildStepHeader(isDark),

                // 3. Multi-Step Page View
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (idx) => setState(() => _currentStep = idx),
                    children: [
                      _buildStep1Income(isDark),
                      _buildStepBucketList(
                        ZeroBaseBucketType.fixedBill,
                        isDark,
                        title: 'Fixed Obligations & Bills',
                        subtitle:
                            'Non-negotiable monthly expenses (Rent, PLN, WiFi, Loan installments)',
                        color: Colors.blueAccent,
                      ),
                      _buildStepBucketList(
                        ZeroBaseBucketType.categoryExpense,
                        isDark,
                        title: 'Variable Living Envelopes',
                        subtitle:
                            'Day-to-day spending envelopes (Food, Groceries, Transport, Shopping)',
                        color: Colors.orangeAccent,
                      ),
                      _buildStepBucketList(
                        ZeroBaseBucketType.goalSavings,
                        isDark,
                        title: 'Goals & Wealth Building',
                        subtitle:
                            'Pay Yourself First (Emergency Fund, Investments, Milestones)',
                        color: Colors.tealAccent.shade700,
                        showSweepShortcut: true,
                      ),
                      _buildStep5Review(isDark),
                    ],
                  ),
                ),

                // 4. Bottom Navigation Action Bar
                _buildBottomBar(isDark),
              ],
            ),
    );
  }

  /// Sticky Balancing HUD showing declared income, total allocated, and unallocated status
  Widget _buildBalancingHud(bool isDark) {
    final unallocated = _plan.unallocatedCash;
    final isZero = _plan.isZeroBaseAchieved;
    final isDeficit = unallocated < -0.99;

    Color statusColor;
    String statusTitle;
    IconData statusIcon;

    if (isZero) {
      statusColor = Colors.greenAccent.shade700;
      statusTitle = 'Zero-Base Rp 0 (100% Balanced)';
      statusIcon = Icons.check_circle_rounded;
    } else if (isDeficit) {
      statusColor = Colors.redAccent;
      statusTitle = 'Over-Budget: ${_currencyFormat.format(-unallocated)}';
      statusIcon = Icons.warning_amber_rounded;
    } else {
      statusColor = Colors.amber.shade700;
      statusTitle = 'Unallocated: ${_currencyFormat.format(unallocated)}';
      statusIcon = Icons.hourglass_top_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF132226) : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.white10 : Colors.black12,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Declared Net Income',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    _currencyFormat.format(_plan.declaredIncome),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Icon(statusIcon, color: statusColor, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      statusTitle,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Multi-color segmented allocation progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 7,
              child: Row(
                children: [
                  if (_plan.fixedBillsPercentage > 0)
                    Flexible(
                      flex: (_plan.fixedBillsPercentage * 10).toInt(),
                      child: Container(color: Colors.blueAccent),
                    ),
                  if (_plan.categoryExpensesPercentage > 0)
                    Flexible(
                      flex: (_plan.categoryExpensesPercentage * 10).toInt(),
                      child: Container(color: Colors.orangeAccent),
                    ),
                  if (_plan.goalSavingsPercentage > 0)
                    Flexible(
                      flex: (_plan.goalSavingsPercentage * 10).toInt(),
                      child: Container(color: Colors.tealAccent.shade700),
                    ),
                  if (unallocated > 0)
                    Flexible(
                      flex: ((unallocated / _plan.declaredIncome) * 1000).toInt(),
                      child: Container(
                        color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Step indicators
  Widget _buildStepHeader(bool isDark) {
    final steps = [
      {'title': 'Income', 'icon': Icons.payments_rounded},
      {'title': 'Needs', 'icon': Icons.receipt_long_rounded},
      {'title': 'Living', 'icon': Icons.shopping_bag_rounded},
      {'title': 'Savings', 'icon': Icons.savings_rounded},
      {'title': 'Review', 'icon': Icons.fact_check_rounded},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      color: isDark ? const Color(0xFF0F1E22) : Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(steps.length, (idx) {
          final isSelected = idx == _currentStep;
          final isDone = idx < _currentStep;

          return InkWell(
            onTap: () {
              _pageController.animateToPage(
                idx,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
              );
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: isSelected
                        ? AppColors.darkBg
                        : (isDone ? Colors.teal : Colors.grey.withValues(alpha: 0.2)),
                    child: Icon(
                      steps[idx]['icon'] as IconData,
                      size: 14,
                      color: isSelected
                          ? AppColors.accent
                          : (isDone ? Colors.white : Colors.grey),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    steps[idx]['title'] as String,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected
                          ? (isDark ? Colors.white : Colors.black87)
                          : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  /// Step 1: Income Setup
  Widget _buildStep1Income(bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0,
          color: isDark ? const Color(0xFF15262B) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.teal,
                      child: Icon(Icons.account_balance_wallet_rounded, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Step 1: Declare Monthly Income',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Month: ${DateFormat('MMMM yyyy').format(DateTime.parse('$_monthKey-01'))}',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Declared Net Monthly Income',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _incomeCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: _onIncomeChanged,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    prefixText: 'Rp ',
                    hintText: '10000000',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: isDark ? const Color(0xFF1E3238) : Colors.grey.shade50,
                  ),
                ),
                const SizedBox(height: 14),

                // Quick nominal chips
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [5000000, 10000000, 15000000, 20000000, 30000000].map((amt) {
                    return ActionChip(
                      label: Text('Rp ${(amt / 1000000).toInt()} Juta'),
                      onPressed: () {
                        _incomeCtrl.text = amt.toString();
                        _onIncomeChanged(amt.toString());
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // Primary funding pocket selector
                const Text(
                  'Primary Funding Pocket',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _plan.fundingPocketId ??
                      (_pockets.isNotEmpty ? _pockets.first.id : null),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _pockets.map((p) {
                    return DropdownMenuItem<String>(
                      value: p.id,
                      child: Text('${p.name} (${_currencyFormat.format(p.balance)})'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _plan = _plan.copyWith(fundingPocketId: val);
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Educational invariant banner
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: isDark ? 0.15 : 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.blueAccent),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Zero-Base Invariant: Assign 100% of declared income into pockets, fixed bills, and goals until unallocated cash reaches exactly Rp 0.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Steps 2, 3, 4: Generic Bucket List Builder (Fixed Bills, Category Living, Goals)
  Widget _buildStepBucketList(
    ZeroBaseBucketType bucketType,
    bool isDark, {
    required String title,
    required String subtitle,
    required Color color,
    bool showSweepShortcut = false,
  }) {
    final items = _plan.allocations
        .where((a) => a.bucketType == bucketType)
        .toList();

    final bucketTotal = items.fold(0.0, (s, a) => s + a.allocatedAmount);
    final percentage = _plan.declaredIncome > 0
        ? (bucketTotal / _plan.declaredIncome) * 100
        : 0.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Subheader summary card
        Card(
          elevation: 0,
          color: color.withValues(alpha: isDark ? 0.15 : 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: color.withValues(alpha: 0.3)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _currencyFormat.format(bucketTotal),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    Text(
                      '${percentage.toStringAsFixed(1)}% of Income',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Remainder Sweep Shortcut Card (for Goal/Savings step)
        if (showSweepShortcut && _plan.unallocatedCash > 0)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal.shade700, Colors.teal.shade900],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: AppColors.accent, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '1-Tap Envelope Sweep',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'Sweep remaining ${_currencyFormat.format(_plan.unallocatedCash)} into your main goal to achieve Rp 0.',
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.darkBg,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  onPressed: () {
                    final target = items.isNotEmpty ? items.first.targetId : 'emergency_fund';
                    _sweepRemainderTo(target);
                  },
                  child: const Text('Sweep All', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

        // Allocation line items
        ...items.map((item) => _buildAllocationCard(item, isDark)),

        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _addNewAllocationItem(bucketType),
          icon: const Icon(Icons.add, size: 18),
          label: Text('Add Custom ${bucketType.shortName} Item'),
        ),
      ],
    );
  }

  /// Individual allocation card with quick amount adjust steppers
  Widget _buildAllocationCard(ZeroBaseAllocationItem item, bool isDark) {
    final share = _plan.declaredIncome > 0
        ? (item.allocatedAmount / _plan.declaredIncome) * 100
        : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: isDark ? const Color(0xFF15262B) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: isDark ? Colors.white12 : Colors.grey.shade100,
              child: const Icon(Icons.folder_open_rounded, size: 18, color: Colors.teal),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  Text(
                    '${share.toStringAsFixed(1)}% of income',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _currencyFormat.format(item.allocatedAmount),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, size: 18),
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                      onPressed: () {
                        _updateAllocationAmount(item.id, item.allocatedAmount - 100000.0);
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                      onPressed: () {
                        _updateAllocationAmount(item.id, item.allocatedAmount + 100000.0);
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.blueGrey),
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                      onPressed: () => _showEditAmountDialog(item),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showEditAmountDialog(ZeroBaseAllocationItem item) {
    final ctrl = TextEditingController(text: item.allocatedAmount.toStringAsFixed(0));
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit ${item.name} Allocation'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Monthly Nominal',
            prefixText: 'Rp ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final amt = double.tryParse(ctrl.text.trim()) ?? item.allocatedAmount;
              _updateAllocationAmount(item.id, amt);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  /// Step 5: Final Review & Sweep
  Widget _buildStep5Review(bool isDark) {
    final isZero = _plan.isZeroBaseAchieved;
    final unallocated = _plan.unallocatedCash;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Status Hero Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isZero
                  ? [Colors.teal.shade800, const Color(0xFF0E323B)]
                  : [Colors.deepOrange.shade800, const Color(0xFF3B1E0E)],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(
                isZero ? Icons.verified_rounded : Icons.pending_actions_rounded,
                size: 48,
                color: isZero ? AppColors.accent : Colors.amberAccent,
              ),
              const SizedBox(height: 12),
              Text(
                isZero
                    ? 'Zero-Base Invariant Achieved!'
                    : (unallocated > 0
                        ? 'Unallocated Cash Remains'
                        : 'Over-Budget Deficit'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isZero
                    ? '100% of declared income has been assigned to designated jobs. Exactly Rp 0 unallocated.'
                    : (unallocated > 0
                        ? '${_currencyFormat.format(unallocated)} is unassigned. Sweep into a goal below to reach Rp 0.'
                        : 'Allocations exceed income by ${_currencyFormat.format(-unallocated)}. Auto-trim to balance.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Quick Sweep / Auto-Trim action if not Rp 0
        if (!isZero) ...[
          if (unallocated > 0)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.darkBg,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.auto_awesome),
              label: Text(
                'Sweep ${_currencyFormat.format(unallocated)} to Emergency Goal',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                final goals = _plan.allocations
                    .where((a) => a.bucketType == ZeroBaseBucketType.goalSavings)
                    .toList();
                final targetId = goals.isNotEmpty ? goals.first.targetId : 'emergency_fund';
                _sweepRemainderTo(targetId);
              },
            )
          else
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.auto_fix_high),
              label: const Text(
                'Auto-Trim Variable Envelopes to Rp 0',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: _autoTrimToZero,
            ),
          const SizedBox(height: 18),
        ],

        // Breakdown Summary Cards
        _buildBreakdownTile(
          'Declared Income',
          _plan.declaredIncome,
          100.0,
          Colors.teal,
          isDark,
        ),
        _buildBreakdownTile(
          '1. Fixed Obligations (Needs)',
          _plan.totalFixedBills,
          _plan.fixedBillsPercentage,
          Colors.blueAccent,
          isDark,
        ),
        _buildBreakdownTile(
          '2. Variable Envelopes (Living)',
          _plan.totalCategoryExpenses,
          _plan.categoryExpensesPercentage,
          Colors.orangeAccent,
          isDark,
        ),
        _buildBreakdownTile(
          '3. Goal & Savings (Future)',
          _plan.totalGoalSavings,
          _plan.goalSavingsPercentage,
          Colors.tealAccent.shade700,
          isDark,
        ),
        _buildBreakdownTile(
          'Unallocated Balance',
          _plan.unallocatedCash,
          _plan.declaredIncome > 0
              ? (_plan.unallocatedCash / _plan.declaredIncome) * 100
              : 0.0,
          isZero ? Colors.green : Colors.amber,
          isDark,
          isHighlighted: true,
        ),
        const SizedBox(height: 24),

        // Final Commit Button
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: isZero ? AppColors.darkBg : Colors.grey,
            foregroundColor: AppColors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: isZero && !_isSaving ? _commitAndApply : null,
          child: _isSaving
              ? const CircularProgressIndicator(color: Colors.white)
              : const Text(
                  'Commit & Apply Envelopes',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }

  Widget _buildBreakdownTile(
    String label,
    double amount,
    double percentage,
    Color color,
    bool isDark, {
    bool isHighlighted = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isHighlighted
            ? color.withValues(alpha: isDark ? 0.2 : 0.1)
            : (isDark ? const Color(0xFF15262B) : Colors.white),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isHighlighted
              ? color
              : (isDark ? Colors.white10 : Colors.black12),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(width: 4, height: 24, color: color),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _currencyFormat.format(amount),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isHighlighted ? color : null,
                ),
              ),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Bottom control bar
  Widget _buildBottomBar(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F1E22) : Colors.white,
        border: Border(top: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentStep > 0)
            OutlinedButton.icon(
              onPressed: _prevPage,
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Back'),
            )
          else
            const SizedBox.shrink(),
          if (_currentStep < 4)
            ElevatedButton.icon(
              onPressed: _nextPage,
              icon: const Icon(Icons.arrow_forward, size: 16),
              label: const Text('Next Step'),
            )
          else
            const SizedBox.shrink(),
        ],
      ),
    );
  }

  void _showPresetsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select Strategic Ratio Preset',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...ZeroBaseRatioPreset.values.map((preset) {
              return ListTile(
                title: Text(preset.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(preset.description, style: const TextStyle(fontSize: 11)),
                onTap: () {
                  Navigator.pop(ctx);
                  _applyRatioPreset(preset);
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}
