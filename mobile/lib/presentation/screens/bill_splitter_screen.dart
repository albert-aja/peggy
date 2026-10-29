import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/bill_split.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/bill_splitter_service.dart';
import 'package:peggy/domain/services/dynamic_qris_generator_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/shared_wallet_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/widgets/qris_display_card.dart';
import 'package:peggy/presentation/widgets/form_discard_protection.dart';

class BillSplitterScreen extends StatefulWidget {
  final BillSplitSession? initialSession;

  const BillSplitterScreen({super.key, this.initialSession});

  @override
  State<BillSplitterScreen> createState() => _BillSplitterScreenState();
}

class _BillSplitterScreenState extends State<BillSplitterScreen>
    with SingleTickerProviderStateMixin {
  late final BillSplitterService _service;
  late final DynamicQrisGeneratorService _qrisService;
  late TabController _tabController;

  late BillSplitSession _currentSession;
  List<BillSplitSession> _savedSessions = [];
  bool _isLoading = true;
  bool _isDirty = false;

  @override
  void initState() {
    super.initState();
    _service = BillSplitterService();
    _qrisService = DynamicQrisGeneratorService();
    _tabController = TabController(length: 3, vsync: this);

    if (widget.initialSession != null) {
      _currentSession = _service.calculateSplit(widget.initialSession!);
    } else {
      _currentSession = _service.getPresetSessions().first;
    }

    _loadSessions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadSessions() async {
    setState(() => _isLoading = true);
    try {
      final list = await _service.getSessions();
      if (mounted) {
        setState(() {
          _savedSessions = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _recalculate() {
    setState(() {
      _isDirty = true;
      _currentSession = _service.calculateSplit(_currentSession);
    });
  }

  String _formatMoney(double val, String symbol) {
    final formatter = NumberFormat('#,###', 'id_ID');
    return '$symbol ${formatter.format(val)}';
  }

  Future<void> _saveCurrentSession() async {
    await _service.saveSession(_currentSession);
    await _loadSessions();
    if (mounted) {
      setState(() => _isDirty = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Bill split saved successfully!'),
            ],
          ),
          backgroundColor: Colors.teal,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ─── Dialogs & Modals ──────────────────────────────────────────────────────

  void _showAddParticipantDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final upfrontController = TextEditingController(text: '0');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Participant'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Name (e.g. David Tan)',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'WhatsApp Phone (+62...)',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: upfrontController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Paid Upfront (Rp)',
                prefixIcon: Icon(Icons.payment),
                helperText: 'Enter if this person paid part of the bill',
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
              final name = nameController.text.trim();
              if (name.isEmpty) return;

              final upfront = double.tryParse(upfrontController.text.trim()) ?? 0.0;
              final newParticipant = BillParticipant(
                id: 'p_${const Uuid().v4().substring(0, 8)}',
                name: name,
                phone: phoneController.text.trim().isNotEmpty
                    ? phoneController.text.trim()
                    : null,
                paidUpfront: upfront,
              );

              setState(() {
                _currentSession = _currentSession.copyWith(
                  participants: [..._currentSession.participants, newParticipant],
                );
                _recalculate();
              });
              Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showAddItemDialog() {
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    int quantity = 1;
    final Set<String> selectedParticipantIds = {};

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Add Dish or Bill Item',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Item Name (e.g. Wagyu Beef Don, Ice Tea)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: priceController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Price per Unit (Rp)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 1,
                      child: Container(
                        height: 58,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade400),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove, size: 16),
                              onPressed: quantity > 1
                                  ? () => setSheetState(() => quantity--)
                                  : null,
                            ),
                            Text('$quantity', style: const TextStyle(fontWeight: FontWeight.bold)),
                            IconButton(
                              icon: const Icon(Icons.add, size: 16),
                              onPressed: () => setSheetState(() => quantity++),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Who ordered / shared this?',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  selectedParticipantIds.isEmpty
                      ? 'Shared equally by everyone in group'
                      : 'Split among ${selectedParticipantIds.length} selected participant(s)',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: _currentSession.participants.map((p) {
                    final isSelected = selectedParticipantIds.contains(p.id);
                    return FilterChip(
                      selected: isSelected,
                      label: Text(p.name),
                      avatar: CircleAvatar(
                        radius: 10,
                        child: Text(p.initials, style: const TextStyle(fontSize: 9)),
                      ),
                      onSelected: (selected) {
                        setSheetState(() {
                          if (selected) {
                            selectedParticipantIds.add(p.id);
                          } else {
                            selectedParticipantIds.remove(p.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple.shade700,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      final name = nameController.text.trim();
                      final price = double.tryParse(priceController.text.trim()) ?? 0.0;
                      if (name.isEmpty || price <= 0) return;

                      final newItem = BillItem(
                        id: 'item_${const Uuid().v4().substring(0, 8)}',
                        name: name,
                        price: price,
                        quantity: quantity,
                        assignedParticipantIds: selectedParticipantIds.toList(),
                      );

                      setState(() {
                        _currentSession = _currentSession.copyWith(
                          items: [..._currentSession.items, newItem],
                        );
                        _recalculate();
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text('Add Dish to Bill', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showQrisModal(SettlementDebt debt) {
    final debtor = _currentSession.participants.firstWhere(
      (p) => p.id == debt.fromParticipantId,
      orElse: () => BillParticipant(id: debt.fromParticipantId, name: debt.fromName),
    );

    final share = _currentSession.shares.firstWhere(
      (s) => s.participantId == debt.fromParticipantId,
      orElse: () => ParticipantShare(
        participantId: debt.fromParticipantId,
        participantName: debt.fromName,
        itemsSubtotal: debt.amount,
        taxShare: 0,
        serviceShare: 0,
        tipShare: 0,
        discountShare: 0,
        rawTotalShare: debt.amount,
        finalShare: debt.amount,
        roundingDelta: 0,
        paidUpfront: 0,
        netBalance: -debt.amount,
      ),
    );

    final creditor = _currentSession.participants.where((p) => p.id == debt.toParticipantId).firstOrNull;

    final shareText = _qrisService.generateWhatsAppShareText(
      session: _currentSession,
      participant: debtor,
      share: share,
      debt: debt,
      qrisPayload: debt.qrisPayload,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 40, 16, 24),
        child: SingleChildScrollView(
          child: QrisDisplayCard(
            rawQris: debt.qrisPayload ?? '',
            payeeName: '${debt.toName} Bill Share',
            amount: debt.amount,
            nmid: _currentSession.payeeNmid,
            acquirerCode: _currentSession.acquirerCode,
            billNumber: debt.referenceCode,
            currency: _currentSession.currency,
            settlementDebt: debt,
            whatsAppShareText: shareText,
            recipientPhone: creditor?.phone,
            onToggleSettled: () async {
              Navigator.pop(ctx);
              await _service.toggleDebtSettlement(
                _currentSession.id,
                debt.id,
                !debt.isSettled,
              );
              final updated = await _service.getSessionById(_currentSession.id);
              if (updated != null && mounted) {
                setState(() => _currentSession = updated);
              }
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showPostToLedgerDialog() async {
    await PocketService().initialize();
    final pockets = PocketService().getAll();

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Log Bill to Peggy Ledger',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Record an expense transaction of ${_currentSession.formattedGrandTotal} to your personal balance.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            const Text('Select Pocket to Deduct From:', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SizedBox(
              height: 180,
              child: ListView.builder(
                itemCount: pockets.length,
                itemBuilder: (ctx, i) {
                  final p = pockets[i];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.purple.shade50,
                      child: const Icon(Icons.account_balance_wallet, color: Colors.purple, size: 20),
                    ),
                    title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Balance: Rp ${PeepMask.fmt(NumberFormat('#,###', 'id_ID'), p.balance)}'),
                    trailing: const Icon(Icons.check, size: 16),
                    onTap: () async {
                      Navigator.pop(ctx);
                      await _service.logSessionToPeggyLedger(
                        _currentSession,
                        pocketId: int.tryParse(p.id),
                        category: 'Food & Drink',
                      );
                      if (mounted) {
                        setState(() => _isDirty = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Expense logged to ${p.name}!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context);
    final symbol = theme.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FormDiscardScope(
      isDirty: _isDirty,
      title: 'Discard Bill Split?',
      message: 'You have uncommitted bill split changes. If you leave now, your session calculations will be lost.',
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bill Splitter & QRIS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(
                'Multi-payer dining split & dynamic ASPI QRIS 2.0',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.save_outlined),
              tooltip: 'Save Session',
              onPressed: _saveCurrentSession,
            ),
            IconButton(
              icon: const Icon(Icons.receipt_long_outlined),
              tooltip: 'Post to Ledger',
              onPressed: _showPostToLedgerDialog,
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Split Calculator', icon: Icon(Icons.calculate_outlined, size: 18)),
              Tab(text: 'QRIS & Debts', icon: Icon(Icons.qr_code, size: 18)),
              Tab(text: 'Saved History', icon: Icon(Icons.history, size: 18)),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Calculator & Items
            _buildCalculatorTab(symbol, isDark),

            // Tab 2: Settlement Debts & Dynamic QRIS
            _buildSettlementTab(symbol, isDark),

            // Tab 3: Saved History
            _buildHistoryTab(symbol, isDark),
          ],
        ),
        floatingActionButton: _tabController.index == 0
            ? FloatingActionButton.extended(
                onPressed: _showAddItemDialog,
                icon: const Icon(Icons.add),
                label: const Text('Add Dish'),
                backgroundColor: Colors.purple.shade700,
                foregroundColor: Colors.white,
              )
            : null,
      ),
    );
  }

  // ─── TAB 1: Split Calculator ───────────────────────────────────────────────

  Widget _buildCalculatorTab(String symbol, bool isDark) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        // Hero Overview Card
        _buildHeroBanner(symbol, isDark),
        const SizedBox(height: 16),

        // Split Mode Selector
        _buildSplitModeSelector(isDark),
        const SizedBox(height: 16),

        // Participants Section
        _buildParticipantsSection(symbol, isDark),
        const SizedBox(height: 16),

        // Items List (if itemized mode)
        if (_currentSession.splitMethod == SplitMethod.itemized) ...[
          _buildItemsSection(symbol, isDark),
          const SizedBox(height: 16),
        ],

        // Taxes & Service Charge Accordion
        _buildTaxesAndChargesCard(symbol, isDark),
        const SizedBox(height: 16),

        // Calculation Breakdown Card
        _buildCalculationSummaryCard(symbol, isDark),
      ],
    );
  }

  Widget _buildHeroBanner(String symbol, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF3B0764), const Color(0xFF1E1B4B)]
              : [const Color(0xFF7E22CE), const Color(0xFF4338CA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.shade900.withOpacity(0.25),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _currentSession.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _currentSession.acquirerCode,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Host: ${_currentSession.hostName}  •  ${_currentSession.participants.length} Participants',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const Divider(color: Colors.white24, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Grand Total Bill', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  Text(
                    _currentSession.formattedGrandTotal,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Total Paid Upfront', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  Text(
                    _formatMoney(_currentSession.totalPaidUpfront, symbol),
                    style: TextStyle(
                      color: (_currentSession.totalPaidUpfront - _currentSession.grandTotal).abs() < 1
                          ? Colors.greenAccent
                          : Colors.orangeAccent,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSplitModeSelector(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Split Calculation Mode',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: SplitMethod.values.map((mode) {
              final isSelected = _currentSession.splitMethod == mode;
              String label = 'Itemized';
              IconData icon = Icons.receipt;

              switch (mode) {
                case SplitMethod.itemized:
                  label = 'Itemized Dishes';
                  icon = Icons.restaurant;
                  break;
                case SplitMethod.equal:
                  label = 'Equal Split (1/N)';
                  icon = Icons.pie_chart;
                  break;
                case SplitMethod.shares:
                  label = 'Weighted Shares';
                  icon = Icons.scale;
                  break;
                case SplitMethod.exact:
                  label = 'Exact Nominal';
                  icon = Icons.edit_note;
                  break;
                case SplitMethod.percentage:
                  label = 'Percentage (%)';
                  icon = Icons.percent;
                  break;
              }

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  avatar: Icon(icon, size: 16, color: isSelected ? Colors.white : Colors.grey),
                  label: Text(label),
                  selected: isSelected,
                  selectedColor: Colors.purple.shade700,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                  onSelected: (val) {
                    if (val) {
                      setState(() {
                        _currentSession = _currentSession.copyWith(splitMethod: mode);
                        _recalculate();
                      });
                    }
                  },
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildParticipantsSection(String symbol, bool isDark) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Participants (${_currentSession.participants.length})',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.person_add, size: 16),
                  label: const Text('Add Member'),
                  onPressed: _showAddParticipantDialog,
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._currentSession.participants.map((p) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF252538) : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.purple.shade100,
                      child: Text(
                        p.initials,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple.shade900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(
                            p.phone ?? 'No phone',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Paid Upfront', style: TextStyle(fontSize: 9, color: Colors.grey)),
                        Text(
                          _formatMoney(p.paidUpfront, symbol),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: p.paidUpfront > 0 ? Colors.green : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    if (_currentSession.participants.length > 2)
                      IconButton(
                        icon: const Icon(Icons.close, size: 16, color: Colors.grey),
                        onPressed: () {
                          setState(() {
                            _currentSession = _currentSession.copyWith(
                              participants: _currentSession.participants
                                  .where((item) => item.id != p.id)
                                  .toList(),
                            );
                            _recalculate();
                          });
                        },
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

  Widget _buildItemsSection(String symbol, bool isDark) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Dishes & Items (${_currentSession.items.length})',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Dish'),
                  onPressed: _showAddItemDialog,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_currentSession.items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No dishes added yet. Tap "Add Dish" to begin itemized split.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ),
              )
            else
              ..._currentSession.items.map((item) {
                final assignedNames = item.assignedParticipantIds.isEmpty
                    ? 'Everyone'
                    : _currentSession.participants
                        .where((p) => item.assignedParticipantIds.contains(p.id))
                        .map((p) => p.name.split(' ').first)
                        .join(', ');

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.restaurant, size: 16, color: Colors.orange),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.name} (${item.quantity}x)',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            Text(
                              'Ordered by: $assignedNames',
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        _formatMoney(item.totalPrice, symbol),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 16, color: Colors.grey),
                        onPressed: () {
                          setState(() {
                            _currentSession = _currentSession.copyWith(
                              items: _currentSession.items
                                  .where((i) => i.id != item.id)
                                  .toList(),
                            );
                            _recalculate();
                          });
                        },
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

  Widget _buildTaxesAndChargesCard(String symbol, bool isDark) {
    final taxConfig = _currentSession.taxConfig;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
      ),
      child: ExpansionTile(
        initiallyExpanded: true,
        title: const Text(
          'Taxes, Service & Tip (Indonesian Standard)',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Row(
            children: [
              Expanded(
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('11% PPN / Resto Tax', style: TextStyle(fontSize: 12)),
                  value: taxConfig.taxPercent > 0,
                  onChanged: (val) {
                    setState(() {
                      _currentSession = _currentSession.copyWith(
                        taxConfig: taxConfig.copyWith(taxPercent: val == true ? 11.0 : 0.0),
                      );
                      _recalculate();
                    });
                  },
                ),
              ),
              Expanded(
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('5% Service Charge', style: TextStyle(fontSize: 12)),
                  value: taxConfig.servicePercent > 0,
                  onChanged: (val) {
                    setState(() {
                      _currentSession = _currentSession.copyWith(
                        taxConfig: taxConfig.copyWith(servicePercent: val == true ? 5.0 : 0.0),
                      );
                      _recalculate();
                    });
                  },
                ),
              ),
            ],
          ),
          const Divider(height: 12),
          Row(
            children: [
              const Text('Tax Distribution:', style: TextStyle(fontSize: 12)),
              const Spacer(),
              DropdownButton<TaxDistributionMethod>(
                value: taxConfig.distributionMethod,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(
                    value: TaxDistributionMethod.proportional,
                    child: Text('Proportional (Fair share)', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: TaxDistributionMethod.equal,
                    child: Text('Equal among all', style: TextStyle(fontSize: 12)),
                  ),
                ],
                onChanged: (m) {
                  if (m != null) {
                    setState(() {
                      _currentSession = _currentSession.copyWith(
                        taxConfig: taxConfig.copyWith(distributionMethod: m),
                      );
                      _recalculate();
                    });
                  }
                },
              ),
            ],
          ),
          Row(
            children: [
              const Text('Rounding Rule:', style: TextStyle(fontSize: 12)),
              const Spacer(),
              DropdownButton<BillRoundingRule>(
                value: taxConfig.roundingRule,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(
                    value: BillRoundingRule.none,
                    child: Text('No Rounding (Exact)', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: BillRoundingRule.nearest100,
                    child: Text('Nearest Rp 100', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: BillRoundingRule.nearest500,
                    child: Text('Nearest Rp 500', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: BillRoundingRule.nearest1000,
                    child: Text('Nearest Rp 1.000', style: TextStyle(fontSize: 12)),
                  ),
                ],
                onChanged: (r) {
                  if (r != null) {
                    setState(() {
                      _currentSession = _currentSession.copyWith(
                        taxConfig: taxConfig.copyWith(roundingRule: r),
                      );
                      _recalculate();
                    });
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalculationSummaryCard(String symbol, bool isDark) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Calculation Breakdown',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 20),
            _buildSummaryRow('Items Subtotal', _formatMoney(_currentSession.subtotal, symbol)),
            if (_currentSession.discountTotal > 0)
              _buildSummaryRow(
                'Promo Discount',
                '-${_formatMoney(_currentSession.discountTotal, symbol)}',
                color: Colors.green,
              ),
            if (_currentSession.serviceTotal > 0)
              _buildSummaryRow(
                'Service Charge (${_currentSession.taxConfig.servicePercent.toStringAsFixed(0)}%)',
                '+${_formatMoney(_currentSession.serviceTotal, symbol)}',
              ),
            if (_currentSession.taxTotal > 0)
              _buildSummaryRow(
                'Government PPN Tax (${_currentSession.taxConfig.taxPercent.toStringAsFixed(0)}%)',
                '+${_formatMoney(_currentSession.taxTotal, symbol)}',
              ),
            if (_currentSession.tipTotal > 0)
              _buildSummaryRow('Voluntary Tip', '+${_formatMoney(_currentSession.tipTotal, symbol)}'),
            const Divider(height: 20),
            _buildSummaryRow(
              'Grand Total to Settle',
              _formatMoney(_currentSession.grandTotal, symbol),
              isBold: true,
              fontSize: 16,
              color: Colors.purple.shade700,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 13,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ─── TAB 2: Settlement Debts & Dynamic QRIS ────────────────────────────────

  Widget _buildSettlementTab(String symbol, bool isDark) {
    final debts = _currentSession.settlementDebts;
    final shares = _currentSession.shares;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        // Status Alert
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _currentSession.isFullySettled
                ? Colors.green.withOpacity(0.12)
                : Colors.purple.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _currentSession.isFullySettled
                  ? Colors.green.shade400
                  : Colors.purple.shade300,
            ),
          ),
          child: Row(
            children: [
              Icon(
                _currentSession.isFullySettled
                    ? Icons.check_circle
                    : Icons.handshake_outlined,
                color: _currentSession.isFullySettled ? Colors.green : Colors.purple,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentSession.isFullySettled
                          ? 'All Debts Fully Settled!'
                          : '${debts.length} Peer Transfers Required',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      _currentSession.isFullySettled
                          ? 'All participants have reimbursed and balanced accounts.'
                          : 'Balances minimized to eliminate redundant cross-payments.',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        const Text(
          'Who Owes Whom (Minimized Peer Debts)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Tap any card to view dynamic ASPI QRIS 2.0 code or share via WhatsApp.',
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 12),

        if (debts.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 30),
            child: Center(
              child: Text('No debts to settle. All accounts balanced!'),
            ),
          )
        else
          ...debts.map((debt) => _buildDebtCard(debt, symbol, isDark)),

        const SizedBox(height: 24),
        const Text(
          'Individual Participant Receipts',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),

        ...shares.map((share) => _buildShareReceiptCard(share, symbol, isDark)),
      ],
    );
  }

  Widget _buildDebtCard(SettlementDebt debt, String symbol, bool isDark) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: debt.isSettled
              ? Colors.green.shade400
              : (isDark ? Colors.grey.shade800 : Colors.grey.shade200),
          width: debt.isSettled ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showQrisModal(debt),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: debt.isSettled
                        ? Colors.green.shade100
                        : Colors.red.shade100,
                    child: Icon(
                      debt.isSettled ? Icons.check : Icons.arrow_forward,
                      color: debt.isSettled ? Colors.green.shade800 : Colors.red.shade800,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                            children: [
                              TextSpan(
                                text: debt.fromName,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const TextSpan(text: ' owes '),
                              TextSpan(
                                text: debt.toName,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          debt.isSettled ? 'Settled & Verified' : 'Pending payment',
                          style: TextStyle(
                            fontSize: 11,
                            color: debt.isSettled ? Colors.green : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _formatMoney(debt.amount, symbol),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: debt.isSettled ? Colors.green : Colors.red.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.qr_code, size: 14, color: Colors.purple.shade700),
                          const SizedBox(width: 4),
                          Text(
                            'View QRIS',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.purple.shade700,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShareReceiptCard(ParticipantShare share, String symbol, bool isDark) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
      ),
      child: ExpansionTile(
        title: Text(share.participantName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(
          'Total Share: ${_formatMoney(share.finalShare, symbol)}  •  Paid: ${_formatMoney(share.paidUpfront, symbol)}',
          style: const TextStyle(fontSize: 11),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: share.isCreditor
                ? Colors.green.withOpacity(0.15)
                : (share.isDebtor ? Colors.red.withOpacity(0.15) : Colors.grey.withOpacity(0.15)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            share.isCreditor
                ? '+${_formatMoney(share.netBalance, symbol)}'
                : (share.isDebtor ? _formatMoney(share.netBalance, symbol) : 'Balanced'),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: share.isCreditor
                  ? Colors.green
                  : (share.isDebtor ? Colors.red.shade700 : Colors.grey),
            ),
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          _buildSummaryRow('Items Subtotal', _formatMoney(share.itemsSubtotal, symbol)),
          _buildSummaryRow('PPN Tax Share', '+${_formatMoney(share.taxShare, symbol)}'),
          _buildSummaryRow('Service Charge Share', '+${_formatMoney(share.serviceShare, symbol)}'),
          if (share.tipShare > 0)
            _buildSummaryRow('Tip Share', '+${_formatMoney(share.tipShare, symbol)}'),
          if (share.discountShare > 0)
            _buildSummaryRow('Discount Share', '-${_formatMoney(share.discountShare, symbol)}', color: Colors.green),
          const Divider(height: 12),
          _buildSummaryRow('Calculated Total Share', _formatMoney(share.finalShare, symbol), isBold: true),
        ],
      ),
    );
  }

  // ─── TAB 3: Saved History ──────────────────────────────────────────────────

  Widget _buildHistoryTab(String symbol, bool isDark) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_savedSessions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_toggle_off, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text('No saved bill split sessions', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              'Save your active splits to access past settlements.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      itemCount: _savedSessions.length,
      itemBuilder: (ctx, index) {
        final session = _savedSessions[index];
        final dateStr = DateFormat('dd MMM yyyy, HH:mm').format(session.date);

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(
              backgroundColor: Colors.purple.shade50,
              child: const Icon(Icons.receipt, color: Colors.purple),
            ),
            title: Text(session.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dateStr, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                Text(
                  '${session.participants.length} people  •  ${session.settlementDebts.length} debts (${session.settledDebtsCount} settled)',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
            trailing: Text(
              session.formattedGrandTotal,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            onTap: () {
              setState(() {
                _currentSession = session;
                _tabController.animateTo(0);
              });
            },
          ),
        );
      },
    );
  }
}
