import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/financial_obligation_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/providers/financial_obligation_provider.dart';

/// Modal bottom sheet for scheduling a new financial obligation.
class AddObligationSheet extends StatefulWidget {
  final DateTime? initialDate;

  const AddObligationSheet({super.key, this.initialDate});

  static Future<bool?> show(BuildContext context, {DateTime? initialDate}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddObligationSheet(initialDate: initialDate),
    );
  }

  @override
  State<AddObligationSheet> createState() => _AddObligationSheetState();
}

class _AddObligationSheetState extends State<AddObligationSheet> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late TextEditingController _amountController;
  late TextEditingController _institutionController;
  late TextEditingController _notesController;

  ObligationType _selectedType = ObligationType.recurringBill;
  ObligationDirection _selectedDirection = ObligationDirection.outflow;
  late DateTime _selectedDueDate;
  TimeOfDay? _selectedDueTime;

  int? _selectedPocketId;
  String? _selectedPocketName;
  String _selectedCategory = 'bills';

  bool _isEstimated = false;

  // Recurrence
  bool _isRecurring = true;
  RecurrenceFreq _freq = RecurrenceFreq.monthly;
  int _interval = 1;

  int _reminderDaysBefore = 1;

  List<Pocket> _pockets = [];
  bool _isLoadingPockets = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _amountController = TextEditingController();
    _institutionController = TextEditingController();
    _notesController = TextEditingController();

    _selectedDueDate = widget.initialDate ?? DateTime.now();
    _loadPockets();
  }

  Future<void> _loadPockets() async {
    final service = PocketService();
    await service.initialize();
    final list = service.getAll();
    if (mounted) {
      setState(() {
        _pockets = list;
        _isLoadingPockets = false;
        if (list.isNotEmpty) {
          _selectedPocketId = int.tryParse(list.first.id) ?? 1;
          _selectedPocketName = list.first.name;
        }
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _institutionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _applyTemplate(FinancialObligationTemplate t) {
    setState(() {
      _titleController.text = t.title;
      _selectedType = t.type;
      _selectedDirection = t.direction;
      _amountController.text = t.suggestedAmount.toStringAsFixed(0);
      _selectedCategory = t.category;
      _institutionController.text = t.institutionName ?? '';
      _isEstimated = t.isEstimated;
      if (t.defaultRecurrence != null) {
        _isRecurring = true;
        _freq = t.defaultRecurrence!.freq;
        _interval = t.defaultRecurrence!.interval;
      } else {
        _isRecurring = false;
      }
    });
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _selectedDueDate = picked);
    }
  }

  Future<void> _pickDueTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedDueTime ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) {
      setState(() => _selectedDueTime = picked);
    }
  }

  String? _formatTimeOfDay(TimeOfDay? time) {
    if (time == null) return null;
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final amount = double.parse(_amountController.text.trim().replaceAll(',', ''));
    final title = _titleController.text.trim();
    final institution = _institutionController.text.trim().isEmpty
        ? null
        : _institutionController.text.trim();
    final notes = _notesController.text.trim().isEmpty
        ? null
        : _notesController.text.trim();

    final timeStr = _formatTimeOfDay(_selectedDueTime);

    RecurrenceRule? rule;
    if (_isRecurring) {
      rule = RecurrenceRule(
        freq: _freq,
        interval: _interval,
        count: 12, // Pre-generate 1 year ahead
      );
    }

    try {
      final provider = context.read<FinancialObligationProvider>();
      await provider.createObligation(
        title: title,
        type: _selectedType,
        direction: _selectedDirection,
        amount: amount,
        dueDate: _selectedDueDate,
        dueTime: timeStr,
        pocketId: _selectedPocketId,
        pocketName: _selectedPocketName,
        category: _selectedCategory,
        institutionName: institution,
        isEstimated: _isEstimated,
        recurrenceRule: rule,
        reminderDaysBefore: _reminderDaysBefore,
        notes: notes,
      );

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.darkBg,
            content: Text(
              '$title added to Financial Calendar (separate from active ledger)!',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save obligation: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2A2F) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Title Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _selectedType.color.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(_selectedType.icon, color: _selectedType.color, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Plan Financial Obligation',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Quick Templates Carousel
              Text(
                'QUICK PRESETS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600],
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: FinancialObligationService.predefinedTemplates.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final t = FinancialObligationService.predefinedTemplates[i];
                    return ActionChip(
                      avatar: Icon(t.type.icon, size: 14, color: t.type.color),
                      label: Text(
                        t.title,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      backgroundColor: isDark
                          ? const Color(0xFF263339)
                          : Colors.grey.withValues(alpha: 0.1),
                      onPressed: () => _applyTemplate(t),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Title input
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Title / Description',
                  hintText: 'e.g. PLN Electricity, Netflix, Salary',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 14),

              // Obligation Type Dropdown
              DropdownButtonFormField<ObligationType>(
                value: _selectedType,
                decoration: InputDecoration(
                  labelText: 'Obligation Category',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: ObligationType.values.map((t) {
                  return DropdownMenuItem<ObligationType>(
                    value: t,
                    child: Row(
                      children: [
                        Icon(t.icon, size: 18, color: t.color),
                        const SizedBox(width: 10),
                        Text(t.label),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedType = val;
                      _selectedDirection = val.defaultDirection;
                    });
                  }
                },
              ),
              const SizedBox(height: 14),

              // Inflow vs Outflow Selector
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.arrow_upward, size: 14, color: Color(0xFFEF4444)),
                          SizedBox(width: 4),
                          Text('Outflow (Expense)'),
                        ],
                      ),
                      selected: _selectedDirection == ObligationDirection.outflow,
                      onSelected: (val) {
                        if (val) setState(() => _selectedDirection = ObligationDirection.outflow);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.arrow_downward, size: 14, color: Color(0xFF10B981)),
                          SizedBox(width: 4),
                          Text('Inflow (Income)'),
                        ],
                      ),
                      selected: _selectedDirection == ObligationDirection.inflow,
                      onSelected: (val) {
                        if (val) setState(() => _selectedDirection = ObligationDirection.inflow);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Amount Input
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Expected Amount (Rp)',
                  prefixIcon: const Icon(Icons.attach_money),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Please enter amount';
                  final n = double.tryParse(v.trim().replaceAll(',', ''));
                  if (n == null || n <= 0) return 'Invalid amount';
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Due Date and Time Row
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: InkWell(
                      onTap: _pickDueDate,
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Due Date',
                          prefixIcon: const Icon(Icons.calendar_today, size: 18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          DateFormat('MMM d, yyyy').format(_selectedDueDate),
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: InkWell(
                      onTap: _pickDueTime,
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Time (Opt)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          _selectedDueTime != null
                              ? _selectedDueTime!.format(context)
                              : 'Untimed',
                          style: TextStyle(
                            color: _selectedDueTime != null ? null : Colors.grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Pocket Selector
              if (!_isLoadingPockets && _pockets.isNotEmpty)
                DropdownButtonFormField<int>(
                  value: _selectedPocketId,
                  decoration: InputDecoration(
                    labelText: _selectedDirection == ObligationDirection.inflow
                        ? 'Target Pocket (Receive Into)'
                        : 'Source Pocket (Pay From)',
                    prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _pockets.map((p) {
                    final pId = int.tryParse(p.id) ?? 1;
                    return DropdownMenuItem<int>(
                      value: pId,
                      child: Text(p.name),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedPocketId = val;
                        final match = _pockets.firstWhere(
                          (p) => int.tryParse(p.id) == val,
                          orElse: () => _pockets.first,
                        );
                        _selectedPocketName = match.name;
                      });
                    }
                  },
                ),
              const SizedBox(height: 14),

              // Estimated switch
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Estimated Amount'),
                subtitle: const Text('Amount may vary based on bill or statement'),
                value: _isEstimated,
                activeThumbColor: AppColors.accent,
                onChanged: (v) => setState(() => _isEstimated = v),
              ),

              // Recurring toggle
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Recurring Obligation'),
                subtitle: const Text('Pre-schedule repeating commitments on your calendar'),
                value: _isRecurring,
                activeThumbColor: AppColors.accent,
                onChanged: (v) => setState(() => _isRecurring = v),
              ),

              if (_isRecurring) ...[
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<RecurrenceFreq>(
                        value: _freq,
                        decoration: InputDecoration(
                          labelText: 'Frequency',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: RecurrenceFreq.weekly,
                            child: Text('Weekly'),
                          ),
                          DropdownMenuItem(
                            value: RecurrenceFreq.monthly,
                            child: Text('Monthly'),
                          ),
                          DropdownMenuItem(
                            value: RecurrenceFreq.yearly,
                            child: Text('Yearly'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _freq = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _interval,
                        decoration: InputDecoration(
                          labelText: 'Every',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('1 period')),
                          DropdownMenuItem(value: 2, child: Text('2 periods')),
                          DropdownMenuItem(value: 3, child: Text('3 periods (Quarterly)')),
                          DropdownMenuItem(value: 6, child: Text('6 periods (Bi-annual)')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _interval = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],

              // Reminder days before
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Reminder Notification'),
                subtitle: Text('Remind me $_reminderDaysBefore day(s) before due date'),
                trailing: DropdownButton<int>(
                  value: _reminderDaysBefore,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Day of')),
                    DropdownMenuItem(value: 1, child: Text('1 day before')),
                    DropdownMenuItem(value: 3, child: Text('3 days before')),
                    DropdownMenuItem(value: 7, child: Text('1 week before')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _reminderDaysBefore = val);
                  },
                ),
              ),
              const SizedBox(height: 20),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.event_available, color: Colors.white),
                  label: Text(
                    _isSaving ? 'Scheduling...' : 'Add to Financial Calendar',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
