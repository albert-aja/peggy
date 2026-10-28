import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/providers/financial_obligation_provider.dart';

/// Modal bottom sheet for fulfilling a planned financial obligation.
///
/// Explains the transition:
/// "Converting planned event into an actual transaction. Your pocket balance will be updated."
class ObligationFulfillmentSheet extends StatefulWidget {
  final FinancialObligation obligation;

  const ObligationFulfillmentSheet({super.key, required this.obligation});

  static Future<bool?> show(
    BuildContext context,
    FinancialObligation obligation,
  ) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ObligationFulfillmentSheet(obligation: obligation),
    );
  }

  @override
  State<ObligationFulfillmentSheet> createState() =>
      _ObligationFulfillmentSheetState();
}

class _ObligationFulfillmentSheetState
    extends State<ObligationFulfillmentSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _amountController;
  late TextEditingController _notesController;

  late DateTime _settlementDate;
  int? _selectedPocketId;
  String? _selectedPocketName;

  List<Pocket> _availablePockets = [];
  bool _isLoadingPockets = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final ob = widget.obligation;
    _amountController =
        TextEditingController(text: ob.amount.toStringAsFixed(0));
    _notesController = TextEditingController(
      text: ob.notes ?? 'Settled planned ${ob.type.label}',
    );
    _settlementDate = DateTime.now();
    _selectedPocketId = ob.pocketId;
    _selectedPocketName = ob.pocketName;

    _loadPockets();
  }

  Future<void> _loadPockets() async {
    final pocketService = PocketService();
    await pocketService.initialize();
    final list = pocketService.getAll();

    if (mounted) {
      setState(() {
        _availablePockets = list;
        _isLoadingPockets = false;

        // Auto select first pocket if none set
        if (_selectedPocketId == null && list.isNotEmpty) {
          _selectedPocketId = int.tryParse(list.first.id) ?? 1;
          _selectedPocketName = list.first.name;
        } else if (_selectedPocketId != null && list.isNotEmpty) {
          final match = list.firstWhere(
            (p) => int.tryParse(p.id) == _selectedPocketId,
            orElse: () => list.first,
          );
          _selectedPocketId = int.tryParse(match.id) ?? 1;
          _selectedPocketName = match.name;
        }
      });
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _settlementDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _settlementDate = picked);
    }
  }

  Future<void> _confirmFulfillment() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPocketId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a pocket for this transaction')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final actualAmount =
        double.tryParse(_amountController.text.trim().replaceAll(',', '')) ??
            widget.obligation.amount;

    try {
      final provider = context.read<FinancialObligationProvider>();
      await provider.fulfillObligation(
        obligationId: widget.obligation.id,
        pocketId: _selectedPocketId!,
        pocketName: _selectedPocketName,
        settlementDate: _settlementDate,
        actualAmount: actualAmount,
        notes: _notesController.text.trim(),
      );

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF10B981),
            content: Text(
              '${widget.obligation.title} settled & recorded in transactions!',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to record transaction: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ob = widget.obligation;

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
              const SizedBox(height: 16),

              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ob.type.color.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      ob.isInflow
                          ? Icons.download_done_rounded
                          : Icons.account_balance_wallet_outlined,
                      color: ob.type.color,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ob.isInflow
                              ? 'Record Incoming Money'
                              : 'Fulfill & Record Payment',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          ob.title,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Accounting invariant explanation banner
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: (ob.isInflow
                          ? const Color(0xFF10B981)
                          : AppColors.accent)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (ob.isInflow
                            ? const Color(0xFF10B981)
                            : AppColors.accent)
                        .withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: ob.isInflow
                          ? const Color(0xFF10B981)
                          : AppColors.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ob.isInflow
                          ? 'This will record verified income into your pocket balance.'
                          : 'This will record a real expense and deduct funds from your pocket.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Actual Amount Field
              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Settlement Amount (Rp)',
                  prefixIcon: const Icon(Icons.attach_money),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter amount';
                  }
                  final num = double.tryParse(val.trim().replaceAll(',', ''));
                  if (num == null || num <= 0) {
                    return 'Please enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Pocket Selector Dropdown
              if (_isLoadingPockets)
                const LinearProgressIndicator()
              else
                DropdownButtonFormField<int>(
                  value: _selectedPocketId,
                  decoration: InputDecoration(
                    labelText: ob.isInflow ? 'Deposit Into Pocket' : 'Pay From Pocket',
                    prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _availablePockets.map((p) {
                    final pId = int.tryParse(p.id) ?? 1;
                    return DropdownMenuItem<int>(
                      value: pId,
                      child: Text('${p.name} (Rp ${PeepMask.fmt(NumberFormat('#,##0', 'id_ID'), p.balance.round())})'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedPocketId = val;
                        final match = _availablePockets.firstWhere(
                          (p) => int.tryParse(p.id) == val,
                          orElse: () => _availablePockets.first,
                        );
                        _selectedPocketName = match.name;
                      });
                    }
                  },
                ),
              const SizedBox(height: 14),

              // Date Picker Field
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Settlement Date',
                    prefixIcon: const Icon(Icons.calendar_today),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    DateFormat('EEEE, MMM d, yyyy').format(_settlementDate),
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Notes field
              TextFormField(
                controller: _notesController,
                decoration: InputDecoration(
                  labelText: 'Transaction Notes (Optional)',
                  prefixIcon: const Icon(Icons.notes),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _confirmFulfillment,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline, color: Colors.white),
                  label: Text(
                    _isSubmitting
                        ? 'Recording...'
                        : (ob.isInflow
                            ? 'Confirm & Receive Money'
                            : 'Confirm & Deduct Balance'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ob.isInflow
                        ? const Color(0xFF10B981)
                        : AppColors.darkBg,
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
