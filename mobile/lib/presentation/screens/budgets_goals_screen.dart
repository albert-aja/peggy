import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/goal.dart';
import 'package:peggy/domain/entities/category_budget_entity.dart';
import 'package:peggy/domain/services/category_budget_service.dart';
import 'package:peggy/domain/services/goal_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/widgets/goal_milestone_detail_sheet.dart';
import 'package:peggy/domain/services/local_workflow_memory.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/presentation/screens/local_personalization_screen.dart';
import 'package:peggy/presentation/screens/zero_base_budget_wizard_screen.dart';
import 'package:peggy/presentation/widgets/zero_base_budget_card.dart';
import 'package:uuid/uuid.dart';

class BudgetGoalScreen extends StatefulWidget {
  final int initialTabIndex;
  const BudgetGoalScreen({super.key, this.initialTabIndex = 0});

  @override
  State<BudgetGoalScreen> createState() => _BudgetGoalScreenState();
}

class _BudgetGoalScreenState extends State<BudgetGoalScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final CategoryBudgetService _budgetService = CategoryBudgetService();
  final GoalService _goalService = GoalService();
  final PocketService _pocketService = PocketService();

  DateTime _selectedMonth = DateTime.now();
  CategoryBudgetSummaryReport? _report;
  bool _isLoading = true;
  bool _isLoadingGoals = true;
  String _selectedGoalFilter = 'all'; // 'all', 'shared', 'wishlist', 'saving', 'purchased'
  Map<String, double> _categoryWeights = {};
  Map<String, double> _goalWeights = {};
  String? _preferenceScope;
  bool _personalizedOrder = false;

  Future<void> _loadChoiceOrder() async {
    final scope = SupabaseAuthService().currentUserId;
    final memory = LocalWorkflowMemory(userScope: scope);
    try {
      final categories = await memory.choiceWeights('budget_category');
      final goals = await memory.choiceWeights('allocation_target');
      if (!mounted || SupabaseAuthService().currentUserId != scope) return;
      setState(() {
        _preferenceScope = scope;
        _categoryWeights = categories;
        _goalWeights = goals;
      });
    } on Exception catch (error) {
      debugPrint('Local budget ordering unavailable: ${error.runtimeType}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Local choice ordering unavailable; original order retained.')));
      }
    }
  }

  List<T> _ordered<T>(Iterable<T> items, String Function(T) id,
      Map<String, double> weights) {
    final result = items.toList();
    if (!_personalizedOrder ||
        SupabaseAuthService().currentUserId != _preferenceScope) {
      return result;
    }
    final original = {for (var i = 0; i < result.length; i++) id(result[i]): i};
    result.sort((a, b) {
      final left = weights[id(a)] ?? 0;
      final right = weights[id(b)] ?? 0;
      final compared = (right >= 3 ? right : 0)
          .compareTo(left >= 3 ? left : 0);
      return compared != 0 ? compared : original[id(a)]!.compareTo(original[id(b)]!);
    });
    return result;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTabIndex);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _goalService.addListener(_onGoalsUpdated);
    _loadBudgets();
    _loadGoals();
    _loadChoiceOrder();
  }

  @override
  void dispose() {
    _goalService.removeListener(_onGoalsUpdated);
    _tabController.dispose();
    super.dispose();
  }

  void _onGoalsUpdated() {
    if (mounted) setState(() {});
  }

  Future<void> _loadGoals() async {
    setState(() => _isLoadingGoals = true);
    await _goalService.initialize();
    await _pocketService.initialize();
    if (mounted) setState(() => _isLoadingGoals = false);
  }

  Future<void> _loadBudgets() async {
    setState(() => _isLoading = true);
    final rep = await _budgetService.getBudgetReport(month: _selectedMonth);
    // Background check alerts
    _budgetService.checkAndDispatchBudgetAlerts(month: _selectedMonth);
    if (mounted) {
      setState(() {
        _report = rep;
        _isLoading = false;
      });
    }
  }

  void _prevMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
    _loadBudgets();
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    });
    _loadBudgets();
  }

  void _resetToCurrentMonth() {
    setState(() {
      _selectedMonth = DateTime.now();
    });
    _loadBudgets();
  }

  void _showSetBudgetDialog({CategoryBudgetReportItem? existing}) {
    final draftScope = SupabaseAuthService().currentUserId;
    String selectedCatId = existing?.categoryId ?? 'food';
    final limitCtrl = TextEditingController(
      text: existing != null ? existing.monthlyLimit.toStringAsFixed(0) : '1500000',
    );
    bool rollover = existing != null ? existing.rolloverAmount > 0 : false;
    double warningPct = existing?.warningThreshold ?? 0.80;

    final availableCategories = [
      {'id': 'food', 'name': 'Food & Dining', 'icon': Icons.restaurant, 'color': Colors.orange},
      {'id': 'transport', 'name': 'Transportation', 'icon': Icons.directions_car, 'color': Colors.blue},
      {'id': 'utilities', 'name': 'Utilities & Bills', 'icon': Icons.electric_bolt, 'color': Colors.amber[700]!},
      {'id': 'entertainment', 'name': 'Entertainment', 'icon': Icons.movie, 'color': Colors.purple},
      {'id': 'shopping', 'name': 'Shopping', 'icon': Icons.shopping_bag, 'color': Colors.pink},
      {'id': 'health', 'name': 'Health & Medical', 'icon': Icons.health_and_safety, 'color': Colors.red},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    existing != null ? 'Edit Category Budget' : 'Set Category Budget',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  if (existing != null)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () async {
                        await _budgetService.removeBudget(existing.categoryId);
                        Navigator.pop(ctx);
                        _loadBudgets();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              // Category Dropdown
              DropdownButtonFormField<String>(
                value: selectedCatId,
                decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                items: availableCategories.map((c) {
                  return DropdownMenuItem<String>(
                    value: c['id'] as String,
                    child: Row(
                      children: [
                        Icon(c['icon'] as IconData, color: c['color'] as Color, size: 20),
                        const SizedBox(width: 10),
                        Text(c['name'] as String),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: existing == null ? (val) => setSheetState(() => selectedCatId = val ?? 'food') : null,
              ),
              const SizedBox(height: 16),
              // Monthly Limit TextField
              TextField(
                controller: limitCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monthly Budget Limit',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              // Quick Amount Preset Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [500000, 1000000, 2500000, 5000000].map((amt) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text('Rp ${(amt / 1000).toInt()}k'),
                        onPressed: () => setSheetState(() => limitCtrl.text = amt.toString()),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              // Rollover Switch
              SwitchListTile(
                title: const Text('Unused Budget Rollover'),
                subtitle: const Text('Add remaining surplus from previous month to this month\'s cap'),
                value: rollover,
                onChanged: (val) => setSheetState(() => rollover = val),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 8),
              // Warning Threshold Slider
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Warning Alert Threshold'),
                  Text('${(warningPct * 100).toInt()}%', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              Slider(
                value: warningPct,
                min: 0.50,
                max: 0.95,
                divisions: 9,
                label: '${(warningPct * 100).toInt()}%',
                onChanged: (val) => setSheetState(() => warningPct = val),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  if (SupabaseAuthService().currentUserId != draftScope) {
                    Navigator.pop(ctx);
                    messenger.showSnackBar(const SnackBar(
                        content: Text('Account changed. Reopen this budget.')));
                    return;
                  }
                  final limit = double.tryParse(limitCtrl.text.trim());
                  if (limit == null || !limit.isFinite || limit <= 0) {
                    messenger.showSnackBar(const SnackBar(
                        content: Text('Enter a positive finite budget limit.')));
                    return;
                  }
                  Navigator.pop(ctx);
                  final scope = SupabaseAuthService().currentUserId;
                  final eventId = const Uuid().v4();
                  try {
                    await _budgetService.setBudget(
                      categoryId: selectedCatId,
                      monthlyLimit: limit,
                      rollover: rollover,
                      warningThreshold: warningPct,
                    );
                  } on Exception catch (error) {
                    debugPrint('Budget save failed: ${error.runtimeType}');
                    if (mounted) {
                      messenger.showSnackBar(const SnackBar(
                          content: Text('Budget could not be saved. Try again.')));
                    }
                    return;
                  }
                  if (SupabaseAuthService().currentUserId == scope) {
                    try {
                      await LocalWorkflowMemory(userScope: scope).recordChoice(
                          context: 'budget_category', value: selectedCatId,
                          eventId: eventId);
                    } on Exception catch (error) {
                      debugPrint('Budget preference save failed: ${error.runtimeType}');
                      if (mounted) {
                        messenger.showSnackBar(
                            const SnackBar(content: Text(
                                'Budget saved; local preference could not be saved.')));
                      }
                    }
                  }
                  if (mounted) {
                    _loadChoiceOrder();
                    _loadBudgets();
                  }
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Save Budget'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReportDialog() async {
    final csv = await _budgetService.exportBudgetReportToCsv(month: _selectedMonth);
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.assessment_outlined, color: Colors.blue),
            SizedBox(width: 8),
            Text('Budget Report (CSV)'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Performance breakdown for ${DateFormat('MMMM yyyy').format(_selectedMonth)}',
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                ),
                child: Text(
                  csv,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 10),
                  maxLines: 12,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton.icon(
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy CSV'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: csv));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Budget performance report copied to clipboard!'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openProductUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return;

    Uri? uri;
    try {
      if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
        uri = Uri.parse('https://$trimmed');
      } else {
        uri = Uri.parse(trimmed);
      }
    } catch (_) {}

    if (uri != null) {
      try {
        final canLaunch = await canLaunchUrl(uri);
        if (canLaunch) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return;
        }
      } catch (_) {}
    }

    if (mounted) {
      Clipboard.setData(ClipboardData(text: trimmed));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product link copied to clipboard!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showAddGoalDialog({Goal? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final targetCtrl = TextEditingController(
      text: existing != null && existing.targetAmount > 0
          ? existing.targetAmount.toStringAsFixed(0)
          : '',
    );
    final urlCtrl = TextEditingController(text: existing?.productUrl ?? '');
    final notesCtrl = TextEditingController(text: existing?.description ?? '');
    GoalPriority priority = existing?.priority ?? GoalPriority.medium;
    DateTime? targetDate = existing?.targetDate;
    String? selectedPocketId = existing?.pocketId;
    bool isShared = existing?.isShared ?? false;

    final pockets = _pocketService.getAll();
    if (selectedPocketId == null && pockets.isNotEmpty) {
      selectedPocketId = pockets.first.id;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      existing == null ? 'Add to Wishlist / Goals' : 'Edit Wishlist / Goal',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Item / Goal Name *',
                    hintText: 'e.g. Sony WH-1000XM5, Trip to Japan',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.bookmark_border),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: targetCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Estimated Target Price *',
                    hintText: 'e.g. 4500000',
                    prefixText: 'Rp ',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: urlCtrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Product Link (Optional)',
                    hintText: 'Paste online store / e-commerce URL',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.link),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<GoalPriority>(
                        value: priority,
                        decoration: const InputDecoration(
                          labelText: 'Priority',
                          border: OutlineInputBorder(),
                        ),
                        items: GoalPriority.values.map((p) {
                          return DropdownMenuItem(
                            value: p,
                            child: Row(
                              children: [
                                CircleAvatar(radius: 5, backgroundColor: p.color),
                                const SizedBox(width: 8),
                                Text(p.displayName),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setSheetState(() => priority = val);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        ),
                        icon: const Icon(Icons.calendar_today, size: 18),
                        label: Text(
                          targetDate != null
                              ? DateFormat('d MMM yyyy').format(targetDate!)
                              : 'Target Date',
                          style: TextStyle(
                            fontSize: 13,
                            color: targetDate != null ? null : Colors.grey,
                          ),
                        ),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: targetDate ?? DateTime.now().add(const Duration(days: 30)),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                          );
                          if (picked != null) {
                            setSheetState(() => targetDate = picked);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (pockets.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedPocketId,
                    decoration: const InputDecoration(
                      labelText: 'Fund from Pocket',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                    ),
                    items: pockets.map((p) {
                      return DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.name} (${p.formattedBalance})'),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setSheetState(() => selectedPocketId = val);
                    },
                  ),
                ],
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('Collaborative Shared Goal'),
                  subtitle: const Text('Enable milestone checkpoints & invite partner/friends'),
                  secondary: const Icon(Icons.groups_outlined, color: Colors.indigo),
                  value: isShared,
                  onChanged: (val) => setSheetState(() => isShared = val),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes / Motivation',
                    hintText: 'Why do you want this? Any discount codes or specs?',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () async {
                    final title = titleCtrl.text.trim();
                    final target = double.tryParse(targetCtrl.text.trim());
                    if (title.isEmpty || target == null || target <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter a valid title and target amount.')),
                      );
                      return;
                    }

                    Navigator.pop(ctx);
                    if (existing == null) {
                      await _goalService.createGoal(
                        title: title,
                        targetAmount: target,
                        productUrl: urlCtrl.text.trim().isNotEmpty ? urlCtrl.text.trim() : null,
                        description: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : null,
                        priority: priority,
                        targetDate: targetDate,
                        pocketId: selectedPocketId,
                        isShared: isShared,
                      );
                    } else {
                      await _goalService.updateGoal(
                        existing.copyWith(
                          title: title,
                          targetAmount: target,
                          productUrl: urlCtrl.text.trim().isNotEmpty ? urlCtrl.text.trim() : null,
                          description: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : null,
                          priority: priority,
                          targetDate: targetDate,
                          pocketId: selectedPocketId,
                          isShared: isShared,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(existing == null ? 'Save to Wishlist' : 'Update Goal'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAllocateDialog(Goal goal) async {
    final controller = TextEditingController(
      text: goal.remainingAmount > 0
          ? (goal.remainingAmount > 500000 ? '500000' : goal.remainingAmount.toStringAsFixed(0))
          : '100000',
    );
    final pockets = _pocketService.getAll();
    if (pockets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Create an available pocket before allocating funds.')));
      return;
    }
    final scope = SupabaseAuthService().currentUserId;
    List<String> suggestedSources = [];
    try {
      suggestedSources = await LocalWorkflowMemory(userScope: scope)
          .rankedChoices('goal_source:${goal.id}',
              pockets.where((p) => p.currency == goal.currency && !p.isShared)
                  .map((p) => p.id).toSet());
    } on Exception catch (error) {
      debugPrint('Allocation suggestions unavailable: ${error.runtimeType}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Local allocation suggestions unavailable.')));
      }
    }
    if (!mounted || SupabaseAuthService().currentUserId != scope) return;
    String? selectedPocketId = goal.pocketId;
    if (!pockets.any((p) => p.id == selectedPocketId)) {
      selectedPocketId = pockets.first.id;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final chosenPocket = pockets.firstWhere(
            (p) => p.id == selectedPocketId,
            orElse: () => pockets.first,
          );

          return AlertDialog(
            title: Text('Virtually Allocate Funds to ${goal.title}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Target: ${goal.formattedTarget('Rp')} • Remaining: ${goal.formattedRemaining('Rp')}',
                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  for (final id in suggestedSources)
                    TextButton(
                      onPressed: () => setDialogState(() => selectedPocketId = id),
                      child: Text('Use previously chosen source: '
                          '${pockets.firstWhere((p) => p.id == id).name}'),
                    ),
                  if (pockets.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      value: selectedPocketId,
                      decoration: const InputDecoration(
                        labelText: 'Source Pocket',
                        border: OutlineInputBorder(),
                      ),
                      items: pockets.map((p) {
                        return DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.name} (${p.formattedBalance})'),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setDialogState(() => selectedPocketId = val);
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Allocation Amount',
                      prefixText: 'Rp ',
                      border: const OutlineInputBorder(),
                      helperText: 'Available in ${chosenPocket.name}: ${chosenPocket.formattedBalance}',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  if (SupabaseAuthService().currentUserId != scope) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Account changed. Reopen this allocation.')));
                    return;
                  }
                  final amt = double.tryParse(controller.text.trim());
                  if (amt == null || amt <= 0) return;

                  try {
                    await _goalService.allocateFunds(
                      goalId: goal.id,
                      amount: amt,
                      pocketId: selectedPocketId,
                    );
                    if (!mounted || !ctx.mounted) return;
                    _loadChoiceOrder();
                    Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Virtually allocated Rp ${PeepMask.fmt(NumberFormat('#,###'), amt)} to ${goal.title}!'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Allocation failed: $e')),
                    );
                  }
                },
                child: const Text('Allocate Funds'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showReleaseDialog(Goal goal) {
    final controller = TextEditingController(
      text: goal.allocatedAmount.toStringAsFixed(0),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Release Funds from ${goal.title}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Currently Allocated: ${goal.formattedAllocated('Rp')}',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount to Release back to Pocket',
                prefixText: 'Rp ',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(controller.text.trim());
              if (amt == null || amt <= 0) return;

              try {
                await _goalService.releaseFunds(
                  goalId: goal.id,
                  amount: amt,
                );
                Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Released Rp ${PeepMask.fmt(NumberFormat('#,###'), amt)} from ${goal.title}'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Release failed: $e')),
                );
              }
            },
            child: const Text('Release'),
          ),
        ],
      ),
    );
  }

  void _confirmMarkPurchased(Goal goal) {
    bool createTx = true;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.celebration, color: Colors.amber),
              const SizedBox(width: 8),
              Expanded(child: Text('Bought ${goal.title}?')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Congratulations on getting this item! Would you like to mark it as purchased?'),
              const SizedBox(height: 12),
              if (goal.pocketId != null)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: createTx,
                  title: const Text('Record expense transaction in Peggy ledger', style: TextStyle(fontSize: 13)),
                  subtitle: Text(
                    'Will deduct ${goal.formattedAllocated('Rp')} from linked Pocket',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  onChanged: (val) {
                    setDlgState(() => createTx = val ?? true);
                  },
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
              onPressed: () async {
                await _goalService.markPurchased(
                  goalId: goal.id,
                  createTransaction: createTx,
                );
                Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${goal.title} marked as purchased! 🎉'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text('Mark Purchased'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteGoal(Goal goal) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Wishlist Item?'),
        content: Text('Are you sure you want to remove "${goal.title}"? Any virtually allocated funds will be returned.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              await _goalService.deleteGoal(goal.id);
              Navigator.pop(ctx);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context);
    final symbol = theme.currencySymbol;
    final isBudgetsTab = _tabController.index == 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        title: const Text('Budgets & Goals', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        actions: [
          IconButton(
            tooltip: _personalizedOrder
                ? 'Restore original ordering'
                : 'Order by repeated saved choices',
            icon: Icon(_personalizedOrder ? Icons.sort : Icons.sort_by_alpha, color: Colors.white),
            onPressed: () async {
              await _loadChoiceOrder();
              if (mounted) setState(() => _personalizedOrder = !_personalizedOrder);
            },
          ),
          IconButton(
            tooltip: 'Local patterns and memory',
            icon: const Icon(Icons.memory, color: Colors.white),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute<void>(
                  builder: (_) => const LocalPersonalizationScreen()));
              if (mounted) _loadChoiceOrder();
            },
          ),
          IconButton(
            tooltip: 'Zero-Base Envelope Wizard',
            icon: const Icon(Icons.auto_awesome_mosaic_rounded, color: Colors.white),
            onPressed: () async {
              final monthKey = DateFormat('yyyy-MM').format(_selectedMonth);
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ZeroBaseBudgetWizardScreen(initialMonthKey: monthKey),
                ),
              );
              if (mounted) _loadBudgets();
            },
          ),
          if (isBudgetsTab)
            IconButton(
              icon: const Icon(Icons.file_download_outlined, color: Colors.white),
              tooltip: 'Export Report (CSV)',
              onPressed: _showReportDialog,
            ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: Colors.white),
            tooltip: isBudgetsTab ? 'Set Budget' : 'Add to Wishlist',
            onPressed: () => isBudgetsTab ? _showSetBudgetDialog() : _showAddGoalDialog(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.pie_chart), text: 'Category Budgets'),
            Tab(icon: Icon(Icons.bookmark_added_outlined), text: 'Savings Goals'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. Budgets & Reporting View
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadBudgets,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Month Navigator
                      _buildMonthNavigator(),
                      const SizedBox(height: 12),
                      // Zero-Base Budget ("Envelope Sweep") Summary Card
                      ZeroBaseBudgetCard(
                        selectedMonth: _selectedMonth,
                        onPlanUpdated: _loadBudgets,
                      ),
                      const SizedBox(height: 12),
                      // Summary Analytics Card
                      if (_report != null) _buildSummaryAnalyticsCard(symbol),
                      const SizedBox(height: 16),
                      // Section Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Category Caps & Burn Rates', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          TextButton.icon(
                            onPressed: () => _showSetBudgetDialog(),
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add Cap'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Category Budget List Cards
                      if (_report == null || _report!.items.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: Text('No budgets configured. Tap + to set a category budget.')),
                        )
                      else
                        ..._ordered(_report!.items,
                            (item) => item.categoryId, _categoryWeights)
                            .map((item) => _buildBudgetCard(item, symbol)),
                    ],
                  ),
                ),

          // 2. Wishlist & Goals View
          _buildGoalsTab(symbol),
        ],
      ),
    );
  }

  Widget _buildGoalsTab(String symbol) {
    if (_isLoadingGoals) {
      return const Center(child: CircularProgressIndicator());
    }

    final allGoals = _goalService.goals;
    List<Goal> filtered;
    switch (_selectedGoalFilter) {
      case 'shared':
        filtered = _goalService.getSharedGoals();
        break;
      case 'wishlist':
        filtered = _goalService.getWishlistItems();
        break;
      case 'saving':
        filtered = _goalService.getActiveGoals();
        break;
      case 'purchased':
        filtered = _goalService.getCompletedGoals();
        break;
      case 'all':
      default:
        filtered = allGoals;
        break;
    }

    filtered = _ordered(filtered, (goal) => goal.id, _goalWeights);
    return RefreshIndicator(
      onRefresh: _loadGoals,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildGoalsSummaryCard(symbol),
          const SizedBox(height: 16),
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildGoalFilterChip('all', 'All (${allGoals.length})'),
                const SizedBox(width: 8),
                _buildGoalFilterChip('shared', '👥 Shared (${_goalService.getSharedGoals().length})'),
                const SizedBox(width: 8),
                _buildGoalFilterChip('saving', 'Saving (${_goalService.getActiveGoals().length})'),
                const SizedBox(width: 8),
                _buildGoalFilterChip('wishlist', 'Wishlist (${_goalService.getWishlistItems().length})'),
                const SizedBox(width: 8),
                _buildGoalFilterChip('purchased', 'Purchased (${_goalService.getCompletedGoals().length})'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.all(36),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.bookmark_outline, size: 54, color: Colors.grey[400]),
                    const SizedBox(height: 12),
                    Text(
                      'No items in this category',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey[700]),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tap + to add an item or product link to your wishlist.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          else
            ...filtered.map((g) => _buildGoalCard(g, symbol)),
        ],
      ),
    );
  }

  Widget _buildGoalFilterChip(String key, String label) {
    final isSelected = _selectedGoalFilter == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedGoalFilter = key),
    );
  }

  Widget _buildGoalsSummaryCard(String symbol) {
    final totalWishlist = _goalService.totalWishlistValue;
    final totalAllocated = _goalService.totalAllocatedValue;
    final purchased = _goalService.purchasedCount;
    final formatter = NumberFormat('#,###');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.stars, color: AppColors.primaryNavy, size: 20),
                  SizedBox(width: 8),
                  Text('Wishlist & Goals Portfolio', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primaryNavy)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.incomeGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$purchased Bought',
                  style: const TextStyle(color: AppColors.incomeGreen, fontWeight: FontWeight.bold, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Wishlist Target', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 2),
                    Text(
                      '$symbol ${formatter.format(totalWishlist)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Virtually Allocated', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 2),
                    Text(
                      '$symbol ${formatter.format(totalAllocated)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(Goal goal, String symbol) {
    final domain = goal.cleanProductDomain;
    final isPurchased = goal.isPurchased;
    final currentMilestone = goal.currentMilestone;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => GoalMilestoneDetailSheet.show(context, goal, symbol: symbol),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            decoration: isPurchased ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        if (goal.description != null && goal.description!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            goal.description!,
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, size: 20),
                    onSelected: (val) {
                      if (val == 'edit') {
                        _showAddGoalDialog(existing: goal);
                      } else if (val == 'milestones') {
                        GoalMilestoneDetailSheet.show(context, goal, symbol: symbol);
                      } else if (val == 'delete') {
                        _confirmDeleteGoal(goal);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'milestones', child: Text('Milestones & Stats')),
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Badges row: Priority, Status, Product Link, Shared, Milestone
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: goal.priority.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${goal.priority.displayName} Priority',
                      style: TextStyle(color: goal.priority.color, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: goal.status.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      goal.status.displayName,
                      style: TextStyle(color: goal.status.color, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (goal.isShared)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.indigo.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.groups, size: 12, color: Colors.indigo),
                          const SizedBox(width: 4),
                          Text(
                            'Shared (${goal.members.length})',
                            style: const TextStyle(color: Colors.indigo, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  if (currentMilestone != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: currentMilestone.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(currentMilestone.icon, size: 12, color: currentMilestone.color),
                          const SizedBox(width: 4),
                          Text(
                            '${currentMilestone.title} (${currentMilestone.targetPercentage}%)',
                            style: TextStyle(color: currentMilestone.color, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  if (goal.hasProductLink)
                    InkWell(
                      onTap: () => _openProductUrl(goal.productUrl!),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.indigo.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.indigo.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.open_in_new, size: 12, color: Colors.indigo),
                            const SizedBox(width: 4),
                            Text(
                              domain ?? 'Product Link',
                              style: const TextStyle(color: Colors.indigo, fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (goal.targetDate != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        goal.daysUntilTarget != null && goal.daysUntilTarget! >= 0
                            ? '${goal.daysUntilTarget}d left (${DateFormat('d MMM yyyy').format(goal.targetDate!)})'
                            : 'Target: ${DateFormat('d MMM yyyy').format(goal.targetDate!)}',
                        style: TextStyle(color: Colors.grey[700], fontSize: 11),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Progress numbers
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${goal.formattedAllocated(symbol)} / ${goal.formattedTarget(symbol)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  Text(
                    '${goal.percentage}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: goal.isFullyFunded ? Colors.green : Colors.blue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: goal.progressRatio,
                  minHeight: 8,
                  backgroundColor: Colors.grey.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    goal.isFullyFunded ? Colors.green : Colors.blueAccent,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Mini milestone checkpoints row (25%, 50%, 75%, 100%)
              Row(
                children: goal.milestones.map((m) {
                  final isUnlocked = m.isAchieved;
                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: isUnlocked ? m.color.withValues(alpha: 0.16) : Colors.grey.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isUnlocked ? m.color.withValues(alpha: 0.6) : Colors.transparent,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isUnlocked ? Icons.check_circle : m.icon,
                            size: 11,
                            color: isUnlocked ? m.color : Colors.grey[400],
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${m.targetPercentage}%',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isUnlocked ? m.color : Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),

              // Remaining or Purchased status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isPurchased
                        ? 'Bought on ${DateFormat('d MMM yyyy').format(goal.purchasedAt ?? goal.updatedAt)}'
                        : (goal.isFullyFunded ? 'Ready to buy!' : 'Remaining: ${goal.formattedRemaining(symbol)}'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isPurchased ? Colors.teal : (goal.isFullyFunded ? Colors.green : Colors.grey[600]),
                    ),
                  ),
                  if (!isPurchased && goal.nextMilestone != null)
                    Text(
                      'Next: ${goal.nextMilestone!.title}',
                      style: TextStyle(fontSize: 11, color: goal.nextMilestone!.color, fontWeight: FontWeight.bold),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    icon: const Icon(Icons.emoji_events_outlined, size: 14, color: Colors.amber),
                    label: const Text('Milestones', style: TextStyle(fontSize: 12)),
                    onPressed: () => GoalMilestoneDetailSheet.show(context, goal, symbol: symbol),
                  ),
                  const SizedBox(width: 8),
                  if (!isPurchased) ...[
                    if (goal.allocatedAmount > 0) ...[
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        onPressed: () => _showReleaseDialog(goal),
                        child: const Text('Release', style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 8),
                    ],
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      icon: const Icon(Icons.add, size: 14),
                      label: const Text('Allocate', style: TextStyle(fontSize: 12)),
                      onPressed: () => _showAllocateDialog(goal),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      icon: const Icon(Icons.check, size: 14),
                      label: const Text('Bought', style: TextStyle(fontSize: 12)),
                      onPressed: () => _confirmMarkPurchased(goal),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthNavigator() {
    final format = DateFormat('MMMM yyyy');
    final isCurrent = _selectedMonth.year == DateTime.now().year && _selectedMonth.month == DateTime.now().month;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left, color: AppColors.primaryNavy),
            onPressed: _prevMonth,
          ),
          InkWell(
            onTap: _resetToCurrentMonth,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  Text(
                    format.format(_selectedMonth),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primaryNavy),
                  ),
                  if (isCurrent) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('Current', style: TextStyle(color: AppColors.primaryBlue, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right, color: AppColors.primaryNavy),
            onPressed: _nextMonth,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryAnalyticsCard(String symbol) {
    final rep = _report!;
    final pct = rep.overallProgressRatio.clamp(0.0, 1.0);
    final isExceeded = rep.totalSpent > rep.totalBudget;

    Color gaugeColor = Colors.green;
    if (isExceeded) {
      gaugeColor = Colors.red;
    } else if (pct >= 0.80) {
      gaugeColor = Colors.orange;
    }

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              gaugeColor.withValues(alpha: 0.12),
              Colors.transparent,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Monthly Budget Overview',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.grey[800]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: gaugeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    rep.exceededCount > 0
                        ? '${rep.exceededCount} Over Limit'
                        : (rep.warningCount > 0 ? '${rep.warningCount} Near Cap' : 'All On Track'),
                    style: TextStyle(color: gaugeColor, fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Spent', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 2),
                    Text(
                      '$symbol ${rep.totalSpent.toStringAsFixed(0)}',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: gaugeColor),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Budget Cap', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 2),
                    Text(
                      '$symbol ${rep.totalBudget.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 10,
                backgroundColor: Colors.grey.withValues(alpha: 0.2),
                valueColor: AlwaysStoppedAnimation<Color>(gaugeColor),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${(rep.overallProgressRatio * 100).toStringAsFixed(1)}% utilized',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Text(
                  isExceeded
                      ? 'Over budget by $symbol ${(rep.totalSpent - rep.totalBudget).toStringAsFixed(0)}'
                      : 'Remaining: $symbol ${rep.totalRemaining.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isExceeded ? Colors.red : Colors.green[700],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBudgetCard(CategoryBudgetReportItem item, String symbol) {
    Color statusColor = Colors.green;
    String statusBadge = 'On Track';
    if (item.status == BudgetStatus.exceeded) {
      statusColor = Colors.red;
      statusBadge = 'Exceeded';
    } else if (item.status == BudgetStatus.warning) {
      statusColor = Colors.orange;
      statusBadge = 'Warning';
    }

    final catObj = CategoryManager.getCategoryById(item.categoryId);
    final iconData = catObj.icon;
    final catColor = catObj.color;
    final pct = item.progressRatio.clamp(0.0, 1.0);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showSetBudgetDialog(existing: item),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: catColor.withValues(alpha: 0.15),
                    child: Icon(iconData, color: catColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(item.categoryName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            if (item.rolloverAmount > 0) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text('Rollover', style: TextStyle(color: Colors.blue, fontSize: 10)),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$symbol ${item.actualSpent.toStringAsFixed(0)} of $symbol ${item.effectiveLimit.toStringAsFixed(0)}',
                          style: TextStyle(color: Colors.grey[700], fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${(item.progressRatio * 100).toInt()}% • $statusBadge',
                      style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 8,
                  backgroundColor: Colors.grey.withValues(alpha: 0.18),
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.dailyBurnRate > 0
                        ? 'Burn: $symbol ${item.dailyBurnRate.toStringAsFixed(0)}/day'
                        : 'No spending yet',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  Text(
                    item.status == BudgetStatus.exceeded
                        ? 'Over by $symbol ${item.overspent.toStringAsFixed(0)}'
                        : (item.dailyBurnRate > 0
                            ? '${item.daysUntilExhausted} days runway'
                            : '$symbol ${item.remaining.toStringAsFixed(0)} left'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: item.status == BudgetStatus.exceeded ? Colors.red : Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}