import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/presentation/providers/activity_provider.dart';

/// Screen for creating a new activity or editing an existing one.
///
/// If editing a recurring activity, gives the user the choice between:
///  - "This occurrence only"
///  - "This and future occurrences" (starts with selected occurrence)
class ActivityFormScreen extends StatefulWidget {
  final CalendarActivity? activity;
  final DateTime? initialDate;

  const ActivityFormScreen({
    super.key,
    this.activity,
    this.initialDate,
  });

  @override
  State<ActivityFormScreen> createState() => _ActivityFormScreenState();
}

class _ActivityFormScreenState extends State<ActivityFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late TextEditingController _budgetController;
  late TextEditingController _noteController;

  late DateTime _selectedDate;
  TimeOfDay? _selectedTime;
  late bool _reminderEnabled;

  // Recurrence
  bool _isRecurring = false;
  RecurrenceFreq _freq = RecurrenceFreq.weekly;
  int _interval = 1;

  // Edit scope for recurring activities
  // 'this_only' | 'future'
  String _editScope = 'this_only';

  bool _isSaving = false;

  bool get _isEditing => widget.activity != null;
  bool get _isEditingRecurring => _isEditing && widget.activity!.isRecurring;

  @override
  void initState() {
    super.initState();
    final a = widget.activity;
    _titleController = TextEditingController(text: a?.title ?? '');
    _budgetController = TextEditingController(
      text: a?.budget != null ? a!.budget!.toStringAsFixed(0) : '',
    );
    _noteController = TextEditingController(text: a?.note ?? '');

    _selectedDate = a != null ? a.date : (widget.initialDate ?? DateTime.now());
    _selectedTime = a?.timeOfDay;
    _reminderEnabled = a?.reminderEnabled ?? true;

    if (a != null && a.isRecurring) {
      _isRecurring = true;
      _freq = a.recurrenceRule?.freq ?? RecurrenceFreq.weekly;
      _interval = a.recurrenceRule?.interval ?? 1;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _budgetController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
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
    final provider = context.read<ActivityProvider>();

    final title = _titleController.text.trim();
    final timeStr = _formatTimeOfDay(_selectedTime);
    final budget = double.tryParse(_budgetController.text.trim().replaceAll(',', ''));
    final note = _noteController.text.trim().isEmpty ? null : _noteController.text.trim();

    try {
      if (!_isEditing) {
        // Create mode
        if (_isRecurring) {
          final rule = RecurrenceRule(
            freq: _freq,
            interval: _interval,
          );
          await provider.createRecurringSeries(
            title: title,
            startDate: _selectedDate,
            rule: rule,
            time: timeStr,
            budget: budget,
            note: note,
            reminderEnabled: _reminderEnabled,
          );
        } else {
          await provider.createActivity(
            title: title,
            date: _selectedDate,
            time: timeStr,
            budget: budget,
            note: note,
            reminderEnabled: _reminderEnabled,
          );
        }
      } else {
        // Edit mode
        final id = widget.activity!.id;
        if (!_isEditingRecurring) {
          await provider.editActivity(
            id,
            title: title,
            date: _selectedDate,
            time: timeStr,
            budget: budget,
            note: note,
            reminderEnabled: _reminderEnabled,
          );
        } else {
          // Recurring edit choice
          if (_editScope == 'this_only') {
            await provider.editThisOccurrence(
              id,
              title: title,
              date: _selectedDate,
              time: timeStr,
              budget: budget,
              note: note,
              reminderEnabled: _reminderEnabled,
            );
          } else {
            // Edit future occurrences starts with this occurrence
            final newRule = _isRecurring
                ? RecurrenceRule(freq: _freq, interval: _interval)
                : null;
            await provider.editFutureOccurrences(
              id,
              title: title,
              newRule: newRule,
              time: timeStr,
              budget: budget,
              note: note,
              reminderEnabled: _reminderEnabled,
            );
          }
        }
      }

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? 'Activity updated' : 'Activity planned'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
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

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Activity' : 'Plan Activity'),
        backgroundColor: AppColors.darkBg,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Scope selector for recurring edit
              if (_isEditingRecurring) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.repeat, size: 18, color: AppColors.accent),
                          SizedBox(width: 8),
                          Text(
                            'Recurring Activity Edit Scope',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      RadioGroup<String>(
                        groupValue: _editScope,
                        onChanged: (val) {
                          if (val != null) setState(() => _editScope = val);
                        },
                        child: Column(
                          children: const [
                            RadioListTile<String>(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text('Edit this occurrence only'),
                              subtitle: Text(
                                'Creates an exception for this specific date',
                                style: TextStyle(fontSize: 11),
                              ),
                              value: 'this_only',
                            ),
                            RadioListTile<String>(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text('Edit future occurrences'),
                              subtitle: Text(
                                'Updates the series from this occurrence onward',
                                style: TextStyle(fontSize: 11),
                              ),
                              value: 'future',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],

              // Title Field (Required)
              Text(
                'Activity Title *',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  hintText: 'e.g. Badminton with friends, Family dinner',
                  prefixIcon: const Icon(Icons.event_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF1E2A2F) : Colors.white,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter an activity title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Date & Time Row
              Row(
                children: [
                  // Date Picker
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Date *',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.calendar_today, size: 18),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              filled: true,
                              fillColor: isDark
                                  ? const Color(0xFF1E2A2F)
                                  : Colors.white,
                            ),
                            child: Text(
                              DateFormat('EEE, MMM d, yyyy').format(_selectedDate),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Time Picker (Optional)
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Time (Optional)',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _pickTime,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.schedule, size: 18),
                              suffixIcon: _selectedTime != null
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 16),
                                      onPressed: () =>
                                          setState(() => _selectedTime = null),
                                    )
                                  : null,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              filled: true,
                              fillColor: isDark
                                  ? const Color(0xFF1E2A2F)
                                  : Colors.white,
                            ),
                            child: Text(
                              _selectedTime != null
                                  ? _selectedTime!.format(context)
                                  : 'Untimed',
                              style: TextStyle(
                                fontSize: 13,
                                color: _selectedTime != null
                                    ? null
                                    : Colors.grey[500],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Informational Budget Field
              Text(
                'Informational Budget (Optional)',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Planned spending amount — does not alter pocket balances',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _budgetController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  hintText: 'e.g. 150000',
                  prefixText: 'Rp ',
                  prefixIcon: const Icon(Icons.wallet_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF1E2A2F) : Colors.white,
                ),
              ),
              const SizedBox(height: 16),

              // Note Field (Optional)
              Text(
                'Note / Details (Optional)',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'e.g. Bring extra rackets, book court 3',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF1E2A2F) : Colors.white,
                ),
              ),
              const SizedBox(height: 16),

              // Reminder Toggle
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Follow-up Reminders',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Receive a follow-up after the event to record spending',
                  style: TextStyle(fontSize: 12),
                ),
                value: _reminderEnabled,
                activeThumbColor: AppColors.accent,
                onChanged: (val) => setState(() => _reminderEnabled = val),
              ),
              const Divider(height: 24),

              // Recurrence Section (only if not editing single occurrence)
              if (!_isEditing || _editScope == 'future') ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Repeat Activity',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Create a recurring schedule (e.g. weekly badminton)',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _isRecurring,
                  activeThumbColor: AppColors.accent,
                  onChanged: (val) => setState(() => _isRecurring = val),
                ),
                if (_isRecurring) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E2A2F) : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.grey.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Repeats',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  DropdownButtonFormField<RecurrenceFreq>(
                                    initialValue: _freq,
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: RecurrenceFreq.daily,
                                        child: Text('Daily'),
                                      ),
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
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _freq = val);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Every',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  DropdownButtonFormField<int>(
                                    initialValue: _interval,
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                    items: [1, 2, 3, 4].map((n) {
                                      return DropdownMenuItem(
                                        value: n,
                                        child: Text(
                                          '$n ${_freq == RecurrenceFreq.daily ? 'day(s)' : _freq == RecurrenceFreq.weekly ? 'week(s)' : _freq == RecurrenceFreq.monthly ? 'month(s)' : 'year(s)'}',
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _interval = val);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 28),

              // Save button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkBg,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isEditing ? 'Save Changes' : 'Plan Activity',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
