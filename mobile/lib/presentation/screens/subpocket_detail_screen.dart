import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/presentation/widgets/master_data_icon.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/models/pocket_allocation_summary.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/screens/add_transaction_screen.dart';
import 'package:peggy/presentation/screens/transaction_detail_screen.dart';
import 'package:peggy/presentation/widgets/invite_picker_bottom_sheet.dart';
import 'package:peggy/presentation/widgets/pocket_activity_feed_view.dart';
import 'package:peggy/presentation/widgets/pocket_discussion_view.dart';
import 'package:peggy/presentation/screens/balance_reconciliation_screen.dart';
import 'package:peggy/presentation/screens/historical_balance_screen.dart';
import 'package:peggy/presentation/widgets/context_aware_empty_state.dart';

class SubpocketDetailScreen extends StatefulWidget {
  final Pocket pocket;
  final bool autoFetch;
  final int initialTabIndex;

  const SubpocketDetailScreen({
    super.key,
    required this.pocket,
    this.autoFetch = true,
    this.initialTabIndex = 0,
  });

  @override
  State<SubpocketDetailScreen> createState() => _SubpocketDetailScreenState();
}

class _SubpocketDetailScreenState extends State<SubpocketDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TransactionService _txService = TransactionService();
  final PocketService _pocketService = PocketService();

  late Pocket _currentPocket;
  List<Transaction> _pocketTransactions = [];
  bool _isLoadingTx = false;
  TransactionType? _txTypeFilter;

  // Subpockets & Allocations state
  List<Subpocket> _subpockets = [];
  bool _isLoadingSubpockets = false;
  SubpocketType? _subpocketTypeFilter;

  // Collaborators & Invitations state
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _invitations = [];
  bool _isLoadingMembers = false;

  PocketAllocationSummary get _summary => PocketAllocationSummary.calculate(
        actualBalance: _currentPocket.balance,
        subpockets: _subpockets,
      );

  @override
  void initState() {
    super.initState();
    _currentPocket = widget.pocket;
    _tabController = TabController(length: 5, vsync: this, initialIndex: widget.initialTabIndex);
    _loadTransactions();
    if (widget.autoFetch) {
      _loadSubpockets();
      _loadMembers();
    } else {
      _subpockets = _pocketService.getAllSubpocketsCached(_currentPocket.id);
      _members = [
        {'id': 1, 'email': 'you@peggy.app', 'role': 'Owner', 'status': 'Active'},
        {'id': 2, 'email': 'partner@peggy.app', 'role': 'Member', 'status': 'Active'},
      ];
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshPocketData() async {
    final updated = _pocketService.getPocketById(_currentPocket.id);
    if (updated != null && mounted) {
      setState(() => _currentPocket = updated);
    }
  }

  Future<void> _loadTransactions() async {
    setState(() => _isLoadingTx = true);
    try {
      if (widget.autoFetch) {
        await _txService.initialize();
      }
      final allTx = _txService.getAllTransactions();
      final pId = int.tryParse(_currentPocket.id);
      _pocketTransactions = allTx.where((tx) => tx.pocketId == pId).toList();
    } catch (_) {}
    if (mounted) setState(() => _isLoadingTx = false);
  }

  Future<void> _loadSubpockets() async {
    setState(() => _isLoadingSubpockets = true);
    try {
      final list = await _pocketService.getSubpockets(_currentPocket.id);
      if (mounted) setState(() => _subpockets = list);
    } catch (_) {}
    if (mounted) setState(() => _isLoadingSubpockets = false);
  }

  Future<void> _loadMembers() async {
    if (!widget.autoFetch) {
      _members = [
        {'id': 1, 'email': 'you@peggy.app', 'role': 'Owner', 'status': 'Active'},
        {'id': 2, 'email': 'partner@peggy.app', 'role': 'Member', 'status': 'Active'},
      ];
      return;
    }

    setState(() => _isLoadingMembers = true);
    try {
      final members = await _pocketService.getPocketMembers(_currentPocket.id);
      final invitations = await _pocketService.getPocketInvitations(_currentPocket.id);
      if (mounted) {
        setState(() {
          _members = members;
          _invitations = invitations;
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoadingMembers = false);
  }

  void _showAddSubpocketDialog({Subpocket? existing}) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final targetController = TextEditingController(
      text: existing != null && existing.targetAmount > 0
          ? existing.targetAmount.toStringAsFixed(0)
          : '',
    );
    final initialAllocController = TextEditingController();
    SubpocketType selectedType = existing?.type ?? SubpocketType.spending;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(existing == null ? 'Add Allocation / Reservation' : 'Edit Allocation'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Assign money to food, travel, goals, or reserve for bills without pretending each allocation is a separate bank account.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Purpose / Name *',
                    hintText: 'e.g. Food & Dining, Rent Bill, Bali Trip',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<SubpocketType>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Purpose Category',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: SubpocketType.spending,
                      child: Row(
                        children: [
                          Icon(Icons.restaurant_outlined, size: 18, color: Colors.green),
                          SizedBox(width: 8),
                          Text('Flexible Spending (Food, Transport, Fun)'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: SubpocketType.bill,
                      child: Row(
                        children: [
                          Icon(Icons.receipt_long, size: 18, color: Colors.orange),
                          SizedBox(width: 8),
                          Text('Bill Reservation (Rent, Electricity, WiFi)'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: SubpocketType.goal,
                      child: Row(
                        children: [
                          Icon(Icons.flight_takeoff, size: 18, color: Colors.blue),
                          SizedBox(width: 8),
                          Text('Target Goal (Travel, Gadget, Milestone)'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: SubpocketType.savings,
                      child: Row(
                        children: [
                          Icon(Icons.savings_outlined, size: 18, color: Colors.teal),
                          SizedBox(width: 8),
                          Text('Savings Reserve (Emergency, Buffer)'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: SubpocketType.other,
                      child: Row(
                        children: [
                          Icon(Icons.label_outline, size: 18, color: Colors.purple),
                          SizedBox(width: 8),
                          Text('Other Custom Purpose'),
                        ],
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setDlgState(() => selectedType = val);
                    }
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: targetController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Target Budget (${_currentPocket.currency})',
                    prefixText: '${_currentPocket.currencySymbol} ',
                    border: const OutlineInputBorder(),
                    helperText: 'Optional spending ceiling or goal target',
                  ),
                ),
                if (existing == null && _summary.unallocatedBalance > 0) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: initialAllocController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Initial Allocation from Unallocated',
                      prefixText: '${_currentPocket.currencySymbol} ',
                      border: const OutlineInputBorder(),
                      helperText: 'Available unallocated: ${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _summary.unallocatedBalance)}',
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                final target = double.tryParse(targetController.text.trim()) ?? 0.0;
                final initialAlloc = double.tryParse(initialAllocController.text.trim()) ?? 0.0;
                Navigator.pop(ctx);

                try {
                  if (existing == null) {
                    await _pocketService.createSubpocket(
                      pocketId: _currentPocket.id,
                      name: name,
                      targetAmount: target,
                      initialBalance: initialAlloc,
                      type: selectedType,
                    );
                  } else {
                    await _pocketService.updateSubpocket(
                      existing.copyWith(name: name, targetAmount: target, type: selectedType),
                    );
                  }
                  await _refreshPocketData();
                  await _loadSubpockets();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(existing == null ? 'Allocation purpose created!' : 'Allocation updated!')),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                  }
                }
              },
              child: Text(existing == null ? 'Create' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _allocateFunds(Subpocket sub) {
    final controller = TextEditingController();
    final summary = _summary;
    final unallocated = summary.unallocatedBalance;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Assign Funds to ${sub.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blueGrey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Actual Account Balance:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        Text(_currentPocket.formattedBalance, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Unallocated Ready to Assign:', style: TextStyle(fontSize: 11, color: Colors.blueGrey)),
                        Text(
                          '${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), unallocated)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: unallocated > 0 ? Colors.green[700] : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Amount to Assign',
                  prefixText: '${_currentPocket.currencySymbol} ',
                  border: const OutlineInputBorder(),
                  helperText: 'Assigning money does not alter your bank balance',
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ActionChip(
                      label: const Text('+100k', style: TextStyle(fontSize: 11)),
                      onPressed: () {
                        controller.text = '100000';
                      },
                    ),
                    const SizedBox(width: 6),
                    ActionChip(
                      label: const Text('+500k', style: TextStyle(fontSize: 11)),
                      onPressed: () {
                        controller.text = '500000';
                      },
                    ),
                    if (sub.targetAmount > sub.balance) ...[
                      const SizedBox(width: 6),
                      ActionChip(
                        label: const Text('Fill Target', style: TextStyle(fontSize: 11)),
                        onPressed: () {
                          final needed = sub.targetAmount - sub.balance;
                          controller.text = needed.toStringAsFixed(0);
                        },
                      ),
                    ],
                    if (unallocated > 0) ...[
                      const SizedBox(width: 6),
                      ActionChip(
                        label: const Text('All Unallocated', style: TextStyle(fontSize: 11)),
                        onPressed: () {
                          controller.text = unallocated.toStringAsFixed(0);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final amt = double.tryParse(controller.text.trim());
                if (amt == null || amt <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a valid amount')),
                  );
                  return;
                }
                if (amt > unallocated) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Cannot assign more than unallocated funds (${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), unallocated)})'),
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx);

                try {
                  await _pocketService.allocateFunds(
                    pocketId: _currentPocket.id,
                    subpocketId: sub.id,
                    amount: amt,
                  );
                  await _refreshPocketData();
                  await _loadSubpockets();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Assigned ${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), amt)} to ${sub.name}'),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Assignment failed: $e')));
                  }
                }
              },
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
  }

  void _deallocateFunds(Subpocket sub) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Release Funds from ${sub.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Assigned Balance: ${sub.formattedBalance(_currentPocket.currencySymbol)}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.blueGrey),
            ),
            const SizedBox(height: 6),
            const Text(
              'Released money returns to your unallocated pool in this pocket. Bank balance remains unchanged.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Amount to Release to Unallocated',
                prefixText: '${_currentPocket.currencySymbol} ',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ActionChip(
                  label: const Text('50%', style: TextStyle(fontSize: 11)),
                  onPressed: () {
                    controller.text = (sub.balance * 0.5).toStringAsFixed(0);
                  },
                ),
                const SizedBox(width: 8),
                ActionChip(
                  label: const Text('All (100%)', style: TextStyle(fontSize: 11)),
                  onPressed: () {
                    controller.text = sub.balance.toStringAsFixed(0);
                  },
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(controller.text.trim());
              if (amt == null || amt <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid amount')),
                );
                return;
              }
              if (amt > sub.balance) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Cannot release more than available envelope balance (${sub.formattedBalance(_currentPocket.currencySymbol)})')),
                );
                return;
              }
              Navigator.pop(ctx);

              try {
                await _pocketService.deallocateFunds(
                  pocketId: _currentPocket.id,
                  subpocketId: sub.id,
                  amount: amt,
                );
                await _refreshPocketData();
                await _loadSubpockets();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Released ${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), amt)} back to Unallocated pool'),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Release failed: $e')));
                }
              }
            },
            child: const Text('Release to Unallocated'),
          ),
        ],
      ),
    );
  }

  Future<void> _autoDistributeFunds() async {
    try {
      final funded = await _pocketService.autoDistributeToBillsAndGoals(_currentPocket.id);
      await _refreshPocketData();
      await _loadSubpockets();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              funded > 0
                  ? 'Auto-funded $funded bill reservation(s) & goal(s) from unallocated cash!'
                  : 'All bill reservations and goals are already funded or no unallocated balance available.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _deleteSubpocket(Subpocket sub) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${sub.name}"?'),
        content: Text(
          sub.balance > 0
              ? 'This envelope still has ${sub.formattedBalance(_currentPocket.currencySymbol)}. Please deallocate funds first before deleting.'
              : 'Are you sure you want to delete this subpocket envelope?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          if (sub.balance <= 0)
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _pocketService.deleteSubpocket(sub.id, _currentPocket.id);
        await _loadSubpockets();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Deleted "${sub.name}"')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  Future<void> _inviteMember() async {
    final picked = await InvitePickerBottomSheet.show(
      context,
      pocketId: _currentPocket.id,
    );
    if (picked != null && picked.isNotEmpty) {
      final inviteesPayload = picked
          .map((item) => {
                'userId': item.userId,
                'role': item.selectedRole.toLowerCase(),
                'email': item.email,
              })
          .toList();

      try {
        await _pocketService.inviteCollaborators(_currentPocket.id, inviteesPayload);
        await _loadMembers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Invited ${picked.length} collaborator(s)!')),
          );
        }
      } catch (_) {
        // Fallback optimistic update
        setState(() {
          for (final item in picked) {
            _members.add({
              'email': item.displayName.isNotEmpty ? item.displayName : (item.email ?? item.userCode),
              'role': item.selectedRole[0].toUpperCase() + item.selectedRole.substring(1),
              'status': 'Pending',
            });
          }
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Invited ${picked.length} collaborator(s)!')),
          );
        }
      }
    }
  }

  Future<void> _removeMember(Map<String, dynamic> member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Collaborator?'),
        content: Text('Are you sure you want to remove ${member['email'] ?? member['displayName'] ?? 'this member'} from ${_currentPocket.name}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        if (member['id'] != null) {
          await _pocketService.removePocketMember(member['id']);
        }
        await _loadMembers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Member removed')),
          );
        }
      } catch (e) {
        setState(() {
          _members.removeWhere((m) => m == member);
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Member removed locally')),
          );
        }
      }
    }
  }

  double get _totalInflows => _pocketTransactions
      .where((t) => t.type == TransactionType.income)
      .fold(0.0, (s, t) => s + t.amount);

  double get _totalOutflows => _pocketTransactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0.0, (s, t) => s + t.amount);

  List<Transaction> get _filteredTransactions {
    if (_txTypeFilter == null) return _pocketTransactions;
    return _pocketTransactions.where((t) => t.type == _txTypeFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_currentPocket.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            Text(
              '${_currentPocket.type.name.toUpperCase()} • ${_currentPocket.formattedBalance}',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.show_chart, color: Colors.white),
            tooltip: 'Balance History & Chart',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => HistoricalBalanceScreen(
                    initialPocket: _currentPocket,
                    allPockets: _pocketService.getAll(),
                  ),
                ),
              );
              await _refreshPocketData();
            },
          ),
          IconButton(
            icon: const Icon(Icons.fact_check_outlined, color: Colors.white),
            tooltip: 'Reconcile Balance',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => BalanceReconciliationScreen(initialPocket: _currentPocket),
                ),
              );
              await _refreshPocketData();
              await _loadTransactions();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(key: ValueKey('pocket_tab_history'), icon: Icon(Icons.receipt_long), text: 'History'),
            Tab(key: ValueKey('pocket_tab_subpockets'), icon: Icon(Icons.pie_chart_outline), text: 'Allocations'),
            Tab(key: ValueKey('pocket_tab_discussion'), icon: Icon(Icons.forum_outlined), text: 'Discussion'),
            Tab(key: ValueKey('pocket_tab_activity'), icon: Icon(Icons.bolt), text: 'Activity'),
            Tab(key: ValueKey('pocket_tab_members'), icon: Icon(Icons.group), text: 'Members'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. Transaction History Tab
          RefreshIndicator(
            onRefresh: () async {
              await _refreshPocketData();
              await _loadTransactions();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Pocket Cash Flow & Allocation Summary
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.primaryNavy,
                        AppColors.primaryCobalt,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryNavy.withValues(alpha: 0.25),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.account_balance_wallet_outlined, size: 16, color: Colors.white70),
                              const SizedBox(width: 6),
                              const Text('Pocket Balance', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${_pocketTransactions.length} Entries',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _currentPocket.formattedBalance,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Actual recorded account balance in ${_currentPocket.institutionId ?? _currentPocket.name}',
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ),

                      // Prominent Available-to-Spend Box
                      Container(
                        margin: const EdgeInsets.only(top: 12, bottom: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.verified_outlined, size: 15, color: Colors.greenAccent),
                                    SizedBox(width: 6),
                                    Text(
                                      'Available to Spend',
                                      style: TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _summary.availableToSpend)}',
                                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Safe spending estimate after reserving ${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _summary.totalReservedBills)} for bills and ${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _summary.totalSavingsAndGoals)} for goals',
                              style: const TextStyle(color: Colors.white70, fontSize: 10),
                            ),
                          ],
                        ),
                      ),

                      // Metric breakdown pills
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Unallocated', style: TextStyle(color: Colors.white70, fontSize: 10)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _summary.unallocatedBalance)}',
                                    style: TextStyle(
                                      color: _summary.unallocatedBalance >= 0 ? Colors.white : Colors.redAccent,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Bills Reserved', style: TextStyle(color: Colors.orangeAccent, fontSize: 10)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _summary.totalReservedBills)}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Goals / Savings', style: TextStyle(color: Colors.lightBlueAccent, fontSize: 10)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _summary.totalSavingsAndGoals)}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (_summary.isOverallocated) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.redAccent),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 16),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Over-allocated by ${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _summary.overallocatedAmount)}! Envelopes exceed bank balance.',
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Inflow (+)', style: TextStyle(color: Colors.greenAccent, fontSize: 11)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '+${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _totalInflows)}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Outflow (-)', style: TextStyle(color: Colors.redAccent, fontSize: 11)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '-${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _totalOutflows)}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const ValueKey('reconcile_pocket_button'),
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => BalanceReconciliationScreen(initialPocket: _currentPocket),
                                  ),
                                );
                                await _refreshPocketData();
                                await _loadTransactions();
                              },
                              icon: const Icon(Icons.fact_check_outlined, color: Colors.white, size: 16),
                              label: const Text('Reconcile Balance', style: TextStyle(color: Colors.white, fontSize: 12)),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.white38),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                minimumSize: const Size.fromHeight(36),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: () {
                              _tabController.animateTo(1);
                            },
                            icon: const Icon(Icons.pie_chart_outline, color: Colors.white, size: 16),
                            label: const Text('Allocations', style: TextStyle(color: Colors.white, fontSize: 12)),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white38),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              minimumSize: const Size(100, 36),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Controls row: Filter chips and + Add Transaction
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        ChoiceChip(
                          key: const ValueKey('tx_filter_all'),
                          label: const Text('All'),
                          selected: _txTypeFilter == null,
                          onSelected: (_) => setState(() => _txTypeFilter = null),
                        ),
                        const SizedBox(width: 6),
                        ChoiceChip(
                          key: const ValueKey('tx_filter_expenses'),
                          label: const Text('Expense'),
                          selected: _txTypeFilter == TransactionType.expense,
                          onSelected: (_) => setState(() => _txTypeFilter = TransactionType.expense),
                        ),
                        const SizedBox(width: 6),
                        ChoiceChip(
                          key: const ValueKey('tx_filter_income'),
                          label: const Text('Income'),
                          selected: _txTypeFilter == TransactionType.income,
                          onSelected: (_) => setState(() => _txTypeFilter = TransactionType.income),
                        ),
                      ],
                    ),
                    IconButton(
                      key: const ValueKey('add_tx_in_pocket_button'),
                      tooltip: 'Add Transaction to Pocket',
                      icon: const Icon(Icons.add_circle, color: Colors.blue, size: 28),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddTransactionScreen(
                              initialPocketId: int.tryParse(_currentPocket.id),
                            ),
                          ),
                        );
                        _loadTransactions();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Transactions List
                if (_isLoadingTx)
                  const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
                else if (_filteredTransactions.isEmpty)
                  _pocketTransactions.isEmpty
                      ? ContextAwareEmptyState.newPocket(
                          pocketName: _currentPocket.name,
                          primaryButtonKey: const ValueKey('pocket_record_first_expense_button'),
                          onRecordExpense: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddTransactionScreen(
                                  initialPocketId: int.tryParse(_currentPocket.id),
                                  initialType: TransactionType.expense,
                                ),
                              ),
                            );
                            _loadTransactions();
                          },
                          onAddIncome: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddTransactionScreen(
                                  initialPocketId: int.tryParse(_currentPocket.id),
                                  initialType: TransactionType.income,
                                ),
                              ),
                            );
                            _loadTransactions();
                          },
                        )
                      : ContextAwareEmptyState.noFilterResults(
                          activeFilterCount: _txTypeFilter != null ? 1 : null,
                          primaryButtonKey: const ValueKey('pocket_clear_filters_button'),
                          onClearFilters: () {
                            setState(() => _txTypeFilter = null);
                          },
                          onAddTransaction: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddTransactionScreen(
                                  initialPocketId: int.tryParse(_currentPocket.id),
                                  initialType: _txTypeFilter,
                                ),
                              ),
                            );
                            _loadTransactions();
                          },
                        )
                else
                  ..._filteredTransactions.map((tx) {
                    final isExpense = tx.type == TransactionType.expense;
                    final category = CategoryManager.getCategoryById(tx.category);

                    return Card(
                      key: ValueKey('pocket_tx_${tx.id}'),
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 1,
                      child: ListTile(
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TransactionDetailScreen(transaction: tx),
                            ),
                          );
                          _loadTransactions();
                        },
                        leading: CircleAvatar(
                          backgroundColor: category.color.withValues(alpha: 0.15),
                          child: CategoryIcon(category: category, size: 20),
                        ),
                        title: Text(tx.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(
                          '${category.label ?? tx.category} • ${DateFormat('d MMM yyyy, HH:mm').format(tx.date)}',
                          style: TextStyle(color: Colors.grey[600], fontSize: 11),
                        ),
                        trailing: Text(
                          '${isExpense ? '-' : '+'}${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), tx.amount)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isExpense ? Colors.red : Colors.green[700],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),

          // 2. Allocations & Envelopes Tab
          Scaffold(
            floatingActionButton: FloatingActionButton.extended(
              key: const ValueKey('add_subpocket_button'),
              onPressed: () => _showAddSubpocketDialog(),
              icon: const Icon(Icons.add),
              label: const Text('New Envelope'),
            ),
            body: RefreshIndicator(
              onRefresh: () async {
                await _refreshPocketData();
                await _loadSubpockets();
              },
              child: _isLoadingSubpockets
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(16).copyWith(bottom: 88),
                      children: [
                        // Top Allocation & Reservation Dashboard Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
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
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).primaryColor.withValues(alpha: 0.12),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(Icons.pie_chart_outline, size: 18, color: Theme.of(context).primaryColor),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'Allocation & Reservation',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    _currentPocket.formattedBalance,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Track food, travel, and goals while reserving bill money without pretending each allocation is a separate account.',
                                style: TextStyle(color: Colors.grey[600], fontSize: 11),
                              ),
                              const SizedBox(height: 14),

                              // Multi-segment Visual Allocation Proportion Bar
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  height: 10,
                                  width: double.infinity,
                                  color: Colors.grey[200],
                                  child: Row(
                                    children: [
                                      if (_summary.billsRatio > 0)
                                        Flexible(
                                          flex: (_summary.billsRatio * 1000).round(),
                                          child: Container(color: Colors.orange),
                                        ),
                                      if (_summary.savingsRatio > 0)
                                        Flexible(
                                          flex: (_summary.savingsRatio * 1000).round(),
                                          child: Container(color: Colors.blue),
                                        ),
                                      if (_summary.flexibleRatio > 0)
                                        Flexible(
                                          flex: (_summary.flexibleRatio * 1000).round(),
                                          child: Container(color: Colors.green),
                                        ),
                                      if (_summary.unallocatedRatio > 0)
                                        Flexible(
                                          flex: (_summary.unallocatedRatio * 1000).round(),
                                          child: Container(color: Colors.grey[400]),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Legend
                              Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                children: [
                                  _AllocationLegend(color: Colors.orange, label: 'Bills (${(_summary.billsRatio * 100).round()}%)'),
                                  _AllocationLegend(color: Colors.blue, label: 'Goals (${(_summary.savingsRatio * 100).round()}%)'),
                                  _AllocationLegend(color: Colors.green, label: 'Spending (${(_summary.flexibleRatio * 100).round()}%)'),
                                  _AllocationLegend(color: Colors.grey[500]!, label: 'Unallocated (${(_summary.unallocatedRatio * 100).round()}%)'),
                                ],
                              ),
                              const SizedBox(height: 14),

                              // 2 Metric Tiles: Unallocated vs Reserved for Bills
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.purple.withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.purple.withValues(alpha: 0.2)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Row(
                                            children: [
                                              Icon(Icons.savings, size: 14, color: Colors.purple),
                                              SizedBox(width: 4),
                                              Text('Unallocated Cash', style: TextStyle(color: Colors.purple, fontSize: 11, fontWeight: FontWeight.bold)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _summary.unallocatedBalance)}',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          const Text('Ready to assign to purposes', style: TextStyle(color: Colors.grey, fontSize: 10)),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.orange.withValues(alpha: 0.2)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Row(
                                            children: [
                                              Icon(Icons.lock_clock, size: 14, color: Colors.orange),
                                              SizedBox(width: 4),
                                              Text('Reserved for Bills', style: TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.bold)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${_currentPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), _summary.totalReservedBills)}',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          const Text('Committed funds protected', style: TextStyle(color: Colors.grey, fontSize: 10)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Quick Action Row
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _autoDistributeFunds(),
                                      icon: const Icon(Icons.bolt, size: 16, color: Colors.orange),
                                      label: const Text('Auto-Fund Bills', style: TextStyle(fontSize: 12)),
                                      style: OutlinedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () => _showAddSubpocketDialog(),
                                      icon: const Icon(Icons.add, size: 16),
                                      label: const Text('New Purpose', style: TextStyle(fontSize: 12)),
                                      style: ElevatedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Purpose Category Filter Chips
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ChoiceChip(
                                label: Text('All (${_subpockets.length})'),
                                selected: _subpocketTypeFilter == null,
                                onSelected: (_) => setState(() => _subpocketTypeFilter = null),
                              ),
                              const SizedBox(width: 6),
                              ChoiceChip(
                                avatar: const Icon(Icons.receipt_long, size: 14, color: Colors.orange),
                                label: Text('Bills (${_subpockets.where((s) => s.isReservation).length})'),
                                selected: _subpocketTypeFilter == SubpocketType.bill,
                                onSelected: (_) => setState(() => _subpocketTypeFilter = SubpocketType.bill),
                              ),
                              const SizedBox(width: 6),
                              ChoiceChip(
                                avatar: const Icon(Icons.restaurant_outlined, size: 14, color: Colors.green),
                                label: Text('Spending (${_subpockets.where((s) => s.isFlexibleSpending).length})'),
                                selected: _subpocketTypeFilter == SubpocketType.spending,
                                onSelected: (_) => setState(() => _subpocketTypeFilter = SubpocketType.spending),
                              ),
                              const SizedBox(width: 6),
                              ChoiceChip(
                                avatar: const Icon(Icons.flight_takeoff, size: 14, color: Colors.blue),
                                label: Text('Goals & Savings (${_subpockets.where((s) => s.isSavingsOrGoal).length})'),
                                selected: _subpocketTypeFilter == SubpocketType.goal,
                                onSelected: (_) => setState(() => _subpocketTypeFilter = SubpocketType.goal),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Subpockets List or Empty State
                        if (_subpockets.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.folder_open, size: 64, color: Colors.grey[300]),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'No Subpocket Envelopes',
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Create envelopes to organize your money into specific spending pots and savings targets.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.grey, fontSize: 13),
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton.icon(
                                    onPressed: () => _showAddSubpocketDialog(),
                                    icon: const Icon(Icons.add),
                                    label: const Text('Create First Envelope'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else ...[
                          ..._subpockets
                              .where((s) {
                                if (_subpocketTypeFilter == null) return true;
                                if (_subpocketTypeFilter == SubpocketType.bill) return s.isReservation;
                                if (_subpocketTypeFilter == SubpocketType.spending) return s.isFlexibleSpending;
                                if (_subpocketTypeFilter == SubpocketType.goal || _subpocketTypeFilter == SubpocketType.savings) {
                                  return s.isSavingsOrGoal;
                                }
                                return s.type == _subpocketTypeFilter;
                              })
                              .map((s) {
                                final pct = s.progress;
                                final isBill = s.isReservation;
                                final isGoal = s.type == SubpocketType.goal;
                                final isSaving = s.type == SubpocketType.savings;

                                Color badgeColor = Colors.green;
                                IconData badgeIcon = Icons.restaurant_outlined;
                                String badgeText = 'SPENDING';

                                if (isBill) {
                                  badgeColor = Colors.orange;
                                  badgeIcon = Icons.lock_clock;
                                  badgeText = 'RESERVED BILL';
                                } else if (isGoal) {
                                  badgeColor = Colors.blue;
                                  badgeIcon = Icons.flight_takeoff;
                                  badgeText = 'GOAL TARGET';
                                } else if (isSaving) {
                                  badgeColor = Colors.teal;
                                  badgeIcon = Icons.savings_outlined;
                                  badgeText = 'SAVINGS RESERVE';
                                }

                                return Card(
                                  key: ValueKey('subpocket_card_${s.id}'),
                                  elevation: 1.5,
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: badgeColor.withValues(alpha: 0.12),
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(badgeIcon, size: 11, color: badgeColor),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          badgeText,
                                                          style: TextStyle(color: badgeColor, fontSize: 10, fontWeight: FontWeight.bold),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    s.name,
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                Column(
                                                  crossAxisAlignment: CrossAxisAlignment.end,
                                                  children: [
                                                    Text(
                                                      s.formattedBalance(_currentPocket.currencySymbol),
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 16,
                                                        color: Theme.of(context).primaryColor,
                                                      ),
                                                    ),
                                                    const Text('Assigned', style: TextStyle(fontSize: 10, color: Colors.grey)),
                                                  ],
                                                ),
                                                PopupMenuButton<String>(
                                                  icon: const Icon(Icons.more_vert, size: 18),
                                                  onSelected: (val) {
                                                    if (val == 'edit') {
                                                      _showAddSubpocketDialog(existing: s);
                                                    } else if (val == 'deallocate') {
                                                      _deallocateFunds(s);
                                                    } else if (val == 'delete') {
                                                      _deleteSubpocket(s);
                                                    }
                                                  },
                                                  itemBuilder: (_) => [
                                                    const PopupMenuItem(
                                                      value: 'edit',
                                                      child: Row(children: [
                                                        Icon(Icons.edit, size: 16),
                                                        SizedBox(width: 8),
                                                        Text('Edit Allocation'),
                                                      ]),
                                                    ),
                                                    const PopupMenuItem(
                                                      value: 'deallocate',
                                                      child: Row(children: [
                                                        Icon(Icons.arrow_back, size: 16),
                                                        SizedBox(width: 8),
                                                        Text('Release to Unallocated'),
                                                      ]),
                                                    ),
                                                    const PopupMenuItem(
                                                      value: 'delete',
                                                      child: Row(children: [
                                                        Icon(Icons.delete, color: Colors.red, size: 16),
                                                        SizedBox(width: 8),
                                                        Text('Delete Envelope', style: TextStyle(color: Colors.red)),
                                                      ]),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        if (s.targetAmount > 0) ...[
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Target: ${s.formattedTarget(_currentPocket.currencySymbol)}',
                                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                                              ),
                                              Text(
                                                '${s.percentage}%',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: pct >= 1.0 ? Colors.green : Colors.blueGrey,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(6),
                                            child: LinearProgressIndicator(
                                              value: pct,
                                              minHeight: 8,
                                              backgroundColor: Colors.grey[200],
                                              valueColor: AlwaysStoppedAnimation<Color>(
                                                pct >= 1.0 ? Colors.green : badgeColor,
                                              ),
                                            ),
                                          ),
                                        ] else
                                          const Text(
                                            'Open-ended Envelope (No target)',
                                            style: TextStyle(fontSize: 11, color: Colors.grey),
                                          ),
                                        const SizedBox(height: 12),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            if (s.balance > 0) ...[
                                              OutlinedButton.icon(
                                                key: ValueKey('deallocate_${s.id}'),
                                                onPressed: () => _deallocateFunds(s),
                                                icon: const Icon(Icons.arrow_back, size: 14),
                                                label: const Text('Return', style: TextStyle(fontSize: 12)),
                                                style: OutlinedButton.styleFrom(
                                                  visualDensity: VisualDensity.compact,
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                            ],
                                            ElevatedButton.icon(
                                              key: ValueKey('allocate_${s.id}'),
                                              onPressed: () => _allocateFunds(s),
                                              icon: const Icon(Icons.add, size: 14),
                                              label: const Text('Allocate', style: TextStyle(fontSize: 12)),
                                              style: ElevatedButton.styleFrom(
                                                visualDensity: VisualDensity.compact,
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                        ],
                      ],
                    ),
            ),
          ),

          // 3. Pocket Group General Discussion
          PocketDiscussionView(
            pocketId: _currentPocket.id,
            autoFetch: widget.autoFetch,
          ),

          // 4. Feed & Activity Timeline
          PocketActivityFeedView(
            pocketId: _currentPocket.id,
            autoFetch: widget.autoFetch,
          ),

          // 5. Collaborators & Invitations List
          Scaffold(
            floatingActionButton: FloatingActionButton.extended(
              key: const ValueKey('invite_collaborator_button'),
              onPressed: _inviteMember,
              icon: const Icon(Icons.person_add),
              label: const Text('Invite Member'),
            ),
            body: RefreshIndicator(
              onRefresh: _loadMembers,
              child: _isLoadingMembers
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(16).copyWith(bottom: 80),
                      children: [
                        // Section: Active Members
                        Row(
                          children: [
                            const Icon(Icons.people, size: 18, color: Colors.blueGrey),
                            const SizedBox(width: 6),
                            Text(
                              'Active Collaborators (${_members.length})',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.blueGrey),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ..._members.map((c) {
                          final role = (c['role'] as String? ?? 'Member').toUpperCase();
                          final isOwner = role == 'OWNER';
                          final email = c['email'] as String? ?? c['displayName'] as String? ?? 'Member';

                          return Card(
                            elevation: 1,
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isOwner ? Colors.amber.withValues(alpha: 0.2) : Colors.blue.withValues(alpha: 0.1),
                                child: Icon(
                                  isOwner ? Icons.star : Icons.person,
                                  color: isOwner ? Colors.amber[800] : Colors.blue,
                                ),
                              ),
                              title: Text(email, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              subtitle: Text('Role: $role', style: const TextStyle(fontSize: 12)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Chip(
                                    label: Text(
                                      c['status'] as String? ?? 'Active',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: (c['status'] == 'Active' || c['status'] == null) ? Colors.green[800] : Colors.orange[800],
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    backgroundColor: (c['status'] == 'Active' || c['status'] == null)
                                        ? Colors.green.withValues(alpha: 0.12)
                                        : Colors.orange.withValues(alpha: 0.12),
                                  ),
                                  if (!isOwner)
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                                      tooltip: 'Remove Collaborator',
                                      onPressed: () => _removeMember(c),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }),

                        // Section: Pending Invitations
                        if (_invitations.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Icon(Icons.mail_outline, size: 18, color: Colors.orange),
                              const SizedBox(width: 6),
                              Text(
                                'Pending Invitations (${_invitations.length})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.orange),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ..._invitations.map((inv) {
                            final inviteeEmail = inv['invitedUserEmail'] as String? ?? inv['email'] as String? ?? 'Invited Contact';
                            final invRole = (inv['role'] as String? ?? 'Member').toUpperCase();

                            return Card(
                              elevation: 1,
                              margin: const EdgeInsets.only(bottom: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.orange.withValues(alpha: 0.15),
                                  child: const Icon(Icons.hourglass_empty, color: Colors.orange, size: 18),
                                ),
                                title: Text(inviteeEmail, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                subtitle: Text('Invited as: $invRole', style: const TextStyle(fontSize: 12)),
                                trailing: TextButton(
                                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                                  onPressed: () async {
                                    if (inv['id'] != null) {
                                      await _pocketService.cancelPocketInvitation(inv['id']);
                                      await _loadMembers();
                                    }
                                  },
                                  child: const Text('Cancel'),
                                ),
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AllocationLegend extends StatelessWidget {
  final Color color;
  final String label;

  const _AllocationLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}