import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/expense_group.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/expense_group_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';

/// Screen displaying all Expense Groups (e.g. Vacation, Wedding, Renovation)
/// with budget progress, transaction counts, and group management.
class ExpenseGroupsScreen extends StatefulWidget {
  const ExpenseGroupsScreen({super.key});

  @override
  State<ExpenseGroupsScreen> createState() => _ExpenseGroupsScreenState();
}

class _ExpenseGroupsScreenState extends State<ExpenseGroupsScreen> {
  final ExpenseGroupService _groupService = ExpenseGroupService();
  final TransactionService _txService = TransactionService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      await _groupService.getGroups(forceReload: true);
      await _txService.initialize();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showCreateOrEditDialog([ExpenseGroup? existing]) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final descController = TextEditingController(text: existing?.description ?? '');
    final budgetController = TextEditingController(
      text: existing?.targetBudget != null ? existing!.targetBudget!.toStringAsFixed(0) : '',
    );

    int selectedColor = existing?.colorValue ?? 0xFF1976D2;
    int selectedIcon = existing?.iconCode ?? Icons.flight.codePoint;

    final colors = [
      0xFF1976D2, // Blue
      0xFF00897B, // Teal
      0xFF43A047, // Green
      0xFFFB8C00, // Orange
      0xFFE53935, // Red
      0xFF8E24AA, // Purple
      0xFF00ACC1, // Cyan
      0xFF5D4037, // Brown
    ];

    final icons = [
      Icons.flight,
      Icons.beach_access,
      Icons.celebration,
      Icons.home,
      Icons.shopping_bag,
      Icons.restaurant,
      Icons.directions_car,
      Icons.work,
    ];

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
                Text(
                  existing == null ? 'Create Expense Group' : 'Edit Expense Group',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  autofocus: existing == null,
                  decoration: InputDecoration(
                    labelText: 'Group Name (e.g. Bali Trip, Wedding)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: InputDecoration(
                    labelText: 'Description (optional)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: budgetController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Target Budget (optional)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Select Icon', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: icons.map((icon) {
                    final isSelected = selectedIcon == icon.codePoint;
                    return InkWell(
                      onTap: () => setSheetState(() => selectedIcon = icon.codePoint),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Color(selectedColor).withValues(alpha: 0.2)
                              : Colors.grey[100],
                          border: Border.all(
                            color: isSelected ? Color(selectedColor) : Colors.transparent,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: isSelected ? Color(selectedColor) : Colors.grey[700]),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text('Select Color', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  children: colors.map((colVal) {
                    final isSelected = selectedColor == colVal;
                    return GestureDetector(
                      onTap: () => setSheetState(() => selectedColor = colVal),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Color(colVal),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? Colors.black : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: isSelected ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () async {
                      final name = nameController.text.trim();
                      if (name.isEmpty) return;
                      final budget = double.tryParse(budgetController.text.trim());
                      Navigator.pop(ctx);

                      if (existing == null) {
                        await _groupService.createGroup(
                          name: name,
                          description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                          targetBudget: budget,
                          iconCode: selectedIcon,
                          colorValue: selectedColor,
                        );
                      } else {
                        await _groupService.updateGroup(
                          existing.copyWith(
                            name: name,
                            description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                            targetBudget: budget,
                            iconCode: selectedIcon,
                            colorValue: selectedColor,
                          ),
                        );
                      }
                      if (mounted) setState(() {});
                    },
                    child: Text(existing == null ? 'Create Group' : 'Save Changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteGroup(ExpenseGroup group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Group'),
        content: Text('Are you sure you want to delete "${group.name}"? Transactions will not be deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _groupService.deleteGroup(group.id);
      setState(() {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Group "${group.name}" deleted')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context);
    final symbol = theme.currencySymbol;
    final groups = _groupService.cachedGroups;
    final allTx = _txService.getAllTransactions();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Groups'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateOrEditDialog(),
        icon: const Icon(Icons.add),
        label: const Text('New Group'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : groups.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_special_outlined, size: 72, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text(
                        'No Expense Groups yet',
                        style: TextStyle(color: Colors.grey[600], fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          'Organize your expenses into dedicated budgets for trips, events, or renovation projects.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey[500], fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 90, left: 16, right: 16),
                  itemCount: groups.length,
                  itemBuilder: (ctx, i) {
                    final group = groups[i];
                    final spent = group.calculateSpent(allTx);
                    final progress = group.budgetProgress(allTx);
                    final isOver = group.targetBudget != null && spent > group.targetBudget!;

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 1,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _ExpenseGroupDetailScreen(groupId: group.id),
                            ),
                          );
                          if (mounted) setState(() {});
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: group.color.withValues(alpha: 0.15),
                                    foregroundColor: group.color,
                                    radius: 22,
                                    child: Icon(group.icon, size: 22),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          group.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        if (group.description != null && group.description!.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            group.description!,
                                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    icon: const Icon(Icons.more_vert, size: 20),
                                    onSelected: (action) {
                                      if (action == 'edit') {
                                        _showCreateOrEditDialog(group);
                                      } else if (action == 'delete') {
                                        _deleteGroup(group);
                                      }
                                    },
                                    itemBuilder: (ctx) => [
                                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete', style: TextStyle(color: Colors.red)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Spent: $symbol ${spent.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: isOver ? Colors.red : Colors.grey[800],
                                    ),
                                  ),
                                  if (group.targetBudget != null)
                                    Text(
                                      'Budget: $symbol ${group.targetBudget!.toStringAsFixed(0)}',
                                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                    )
                                  else
                                    Text(
                                      '${group.transactionIds.length} txs',
                                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                    ),
                                ],
                              ),
                              if (group.targetBudget != null) ...[
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: progress.clamp(0.0, 1.0),
                                    minHeight: 8,
                                    backgroundColor: Colors.grey[200],
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      isOver
                                          ? Colors.red
                                          : (progress > 0.8 ? Colors.orange : group.color),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

// ─── Group Detail & Transaction Assignment Screen ─────────────────────────

class _ExpenseGroupDetailScreen extends StatefulWidget {
  final String groupId;

  const _ExpenseGroupDetailScreen({required this.groupId});

  @override
  State<_ExpenseGroupDetailScreen> createState() => _ExpenseGroupDetailScreenState();
}

class _ExpenseGroupDetailScreenState extends State<_ExpenseGroupDetailScreen> {
  final ExpenseGroupService _groupService = ExpenseGroupService();
  final TransactionService _txService = TransactionService();

  ExpenseGroup? get _group =>
      _groupService.cachedGroups.where((g) => g.id == widget.groupId).firstOrNull;

  void _showAssignTransactionsDialog() {
    final group = _group;
    if (group == null) return;

    final allTx = _txService.getAllTransactions();
    final available = allTx.where((t) => !group.transactionIds.contains(t.id) && !t.isDeleted).toList();
    final selectedToAdd = <String>{};

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final theme = Provider.of<ThemeProvider>(context);
          final symbol = theme.currencySymbol;

          return AlertDialog(
            title: const Text('Assign Transactions'),
            content: SizedBox(
              width: double.maxFinite,
              height: 360,
              child: available.isEmpty
                  ? const Center(child: Text('No unassigned transactions available'))
                  : ListView.builder(
                      itemCount: available.length,
                      itemBuilder: (ctx, i) {
                        final tx = available[i];
                        final isChecked = selectedToAdd.contains(tx.id);

                        return CheckboxListTile(
                          value: isChecked,
                          title: Text(tx.title.isNotEmpty ? tx.title : tx.category),
                          subtitle: Text(DateFormat('d MMM yyyy').format(tx.date)),
                          secondary: Text(
                            '$symbol ${tx.amount.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: tx.type == TransactionType.income ? Colors.green : Colors.red,
                            ),
                          ),
                          onChanged: (val) {
                            setDialogState(() {
                              if (val == true) {
                                selectedToAdd.add(tx.id);
                              } else {
                                selectedToAdd.remove(tx.id);
                              }
                            });
                          },
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: selectedToAdd.isEmpty
                    ? null
                    : () async {
                        Navigator.pop(ctx);
                        for (final txId in selectedToAdd) {
                          await _groupService.assignTransaction(group.id, txId);
                        }
                        if (mounted) setState(() {});
                      },
                child: Text('Assign (${selectedToAdd.length})'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final group = _group;
    if (group == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Group Details')),
        body: const Center(child: Text('Group not found')),
      );
    }

    final theme = Provider.of<ThemeProvider>(context);
    final symbol = theme.currencySymbol;
    final allTx = _txService.getAllTransactions();
    final groupTx = group.getGroupTransactions(allTx);
    final spent = group.calculateSpent(allTx);
    final progress = group.budgetProgress(allTx);
    final isOver = group.targetBudget != null && spent > group.targetBudget!;

    return Scaffold(
      appBar: AppBar(
        title: Text(group.name),
        actions: [
          IconButton(
            tooltip: 'Assign Transactions',
            icon: const Icon(Icons.add_link),
            onPressed: _showAssignTransactionsDialog,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAssignTransactionsDialog,
        icon: const Icon(Icons.add),
        label: const Text('Assign Transaction'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 90),
        children: [
          // Header hero card
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  group.color,
                  group.color.withValues(alpha: 0.75),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: group.color.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                      foregroundColor: Colors.white,
                      child: Icon(group.icon),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        group.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ],
                ),
                if (group.description != null && group.description!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    group.description!,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13),
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  'Total Spent',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                ),
                Text(
                  '$symbol ${spent.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 26,
                  ),
                ),
                if (group.targetBudget != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Budget: $symbol ${group.targetBudget!.toStringAsFixed(0)}',
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                      Text(
                        '${(progress * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isOver ? Colors.redAccent : Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Assigned Transactions (${groupTx.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                TextButton(
                  onPressed: _showAssignTransactionsDialog,
                  child: const Text('+ Add'),
                ),
              ],
            ),
          ),

          if (groupTx.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.receipt_outlined, size: 48, color: Colors.grey[300]),
                    const SizedBox(height: 12),
                    Text(
                      'No transactions assigned to this group',
                      style: TextStyle(color: Colors.grey[500], fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else
            ...groupTx.map((tx) {
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ListTile(
                  title: Text(
                    tx.title.isNotEmpty ? tx.title : tx.category,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(DateFormat('d MMM yyyy').format(tx.date)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$symbol ${tx.amount.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: tx.type == TransactionType.income ? Colors.green : Colors.red,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                        tooltip: 'Remove from group',
                        onPressed: () async {
                          await _groupService.removeTransaction(group.id, tx.id);
                          if (mounted) setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
