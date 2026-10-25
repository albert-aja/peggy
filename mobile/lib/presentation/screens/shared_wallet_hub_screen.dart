import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/invite_candidate.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/shared_wallet.dart';
import 'package:peggy/domain/services/shared_wallet_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/widgets/institution_badge.dart';
import 'package:peggy/presentation/widgets/invite_picker_bottom_sheet.dart';
import 'package:peggy/presentation/widgets/collaborator_presence_bar.dart';
import 'package:peggy/presentation/screens/realtime_playground_screen.dart';
import 'package:peggy/presentation/screens/bill_splitter_screen.dart';

class SharedWalletHubScreen extends StatefulWidget {
  final SharedWalletService? service;

  const SharedWalletHubScreen({super.key, this.service});

  @override
  State<SharedWalletHubScreen> createState() => _SharedWalletHubScreenState();
}

class _SharedWalletHubScreenState extends State<SharedWalletHubScreen>
    with SingleTickerProviderStateMixin {
  late final SharedWalletService _service;
  late TabController _tabController;

  List<SharedWallet> _wallets = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? SharedWalletService();
    _tabController = TabController(length: 3, vsync: this);
    _loadWallets();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadWallets() async {
    setState(() => _isLoading = true);
    try {
      final list = await _service.getSharedWallets();
      if (mounted) {
        setState(() {
          _wallets = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatMoney(double val, String symbol) {
    final formatter = NumberFormat('#,###', 'id_ID');
    return '$symbol ${formatter.format(val)}';
  }

  double get _totalSharedBalance =>
      _wallets.fold(0.0, (sum, w) => sum + w.balance);

  int get _totalCollaborators {
    final Set<String> uniqueEmails = {};
    for (final w in _wallets) {
      for (final m in w.members) {
        uniqueEmails.add(m.email);
      }
    }
    return uniqueEmails.length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context);
    final symbol = theme.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Shared Wallets', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(
              'Multi-user funds, spending limits & approval workflows',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bolt_rounded),
            tooltip: 'Real-Time Presence',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RealtimePlaygroundScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _loadWallets,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Wallets', icon: Icon(Icons.account_balance_wallet_outlined, size: 18)),
            Tab(text: 'Settlements', icon: Icon(Icons.pie_chart_outline, size: 18)),
            Tab(text: 'Activity Stream', icon: Icon(Icons.bolt, size: 18)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Shared Wallets List
                _buildWalletsTab(symbol, isDark),

                // Tab 2: Settlement & Member Balances
                _buildSettlementsTab(symbol, isDark),

                // Tab 3: Unified Activity Stream
                _buildActivityTab(symbol, isDark),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateWalletDialog(symbol),
        icon: const Icon(Icons.group_add_outlined),
        label: const Text('New Shared Wallet'),
        backgroundColor: Colors.purple.shade700,
        foregroundColor: Colors.white,
      ),
    );
  }

  // ─── TAB 1: Shared Wallets List ─────────────────────────────────────────────

  Widget _buildWalletsTab(String symbol, bool isDark) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        // Hero Overview Banner
        _buildHeroBanner(symbol, isDark),

        const SizedBox(height: 12),
        CollaboratorPresenceBar(
          pocketId: _wallets.isNotEmpty ? _wallets.first.id : 'shared_hub',
          onPlaygroundTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RealtimePlaygroundScreen()),
            );
          },
        ),

        const SizedBox(height: 16),
        const Text(
          'Active Shared Pools',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),

        if (_wallets.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.folder_shared_outlined, size: 48, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  const Text('No shared wallets yet', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    'Create a pool to manage household expenses or trip budgets together.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ),
          )
        else
          ..._wallets.map((wallet) => _buildWalletCard(wallet, symbol, isDark)),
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
              ? [const Color(0xFF2E1065), const Color(0xFF1E1B4B)]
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
              const Text(
                'Total Pooled Funds',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_wallets.length} Shared Pools',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _formatMoney(_totalSharedBalance, symbol),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildHeroSubStat('Active Pools', '${_wallets.length}'),
                Container(width: 1, height: 26, color: Colors.white24),
                _buildHeroSubStat('Collaborators', '$_totalCollaborators members'),
                Container(width: 1, height: 26, color: Colors.white24),
                _buildHeroSubStat(
                  'Approval Protected',
                  '${_wallets.where((w) => w.approvalRule.requiresApproval).length} pools',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSubStat(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildWalletCard(SharedWallet wallet, String symbol, bool isDark) {
    final progress = wallet.spendingLimitProgress;
    final isOver = wallet.isOverSpendingLimit;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Title, Institution, and Role Badge
            Row(
              children: [
                if (wallet.institutionId != null) ...[
                  InstitutionBadge(institutionName: wallet.institutionId!, size: 22),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    wallet.name,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    wallet.myRole.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Balance
            Text(
              _formatMoney(wallet.balance, symbol),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // Joint Spending Limit Progress (if configured)
            if (wallet.hasSpendingLimit) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Monthly Limit: ${_formatMoney(wallet.monthlySpendingLimit, symbol)}',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  Text(
                    '${_formatMoney(wallet.currentMonthSpent, symbol)} spent (${(progress * 100).toStringAsFixed(0)}%)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isOver ? Colors.red : Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isOver ? Colors.red : (progress > 0.8 ? Colors.orange : Colors.purple),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Members Avatars Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    ...wallet.members.take(4).map((m) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.purple.shade100,
                          child: Text(
                            m.displayName.isNotEmpty ? m.displayName[0].toUpperCase() : '?',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.purple.shade800,
                            ),
                          ),
                        ),
                      );
                    }),
                    if (wallet.members.length > 4)
                      Text(
                        '+${wallet.members.length - 4}',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                  ],
                ),
                if (wallet.approvalRule.requiresApproval)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shield_outlined, size: 12, color: Colors.amber),
                        SizedBox(width: 4),
                        Text('Approval Rule', style: TextStyle(fontSize: 10, color: Colors.amber, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
              ],
            ),
            const Divider(height: 24),

            // Actions row: Contribute, Expense, Manage
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Deposit'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _showDepositDialog(wallet, symbol),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.receipt_outlined, size: 16),
                    label: const Text('Expense'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _showExpenseDialog(wallet, symbol),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.settings_outlined, size: 20),
                  tooltip: 'Manage Wallet & Rules',
                  onPressed: () => _showManageWalletSheet(wallet, symbol),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── TAB 2: Member Balances & Settlements ───────────────────────────────────

  Widget _buildSettlementsTab(String symbol, bool isDark) {
    if (_wallets.isEmpty) {
      return const Center(child: Text('No active shared wallets.'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        // Multi-Payer Bill Splitter & Dynamic QRIS Entry Banner
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF4C1D95), const Color(0xFF2E1065)]
                  : [const Color(0xFF8B5CF6), const Color(0xFF6D28D9)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.shade900.withOpacity(0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.qr_code_2, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bill Splitter & QRIS 2.0',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Split group dining with 11% PPN & 5% service, generating dynamic QRIS.',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.purple.shade900,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BillSplitterScreen()),
                  );
                },
                child: const Text('Open', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
        ),
        const Text(
          'Member Contributions & Outflow Fair Share',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Track who contributed to the pool vs who spent, ensuring fair balances.',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 16),
        ..._wallets.map((wallet) {
          return Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 16),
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
                        wallet.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      Text(
                        'Pool: ${_formatMoney(wallet.balance, symbol)}',
                        style: const TextStyle(fontSize: 12, color: Colors.purple, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  ...wallet.members.map((member) {
                    final net = member.netBalance;
                    final isPositive = net >= 0;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.grey.shade200,
                            child: Text(
                              member.displayName.isNotEmpty ? member.displayName[0] : '?',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(member.displayName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                Text(
                                  'In: ${_formatMoney(member.totalContributed, symbol)}  •  Out: ${_formatMoney(member.totalSpent, symbol)}',
                                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: (isPositive ? Colors.green : Colors.orange).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${isPositive ? '+' : ''}${_formatMoney(net, symbol)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isPositive ? Colors.green.shade700 : Colors.orange.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ─── TAB 3: Unified Activity Stream ─────────────────────────────────────────

  Widget _buildActivityTab(String symbol, bool isDark) {
    final List<SharedWalletActivityItem> allActivities = [];
    for (final w in _wallets) {
      allActivities.addAll(w.recentActivities);
    }
    allActivities.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    if (allActivities.isEmpty) {
      return const Center(child: Text('No collaborative activities recorded yet.'));
    }

    final timeFormatter = DateFormat('MMM d, h:mm a');

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      itemCount: allActivities.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final act = allActivities[index];
        final isDeposit = act.type == 'deposit';
        final isExpense = act.type == 'expense';

        IconData icon = Icons.info_outline;
        Color iconColor = Colors.blue;
        if (isDeposit) {
          icon = Icons.arrow_downward_rounded;
          iconColor = Colors.green;
        } else if (isExpense) {
          icon = Icons.arrow_upward_rounded;
          iconColor = Colors.redAccent;
        } else if (act.type == 'member_joined') {
          icon = Icons.person_add_alt_1;
          iconColor = Colors.purple;
        }

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          leading: CircleAvatar(
            backgroundColor: iconColor.withOpacity(0.12),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          title: Text(act.description, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          subtitle: Text(
            '${act.memberName} • ${timeFormatter.format(act.timestamp)}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
          ),
          trailing: act.amount != null
              ? Text(
                  '${isDeposit ? '+' : (isExpense ? '-' : '')}${_formatMoney(act.amount!, symbol)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: isDeposit ? Colors.green : (isExpense ? Colors.redAccent : null),
                  ),
                )
              : null,
        );
      },
    );
  }

  // ─── Dialogs & Sheets ───────────────────────────────────────────────────────

  void _showDepositDialog(SharedWallet wallet, String symbol) {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Deposit to ${wallet.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Contribution Amount',
                prefixText: '$symbol ',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'e.g. Monthly Grocery Share',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''));
              if (amt != null && amt > 0) {
                await _service.recordContribution(
                  walletId: wallet.id,
                  amount: amt,
                  note: noteCtrl.text.trim(),
                );
                Navigator.pop(ctx);
                _loadWallets();
              }
            },
            child: const Text('Deposit'),
          ),
        ],
      ),
    );
  }

  void _showExpenseDialog(SharedWallet wallet, String symbol) {
    final amountCtrl = TextEditingController();
    final titleCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Record Expense from ${wallet.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Expense Description',
                hintText: 'e.g. Supermarket or Dinner',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: '$symbol ',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final title = titleCtrl.text.trim();
              final amt = double.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''));
              if (title.isNotEmpty && amt != null && amt > 0) {
                await _service.recordSharedExpense(
                  walletId: wallet.id,
                  amount: amt,
                  title: title,
                );
                Navigator.pop(ctx);
                _loadWallets();
              }
            },
            child: const Text('Record'),
          ),
        ],
      ),
    );
  }

  void _showCreateWalletDialog(String symbol) {
    final nameCtrl = TextEditingController();
    final balanceCtrl = TextEditingController(text: '1000000');
    final limitCtrl = TextEditingController(text: '5000000');
    PocketType selectedType = PocketType.bank;
    String institution = 'Bank Central Asia (BCA)';
    bool requiresApproval = false;
    List<InviteCandidate> selectedInvitees = [];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Create Shared Wallet'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Wallet Name *',
                    hintText: 'e.g. Family Fund or Flatmates',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: balanceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Initial Balance',
                    prefixText: '$symbol ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: limitCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Monthly Spending Cap',
                    prefixText: '$symbol ',
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Require Transaction Approvals', style: TextStyle(fontSize: 13)),
                  subtitle: const Text('Transactions > Rp 1M need approval', style: TextStyle(fontSize: 11)),
                  value: requiresApproval,
                  onChanged: (val) => setDialogState(() => requiresApproval = val),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Invitees (${selectedInvitees.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    TextButton.icon(
                      icon: const Icon(Icons.person_add_alt_1, size: 16),
                      label: const Text('Pick Friends'),
                      onPressed: () async {
                        final picked = await InvitePickerBottomSheet.show(
                          context,
                          initialSelected: selectedInvitees,
                        );
                        if (picked != null) {
                          setDialogState(() => selectedInvitees = picked);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final initialBal = double.tryParse(balanceCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0.0;
                final limit = double.tryParse(limitCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0.0;

                if (name.isNotEmpty) {
                  await _service.createSharedWallet(
                    name: name,
                    type: selectedType,
                    initialBalance: initialBal,
                    institutionId: institution,
                    monthlyLimit: limit,
                    approvalRule: SharedWalletApprovalRule(
                      requiresApproval: requiresApproval,
                      thresholdAmount: 1000000.0,
                    ),
                    invitees: selectedInvitees,
                  );
                  Navigator.pop(ctx);
                  _loadWallets();
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showManageWalletSheet(SharedWallet wallet, String symbol) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Manage: ${wallet.name}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.shield_outlined, color: Colors.purple),
                    title: const Text('Transaction Approval Rules', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      wallet.approvalRule.requiresApproval
                          ? 'Enabled for transactions > ${_formatMoney(wallet.approvalRule.thresholdAmount, symbol)}'
                          : 'Disabled (All members can spend up to limit)',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: Switch(
                      value: wallet.approvalRule.requiresApproval,
                      onChanged: (val) async {
                        final updatedRule = SharedWalletApprovalRule(
                          requiresApproval: val,
                          thresholdAmount: wallet.approvalRule.thresholdAmount,
                          minApprovers: wallet.approvalRule.minApprovers,
                        );
                        await _service.updateApprovalRule(walletId: wallet.id, rule: updatedRule);
                        final reloaded = await _service.getSharedWalletById(wallet.id);
                        if (reloaded != null) {
                          setSheetState(() => wallet = reloaded);
                          _loadWallets();
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Collaborators', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: wallet.members.length,
                      itemBuilder: (ctx, i) {
                        final member = wallet.members[i];
                        final isMe = member.displayName.contains('You');
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: Colors.purple.shade100,
                            child: Text(
                              member.displayName.isNotEmpty ? member.displayName[0] : '?',
                              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purple.shade800),
                            ),
                          ),
                          title: Text(member.displayName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          subtitle: Text('${member.role} • ${member.status}', style: const TextStyle(fontSize: 11)),
                          trailing: !isMe
                              ? IconButton(
                                  icon: const Icon(Icons.person_remove_outlined, size: 18, color: Colors.grey),
                                  onPressed: () async {
                                    await _service.removeMember(walletId: wallet.id, memberId: member.id);
                                    final reloaded = await _service.getSharedWalletById(wallet.id);
                                    if (reloaded != null) {
                                      setSheetState(() => wallet = reloaded);
                                      _loadWallets();
                                    }
                                  },
                                )
                              : null,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
