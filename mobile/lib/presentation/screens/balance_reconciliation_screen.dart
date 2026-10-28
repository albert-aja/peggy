import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/reconciliation_record.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/models/reconciliation_diagnosis.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/reconciliation_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/domain/services/bank_launcher_service.dart';
import 'package:peggy/presentation/screens/estatement_import_screen.dart';
import 'package:peggy/presentation/widgets/institution_badge.dart';

class BalanceReconciliationScreen extends StatefulWidget {
  final Pocket? initialPocket;

  const BalanceReconciliationScreen({
    super.key,
    this.initialPocket,
  });

  @override
  State<BalanceReconciliationScreen> createState() => _BalanceReconciliationScreenState();
}

class _BalanceReconciliationScreenState extends State<BalanceReconciliationScreen> {
  final PocketService _pocketService = PocketService();
  final TransactionService _txService = TransactionService();
  final ReconciliationService _reconciliationService = ReconciliationService();

  late Pocket _selectedPocket;
  List<Pocket> _pockets = [];
  bool _isLoading = true;

  final TextEditingController _actualBalanceController = TextEditingController();
  double? _enteredActualBalance;
  ReconciliationDiagnosis? _diagnosis;
  ReconciliationRecord? _lastReconciliation;
  List<ReconciliationRecord> _history = [];
  bool _isResolving = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _actualBalanceController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    await _pocketService.initialize();
    await _txService.initialize();

    _pockets = _pocketService.getAll();
    if (_pockets.isEmpty) {
      // Fallback default pocket if empty
      _selectedPocket = widget.initialPocket ??
          const Pocket(id: '1', name: 'Main Wallet', type: PocketType.cash, balance: 1500000);
      _pockets = [_selectedPocket];
    } else {
      _selectedPocket = widget.initialPocket != null
          ? (_pockets.firstWhere(
              (p) => p.id == widget.initialPocket!.id,
              orElse: () => _pockets.first,
            ))
          : _pockets.first;
    }

    await _loadPocketReconciliationData();
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _loadPocketReconciliationData() async {
    final history = await _reconciliationService.getHistory(_selectedPocket.id);
    final latest = history.isNotEmpty ? history.first : null;

    if (mounted) {
      setState(() {
        _history = history;
        _lastReconciliation = latest;
        _recomputeDiagnosis();
      });
    }
  }

  void _recomputeDiagnosis() {
    if (_enteredActualBalance != null) {
      _diagnosis = _reconciliationService.diagnose(
        pocket: _selectedPocket,
        actualBalance: _enteredActualBalance!,
      );
    } else {
      _diagnosis = null;
    }
  }

  void _onActualBalanceChanged(String text) {
    final clean = text.replaceAll(',', '').replaceAll('.', '').trim();
    final val = double.tryParse(clean);
    setState(() {
      _enteredActualBalance = val;
      _recomputeDiagnosis();
    });
  }

  void _setActualBalance(double amount) {
    _actualBalanceController.text = amount.toStringAsFixed(0);
    _onActualBalanceChanged(_actualBalanceController.text);
  }

  Future<void> _refreshCurrentPocket() async {
    final updated = _pocketService.getPocketById(_selectedPocket.id);
    if (updated != null) {
      setState(() {
        _selectedPocket = updated;
        _recomputeDiagnosis();
      });
    }
    await _loadPocketReconciliationData();
  }

  // ========================================================
  // RESOLUTION ACTIONS
  // ========================================================

  /// 1. Mark as Reconciled (Verified)
  Future<void> _markAsReconciled() async {
    if (_enteredActualBalance == null) return;
    setState(() => _isResolving = true);
    try {
      final record = await _reconciliationService.markAsVerified(
        pocket: _selectedPocket,
        actualBalance: _enteredActualBalance!,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(record.resolutionDetails ?? 'Reconciliation saved.')),
              ],
            ),
            backgroundColor: Colors.green[700],
          ),
        );
      }
      await _refreshCurrentPocket();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isResolving = false);
    }
  }

  /// 2. Add Missed Transaction Dialog
  void _showAddMissedTransactionSheet() {
    if (_diagnosis == null) return;
    final l10n = NumberFormat('#,###');
    final suggestedAmount = _diagnosis!.discrepancyMagnitude;
    final suggestedType = _diagnosis!.suggestedTransactionType;

    final titleCtrl = TextEditingController(
      text: suggestedType == TransactionType.income ? 'Missed Bank Income / Refund' : 'Missed Bank Expense',
    );
    final amountCtrl = TextEditingController(text: suggestedAmount.toStringAsFixed(0));
    final noteCtrl = TextEditingController(text: 'Reconciliation catch for ${_selectedPocket.name}');
    TransactionType selectedType = suggestedType;
    String selectedCategory = selectedType == TransactionType.income ? 'salary' : 'other';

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
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (selectedType == TransactionType.income ? Colors.green : Colors.red)
                            .withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        selectedType == TransactionType.income ? Icons.arrow_downward : Icons.arrow_upward,
                        color: selectedType == TransactionType.income ? Colors.green : Colors.red,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Log Missed Transaction',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Explicitly adds an entry to balance ${_selectedPocket.name}',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SegmentedButton<TransactionType>(
                  segments: const [
                    ButtonSegment(
                      value: TransactionType.expense,
                      label: Text('Expense (- debit)'),
                      icon: Icon(Icons.arrow_upward, size: 16),
                    ),
                    ButtonSegment(
                      value: TransactionType.income,
                      label: Text('Income (+ credit)'),
                      icon: Icon(Icons.arrow_downward, size: 16),
                    ),
                  ],
                  selected: {selectedType},
                  onSelectionChanged: (val) {
                    setSheetState(() {
                      selectedType = val.first;
                      selectedCategory = selectedType == TransactionType.income ? 'salary' : 'other';
                    });
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Transaction Title *',
                    hintText: 'e.g. Bank monthly fee, Coffee, ATM cash',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Amount (${_selectedPocket.currency}) *',
                    prefixText: '${_selectedPocket.currencySymbol} ',
                    border: const OutlineInputBorder(),
                    helperText: 'Discrepancy amount: ${_selectedPocket.currencySymbol} ${l10n.format(suggestedAmount)}',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    final amt = double.tryParse(amountCtrl.text.trim());
                    if (amt == null || amt <= 0) return;
                    Navigator.pop(ctx);
                    setState(() => _isResolving = true);
                    try {
                      final record = await _reconciliationService.resolveWithMissedTransaction(
                        pocket: _selectedPocket,
                        actualBalance: _enteredActualBalance ?? _selectedPocket.balance,
                        title: titleCtrl.text.trim(),
                        amount: amt,
                        type: selectedType,
                        category: selectedCategory,
                        description: noteCtrl.text.trim(),
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(record.resolutionDetails ?? 'Missed transaction saved!'),
                            backgroundColor: Colors.green[700],
                          ),
                        );
                      }
                      await _refreshCurrentPocket();
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
                      }
                    } finally {
                      if (mounted) setState(() => _isResolving = false);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Save Transaction & Reconcile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 3. Create Explicit Reconciliation Adjustment Entry
  void _showAdjustmentEntryDialog() {
    if (_diagnosis == null) return;
    final l10n = NumberFormat('#,###');
    final disc = _diagnosis!.discrepancy;
    final reasonCtrl = TextEditingController(
      text: disc < 0 ? 'Bank Admin Fee / Adjustment' : 'Bank Interest / Adjustment',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.auto_fix_high, color: Colors.orange, size: 24),
            SizedBox(width: 8),
            Text('Create Adjustment Entry', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Explicitly creates an auditable adjustment transaction of ${_selectedPocket.currencySymbol} ${l10n.format(disc.abs())} to account for bank fees, interest, rounding, or untracked variance.',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(disc > 0 ? Icons.add_circle : Icons.remove_circle,
                      color: disc > 0 ? Colors.green : Colors.red, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Adjustment Type: ${disc > 0 ? "Income (+ credit)" : "Expense (- debit)"}\nAmount: ${_selectedPocket.currencySymbol} ${l10n.format(disc.abs())}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reasonCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Adjustment Reason *',
                hintText: 'e.g. Monthly maintenance fee, Rounding difference',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final reason = reasonCtrl.text.trim();
              if (reason.isEmpty) return;
              Navigator.pop(ctx);
              setState(() => _isResolving = true);
              try {
                final record = await _reconciliationService.resolveWithAdjustmentEntry(
                  pocket: _selectedPocket,
                  actualBalance: _enteredActualBalance ?? _selectedPocket.balance,
                  discrepancy: disc,
                  reason: reason,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(record.resolutionDetails ?? 'Adjustment entry created!'),
                      backgroundColor: Colors.green[700],
                    ),
                  );
                }
                await _refreshCurrentPocket();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
                }
              } finally {
                if (mounted) setState(() => _isResolving = false);
              }
            },
            child: const Text('Record Adjustment'),
          ),
        ],
      ),
    );
  }

  /// 4. Correct Opening Balance Dialog
  void _showCorrectOpeningBalanceDialog() {
    final l10n = NumberFormat('#,###');
    final newBalCtrl = TextEditingController(
      text: _enteredActualBalance != null ? _enteredActualBalance!.toStringAsFixed(0) : _selectedPocket.balance.toStringAsFixed(0),
    );
    final reasonCtrl = TextEditingController(text: 'Initial pocket balance setup was inaccurate');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.edit_note, color: Colors.purple, size: 24),
            SizedBox(width: 8),
            Text('Adjust Opening Baseline', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Use this if the pocket was originally created with an incorrect starting balance. This adjusts the pocket baseline directly and logs an audit justification.',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: newBalCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Corrected Opening Balance (${_selectedPocket.currency}) *',
                prefixText: '${_selectedPocket.currencySymbol} ',
                border: const OutlineInputBorder(),
                helperText: 'Current recorded: ${_selectedPocket.currencySymbol} ${l10n.format(_selectedPocket.balance)}',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Correction Reason *',
                hintText: 'e.g. Incorrect starting cash entered on setup',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final newBal = double.tryParse(newBalCtrl.text.trim());
              final reason = reasonCtrl.text.trim();
              if (newBal == null || reason.isEmpty) return;
              Navigator.pop(ctx);
              setState(() => _isResolving = true);
              try {
                final record = await _reconciliationService.resolveWithOpeningBalanceCorrection(
                  pocket: _selectedPocket,
                  actualBalance: _enteredActualBalance ?? newBal,
                  newOpeningBalance: newBal,
                  reason: reason,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(record.resolutionDetails ?? 'Opening balance corrected.'),
                      backgroundColor: Colors.purple[700],
                    ),
                  );
                }
                await _refreshCurrentPocket();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
                }
              } finally {
                if (mounted) setState(() => _isResolving = false);
              }
            },
            child: const Text('Confirm Baseline'),
          ),
        ],
      ),
    );
  }

  /// 5. Void/Delete a duplicate transaction
  Future<void> _handleDeleteDuplicate(Transaction tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Duplicate Entry?'),
        content: Text(
          'Are you sure you want to delete "${tx.title}" (${_selectedPocket.currencySymbol} ${PeepMask.fmt(NumberFormat("#,###"), tx.amount)})?\n\nThis will reverse its balance effect and help reconcile ${_selectedPocket.name}.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete Entry'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isResolving = true);
      try {
        await _txService.deleteTransaction(tx.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Deleted duplicate "${tx.title}"')),
          );
        }
        await _refreshCurrentPocket();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
        }
      } finally {
        if (mounted) setState(() => _isResolving = false);
      }
    }
  }

  // ========================================================
  // BUILD METHOD & UI WIDGETS
  // ========================================================

  @override
  Widget build(BuildContext context) {
    final l10n = NumberFormat('#,###');

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.balance, size: 22),
            SizedBox(width: 8),
            Text('Balance Reconciliation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'Import E-Statement / Mutasi',
            onPressed: () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => EStatementImportScreen(initialPocket: _selectedPocket),
                ),
              );
              if (changed == true) {
                await _refreshCurrentPocket();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'About Reconciliation',
            onPressed: () => _showPhilosophyDialog(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _refreshCurrentPocket,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refreshCurrentPocket,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                children: [
                  // 1. Pocket Selector Carousel / Header
                  _buildPocketSelector(),
                  const SizedBox(height: 12),

                  // 2. Peggy's Recorded Balance Card
                  _buildRecordedBalanceCard(l10n),
                  const SizedBox(height: 14),

                  // 3. Actual Bank / E-Wallet Balance Input
                  _buildActualBalanceInputCard(l10n),
                  const SizedBox(height: 16),

                  // 4. Live Discrepancy Diagnostics Card
                  if (_enteredActualBalance != null && _diagnosis != null)
                    _buildDiscrepancyDiagnosticsCard(l10n),

                  // 5. Explicit Resolution Options (Visible when discrepancy != 0)
                  if (_diagnosis != null && _diagnosis!.hasDiscrepancy) ...[
                    const SizedBox(height: 18),
                    _buildResolutionOptionsSection(l10n),
                  ],

                  // 6. Potential Duplicates & Recent Pocket Transactions Card
                  if (_diagnosis != null && _diagnosis!.potentialDuplicates.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _buildDuplicatesSection(l10n),
                  ],

                  // 7. Reconciliation History Timeline
                  const SizedBox(height: 24),
                  _buildHistorySection(l10n),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildPocketSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _pockets.map((pocket) {
          final isSelected = pocket.id == _selectedPocket.id;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              avatar: pocket.institutionId != null
                  ? InstitutionBadge(institutionName: pocket.institutionId!, size: 16)
                  : Icon(
                      pocket.type == PocketType.bank
                          ? Icons.account_balance
                          : pocket.type == PocketType.ewallet
                              ? Icons.phone_android
                              : Icons.wallet,
                      size: 16,
                      color: isSelected ? Colors.white : Colors.grey[700],
                    ),
              label: Text(pocket.name),
              selected: isSelected,
              onSelected: (val) {
                if (val && pocket.id != _selectedPocket.id) {
                  setState(() {
                    _selectedPocket = pocket;
                    _actualBalanceController.clear();
                    _enteredActualBalance = null;
                    _diagnosis = null;
                  });
                  _loadPocketReconciliationData();
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRecordedBalanceCard(NumberFormat l10n) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).primaryColor,
            Theme.of(context).primaryColor.withOpacity(0.85),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).primaryColor.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.receipt_long, color: Colors.white70, size: 16),
                  const SizedBox(width: 6),
                  const Text(
                    "Peggy's Recorded Balance",
                    style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              if (_selectedPocket.institutionId != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      InstitutionBadge(institutionName: _selectedPocket.institutionId!, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        _selectedPocket.institutionId!,
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_selectedPocket.currencySymbol} ${l10n.format(_selectedPocket.balance)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                _lastReconciliation != null ? Icons.verified : Icons.help_outline,
                color: Colors.white60,
                size: 14,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _lastReconciliation != null
                      ? 'Last reconciled: ${DateFormat('dd MMM yyyy, HH:mm').format(_lastReconciliation!.reconciledAt)} (${_lastReconciliation!.statusTitle})'
                      : 'Never reconciled yet for this pocket',
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActualBalanceInputCard(NumberFormat l10n) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance, size: 20, color: Color(0xFF2563EB)),
                const SizedBox(width: 8),
                Text(
                  'Actual ${_selectedPocket.type == PocketType.bank ? "Bank" : _selectedPocket.type == PocketType.ewallet ? "E-Wallet" : "Cash"} Balance',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Enter the live balance shown in your banking app or e-wallet to check for discrepancies.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _actualBalanceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: _onActualBalanceChanged,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                prefixText: '${_selectedPocket.currencySymbol} ',
                prefixStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blueGrey),
                hintText: '0',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.content_paste, size: 20),
                  tooltip: 'Paste from clipboard',
                  onPressed: () async {
                    final data = await Clipboard.getData('text/plain');
                    if (data?.text != null && data!.text!.isNotEmpty) {
                      _setActualBalance(double.tryParse(data.text!.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final bankApp = BankLauncherService().getAppForInstitution(_selectedPocket.institutionId) ??
                                BankLauncherService().findAppByKeyword(_selectedPocket.name);

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (bankApp != null)
                      OutlinedButton.icon(
                        onPressed: () => BankLauncherService().launchBankApp(bankApp),
                        icon: const Icon(Icons.open_in_new, size: 14),
                        label: Text('Open ${bankApp.shortName} App', style: const TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: bankApp.brandColor,
                          side: BorderSide(color: bankApp.brandColor.withOpacity(0.5)),
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    TextButton.icon(
                      onPressed: () => _setActualBalance(_selectedPocket.balance),
                      icon: const Icon(Icons.check, size: 14),
                      label: const Text('Match Recorded Balance', style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            const Divider(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () async {
                final changed = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EStatementImportScreen(initialPocket: _selectedPocket),
                  ),
                );
                if (changed == true) {
                  await _refreshCurrentPocket();
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.receipt_long, size: 16, color: AppColors.darkBg),
                    SizedBox(width: 6),
                    Text(
                      'Import E-Statement / Mutasi (CSV / Text)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkBg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscrepancyDiagnosticsCard(NumberFormat l10n) {
    final d = _diagnosis!;
    final isMatched = d.isBalanced;

    if (isMatched) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFBBF7D0)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: Color(0xFF16A34A), shape: BoxShape.circle),
                  child: const Icon(Icons.done_all, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Balances Match Perfectly! 🎉',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF15803D)),
                      ),
                      Text(
                        'Peggy matches your actual bank/e-wallet balance.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF166534)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _isResolving ? null : _markAsReconciled,
              icon: _isResolving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.verified, size: 18),
              label: const Text('Save Reconciliation Check'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      );
    }

    final isHigher = d.isBankHigher;
    final bannerBg = isHigher ? const Color(0xFFEFF6FF) : const Color(0xFFFEF2F2);
    final bannerBorder = isHigher ? const Color(0xFFBFDBFE) : const Color(0xFFFECACA);
    final textAccent = isHigher ? const Color(0xFF1E40AF) : const Color(0xFF991B1B);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bannerBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bannerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isHigher ? Colors.blue : Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isHigher ? Icons.trending_up : Icons.trending_down,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Discrepancy: ${isHigher ? "+" : "-"}${_selectedPocket.currencySymbol} ${l10n.format(d.discrepancyMagnitude)}',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textAccent),
                    ),
                    Text(
                      isHigher
                          ? 'Bank has ${_selectedPocket.currencySymbol} ${l10n.format(d.discrepancyMagnitude)} MORE than Peggy'
                          : 'Bank has ${_selectedPocket.currencySymbol} ${l10n.format(d.discrepancyMagnitude)} LESS than Peggy',
                      style: TextStyle(fontSize: 12, color: textAccent.withOpacity(0.85)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    d.suggestedResolutionNote,
                    style: const TextStyle(fontSize: 11, color: Colors.blueGrey, fontStyle: FontStyle.italic),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResolutionOptionsSection(NumberFormat l10n) {
    final d = _diagnosis!;
    final isHigher = d.isBankHigher;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.checklist_rtl, size: 20, color: Color(0xFF2563EB)),
            SizedBox(width: 8),
            Text(
              'Explicit Resolution Options',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Never silently change balances. Resolve this discrepancy by choosing an explicit action below:',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 12),

        // Option 1: Add Missed Transaction
        _buildActionCard(
          icon: isHigher ? Icons.add_circle : Icons.remove_circle,
          iconColor: isHigher ? Colors.green : Colors.red,
          title: '1. Log Missed ${isHigher ? "Income / Refund" : "Expense / Payment"}',
          description:
              'Record a missing transaction for ${_selectedPocket.currencySymbol} ${l10n.format(d.discrepancyMagnitude)}. This updates the pocket balance naturally.',
          buttonLabel: 'Log Missed Transaction',
          onTap: _showAddMissedTransactionSheet,
        ),
        const SizedBox(height: 10),

        // Option 2: Record Adjustment Entry
        _buildActionCard(
          icon: Icons.auto_fix_high,
          iconColor: Colors.orange,
          title: '2. Create Auditable Adjustment Entry',
          description:
              'Explicitly document a balance adjustment transaction for administrative fees, interest, rounding, or untracked legacy differences.',
          buttonLabel: 'Create Adjustment',
          onTap: _showAdjustmentEntryDialog,
        ),
        const SizedBox(height: 10),

        // Option 3: Correct Opening Balance
        _buildActionCard(
          icon: Icons.edit_note,
          iconColor: Colors.purple,
          title: '3. Correct Starting Opening Balance',
          description:
              'If this pocket was originally configured with the wrong opening balance baseline.',
          buttonLabel: 'Adjust Baseline',
          onTap: _showCorrectOpeningBalanceDialog,
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required String buttonLabel,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.withOpacity(0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: _isResolving ? null : onTap,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(buttonLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDuplicatesSection(NumberFormat l10n) {
    final duplicates = _diagnosis!.potentialDuplicates;

    return Card(
      elevation: 0,
      color: const Color(0xFFFFFBEB),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFFDE68A)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.copy_all, color: Color(0xFFD97706), size: 20),
                SizedBox(width: 8),
                Text(
                  'Potential Duplicate Entries Detected',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF92400E)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'These transactions match the discrepancy or have identical titles and dates. Delete or edit if entered in error:',
              style: TextStyle(fontSize: 11, color: Color(0xFF78350F)),
            ),
            const SizedBox(height: 10),
            ...duplicates.map((tx) {
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Icon(
                      tx.type == TransactionType.income ? Icons.arrow_downward : Icons.arrow_upward,
                      size: 16,
                      color: tx.type == TransactionType.income ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx.title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          Text(
                            DateFormat('dd MMM yyyy, HH:mm').format(tx.date),
                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${_selectedPocket.currencySymbol} ${l10n.format(tx.amount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: tx.type == TransactionType.income ? Colors.green[700] : Colors.red[700],
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                      tooltip: 'Void/Delete Duplicate',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _handleDeleteDuplicate(tx),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildHistorySection(NumberFormat l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.history, size: 20, color: Colors.blueGrey),
                SizedBox(width: 8),
                Text(
                  'Reconciliation Audit History',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            Text(
              '${_history.length} records',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_history.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.withOpacity(0.15)),
            ),
            child: const Center(
              child: Text(
                'No past reconciliations recorded yet for this pocket.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          )
        else
          ..._history.map((rec) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.withOpacity(0.18)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: rec.statusColor.withOpacity(0.15),
                    child: Icon(rec.statusIcon, color: rec.statusColor, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              rec.statusTitle,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            Text(
                              DateFormat('dd MMM yyyy, HH:mm').format(rec.reconciledAt),
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Bank: ${_selectedPocket.currencySymbol} ${l10n.format(rec.actualBalance)} • Peggy: ${_selectedPocket.currencySymbol} ${l10n.format(rec.recordedBalance)}',
                          style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
                        ),
                        if (rec.resolutionDetails != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            rec.resolutionDetails!,
                            style: const TextStyle(fontSize: 11, color: Colors.black87),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  void _showPhilosophyDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: Color(0xFF2563EB)),
            SizedBox(width: 8),
            Text('Reconciliation Principles', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Why Reconcile?',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            SizedBox(height: 4),
            Text(
              'Reconciliation catches missed transactions, duplicate entries, and incorrect opening balances by comparing Peggy’s numbers with your actual bank or e-wallet account.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            SizedBox(height: 12),
            Text(
              'Never Silently Change Balances',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            SizedBox(height: 4),
            Text(
              'Peggy never mutates or overrides numbers silently to force a match. Any discrepancy must be resolved explicitly with a real transaction, an adjustment entry, or an audited baseline correction.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Got it')),
        ],
      ),
    );
  }
}
