import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/invite_candidate.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/shared_wallet.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

/// Domain service responsible for managing multi-user Shared Wallets,
/// member contributions, approval workflows, joint spending limits,
/// and collaborative activity audit streams.
class SharedWalletService {
  static final SharedWalletService _instance = SharedWalletService._internal();

  final PocketService _pocketService;
  final TransactionService _txService;
  final ApiDataService _api;
  final FlutterSecureStorage _storage;

  static const String _storageKey = 'shared_wallets_cache_v2';

  final List<SharedWallet> _cachedWallets = [];
  bool _initialized = false;

  factory SharedWalletService({
    PocketService? pocketService,
    TransactionService? txService,
    ApiDataService? api,
    FlutterSecureStorage? storage,
  }) {
    if (pocketService != null || txService != null || api != null || storage != null) {
      return SharedWalletService._custom(
        pocketService ?? PocketService(),
        txService ?? TransactionService(),
        api ?? ApiDataService(),
        storage ?? const FlutterSecureStorage(),
      );
    }
    return _instance;
  }

  SharedWalletService._internal()
      : _pocketService = PocketService(),
        _txService = TransactionService(),
        _api = ApiDataService(),
        _storage = const FlutterSecureStorage();

  SharedWalletService._custom(this._pocketService, this._txService, this._api, this._storage);

  /// Default starter shared wallets for demo and instant offline preview
  static final List<SharedWallet> defaultStarterWallets = [
    SharedWallet(
      id: 'shared_wallet_household',
      name: 'Household & Groceries Pool',
      type: PocketType.bank,
      balance: 4500000.0,
      currency: 'IDR',
      institutionId: 'Bank Central Asia (BCA)',
      myRole: 'Owner',
      monthlySpendingLimit: 6000000.0,
      currentMonthSpent: 2450000.0,
      approvalRule: const SharedWalletApprovalRule(
        requiresApproval: true,
        thresholdAmount: 1000000.0,
        minApprovers: 1,
      ),
      members: [
        SharedWalletMember(
          id: 'mem_1',
          userId: 1,
          displayName: 'You (Alex)',
          email: 'alex@peggy.app',
          role: 'Owner',
          status: 'Active',
          totalContributed: 3500000.0,
          totalSpent: 1250000.0,
          joinedAt: DateTime(2026, 1, 1),
        ),
        SharedWalletMember(
          id: 'mem_2',
          userId: 2,
          displayName: 'Sarah Jenkins',
          email: 'sarah.j@gmail.com',
          role: 'Admin',
          status: 'Active',
          totalContributed: 2500000.0,
          totalSpent: 1200000.0,
          joinedAt: DateTime(2026, 1, 5),
        ),
        SharedWalletMember(
          id: 'mem_3',
          userId: 3,
          displayName: 'David Tan',
          email: 'david.tan@outlook.com',
          role: 'Member',
          status: 'Active',
          totalContributed: 1500000.0,
          totalSpent: 0.0,
          joinedAt: DateTime(2026, 2, 10),
        ),
      ],
      recentActivities: [
        SharedWalletActivityItem(
          id: 'act_1',
          pocketId: 'shared_wallet_household',
          memberName: 'Sarah Jenkins',
          type: 'expense',
          description: 'Weekly Supermarket Run',
          amount: 620000.0,
          timestamp: DateTime.now().subtract(const Duration(hours: 4)),
        ),
        SharedWalletActivityItem(
          id: 'act_2',
          pocketId: 'shared_wallet_household',
          memberName: 'You (Alex)',
          type: 'deposit',
          description: 'Monthly Household Contribution',
          amount: 2000000.0,
          timestamp: DateTime.now().subtract(const Duration(days: 2)),
        ),
        SharedWalletActivityItem(
          id: 'act_3',
          pocketId: 'shared_wallet_household',
          memberName: 'David Tan',
          type: 'member_joined',
          description: 'Joined the Shared Wallet as Member',
          timestamp: DateTime.now().subtract(const Duration(days: 5)),
        ),
      ],
    ),
    SharedWallet(
      id: 'shared_wallet_trip',
      name: 'Bali Trip 2026',
      type: PocketType.ewallet,
      balance: 3200000.0,
      currency: 'IDR',
      institutionId: 'GoPay',
      myRole: 'Admin',
      monthlySpendingLimit: 8000000.0,
      currentMonthSpent: 1800000.0,
      approvalRule: const SharedWalletApprovalRule(
        requiresApproval: false,
        thresholdAmount: 1500000.0,
        minApprovers: 1,
      ),
      members: [
        SharedWalletMember(
          id: 'mem_1',
          userId: 1,
          displayName: 'You (Alex)',
          email: 'alex@peggy.app',
          role: 'Admin',
          status: 'Active',
          totalContributed: 2000000.0,
          totalSpent: 800000.0,
          joinedAt: DateTime(2026, 3, 1),
        ),
        SharedWalletMember(
          id: 'mem_4',
          userId: 4,
          displayName: 'Budi Santoso',
          email: 'budi.s@yahoo.com',
          role: 'Owner',
          status: 'Active',
          totalContributed: 2500000.0,
          totalSpent: 1000000.0,
          joinedAt: DateTime(2026, 3, 1),
        ),
        SharedWalletMember(
          id: 'mem_5',
          userId: 5,
          displayName: 'Jessica Wong',
          email: 'jess.wong@gmail.com',
          role: 'Member',
          status: 'Pending',
          totalContributed: 0.0,
          totalSpent: 0.0,
          joinedAt: DateTime(2026, 3, 5),
        ),
      ],
      recentActivities: [
        SharedWalletActivityItem(
          id: 'act_4',
          pocketId: 'shared_wallet_trip',
          memberName: 'Budi Santoso',
          type: 'expense',
          description: 'Villa Downpayment Deposit',
          amount: 1000000.0,
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ],
    ),
  ];

  /// Initialize and load cached wallets
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final raw = await _storage.read(key: _storageKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        _cachedWallets
          ..clear()
          ..addAll(decoded.map((e) => SharedWallet.fromJson(e as Map<String, dynamic>)));
      }
    } catch (_) {}

    if (_cachedWallets.isEmpty) {
      _cachedWallets.addAll(defaultStarterWallets);
      await _persist();
    }

    _initialized = true;
  }

  /// Get list of all shared wallets
  Future<List<SharedWallet>> getSharedWallets({bool forceRefresh = false}) async {
    if (!_initialized || forceRefresh) {
      await initialize();
    }
    return List.unmodifiable(_cachedWallets);
  }

  /// Get details for a single shared wallet
  Future<SharedWallet?> getSharedWalletById(String id) async {
    if (!_initialized) await initialize();
    try {
      return _cachedWallets.firstWhere((w) => w.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Create a new shared wallet
  Future<SharedWallet> createSharedWallet({
    required String name,
    required PocketType type,
    required double initialBalance,
    String? institutionId,
    String currency = 'IDR',
    List<InviteCandidate>? invitees,
    double monthlyLimit = 0.0,
    SharedWalletApprovalRule? approvalRule,
  }) async {
    if (!_initialized) await initialize();

    final walletId = 'shared_${DateTime.now().millisecondsSinceEpoch}';

    final List<SharedWalletMember> membersList = [
      SharedWalletMember(
        id: 'mem_owner_${DateTime.now().millisecondsSinceEpoch}',
        userId: 1,
        displayName: 'You (Owner)',
        email: 'you@peggy.app',
        role: 'Owner',
        status: 'Active',
        totalContributed: initialBalance,
        joinedAt: DateTime.now(),
      ),
    ];

    if (invitees != null) {
      for (final inv in invitees) {
        membersList.add(
          SharedWalletMember(
            id: 'mem_${inv.userId}_${DateTime.now().millisecondsSinceEpoch}',
            userId: inv.userId,
            displayName: inv.displayName,
            email: inv.email ?? inv.userCode,
            role: inv.selectedRole.isNotEmpty
                ? (inv.selectedRole[0].toUpperCase() + inv.selectedRole.substring(1))
                : 'Member',
            status: 'Pending',
            joinedAt: DateTime.now(),
            avatarUrl: inv.avatarUrl,
          ),
        );
      }
    }

    final newWallet = SharedWallet(
      id: walletId,
      name: name,
      type: type,
      balance: initialBalance,
      currency: currency,
      institutionId: institutionId,
      myRole: 'Owner',
      monthlySpendingLimit: monthlyLimit,
      currentMonthSpent: 0.0,
      approvalRule: approvalRule ?? const SharedWalletApprovalRule(),
      members: membersList,
      recentActivities: [
        SharedWalletActivityItem(
          id: 'act_init_${DateTime.now().millisecondsSinceEpoch}',
          pocketId: walletId,
          memberName: 'You',
          type: 'deposit',
          description: 'Wallet created with initial balance',
          amount: initialBalance,
          timestamp: DateTime.now(),
        ),
      ],
    );

    _cachedWallets.insert(0, newWallet);
    await _persist();

    // Sync top-level pocket representation to PocketService
    try {
      await _pocketService.createPocket(
        name: name,
        type: type,
        initialBalance: initialBalance,
        currency: currency,
        institutionId: institutionId,
        invitees: invitees
            ?.map((c) => PocketInviteeInput(userId: c.userId, role: c.selectedRole))
            .toList(),
      );
    } catch (_) {}

    return newWallet;
  }

  /// Deposit funds / record member contribution
  Future<void> recordContribution({
    required String walletId,
    required double amount,
    String? note,
  }) async {
    if (!_initialized) await initialize();
    final index = _cachedWallets.indexWhere((w) => w.id == walletId);
    if (index == -1) return;

    final wallet = _cachedWallets[index];
    final updatedBalance = wallet.balance + amount;

    // Update owner/current user contribution
    final updatedMembers = wallet.members.map((m) {
      if (m.role == 'Owner' || m.id.contains('owner') || m.displayName.contains('You')) {
        return m.copyWith(totalContributed: m.totalContributed + amount);
      }
      return m;
    }).toList();

    final activity = SharedWalletActivityItem(
      id: 'act_${DateTime.now().millisecondsSinceEpoch}',
      pocketId: walletId,
      memberName: 'You',
      type: 'deposit',
      description: note != null && note.isNotEmpty ? note : 'Contribution deposit',
      amount: amount,
      timestamp: DateTime.now(),
    );

    final updated = wallet.copyWith(
      balance: updatedBalance,
      members: updatedMembers,
      recentActivities: [activity, ...wallet.recentActivities],
    );

    _cachedWallets[index] = updated;
    await _persist();
  }

  /// Record a collaborative expense outflow from this shared wallet
  Future<void> recordSharedExpense({
    required String walletId,
    required double amount,
    required String title,
    String memberName = 'You',
  }) async {
    if (!_initialized) await initialize();
    final index = _cachedWallets.indexWhere((w) => w.id == walletId);
    if (index == -1) return;

    final wallet = _cachedWallets[index];
    final updatedBalance = wallet.balance - amount;
    final updatedMonthSpent = wallet.currentMonthSpent + amount;

    final updatedMembers = wallet.members.map((m) {
      if (m.displayName.contains(memberName) || (memberName == 'You' && (m.role == 'Owner' || m.displayName.contains('You')))) {
        return m.copyWith(totalSpent: m.totalSpent + amount);
      }
      return m;
    }).toList();

    final activity = SharedWalletActivityItem(
      id: 'act_${DateTime.now().millisecondsSinceEpoch}',
      pocketId: walletId,
      memberName: memberName,
      type: 'expense',
      description: title,
      amount: amount,
      timestamp: DateTime.now(),
    );

    final updated = wallet.copyWith(
      balance: updatedBalance,
      currentMonthSpent: updatedMonthSpent,
      members: updatedMembers,
      recentActivities: [activity, ...wallet.recentActivities],
    );

    _cachedWallets[index] = updated;
    await _persist();
  }

  /// Update monthly joint spending limit
  Future<void> updateSpendingLimit({
    required String walletId,
    required double limit,
  }) async {
    if (!_initialized) await initialize();
    final index = _cachedWallets.indexWhere((w) => w.id == walletId);
    if (index == -1) return;

    final wallet = _cachedWallets[index];
    final activity = SharedWalletActivityItem(
      id: 'act_${DateTime.now().millisecondsSinceEpoch}',
      pocketId: walletId,
      memberName: 'You',
      type: 'rule_updated',
      description: 'Monthly spending cap updated to Rp ${limit.toStringAsFixed(0)}',
      timestamp: DateTime.now(),
    );

    final updated = wallet.copyWith(
      monthlySpendingLimit: limit,
      recentActivities: [activity, ...wallet.recentActivities],
    );

    _cachedWallets[index] = updated;
    await _persist();
  }

  /// Update transaction approval constraints
  Future<void> updateApprovalRule({
    required String walletId,
    required SharedWalletApprovalRule rule,
  }) async {
    if (!_initialized) await initialize();
    final index = _cachedWallets.indexWhere((w) => w.id == walletId);
    if (index == -1) return;

    final wallet = _cachedWallets[index];
    final activity = SharedWalletActivityItem(
      id: 'act_${DateTime.now().millisecondsSinceEpoch}',
      pocketId: walletId,
      memberName: 'You',
      type: 'rule_updated',
      description: rule.requiresApproval
          ? 'Large transaction approval enabled (> Rp ${rule.thresholdAmount.toStringAsFixed(0)})'
          : 'Transaction approval requirement disabled',
      timestamp: DateTime.now(),
    );

    final updated = wallet.copyWith(
      approvalRule: rule,
      recentActivities: [activity, ...wallet.recentActivities],
    );

    _cachedWallets[index] = updated;
    await _persist();
  }

  /// Invite new member
  Future<void> addMember({
    required String walletId,
    required InviteCandidate candidate,
    String role = 'Member',
  }) async {
    if (!_initialized) await initialize();
    final index = _cachedWallets.indexWhere((w) => w.id == walletId);
    if (index == -1) return;

    final wallet = _cachedWallets[index];
    final newMember = SharedWalletMember(
      id: 'mem_${candidate.userId}_${DateTime.now().millisecondsSinceEpoch}',
      userId: candidate.userId,
      displayName: candidate.displayName,
      email: candidate.email ?? candidate.userCode,
      role: role,
      status: 'Pending',
      joinedAt: DateTime.now(),
      avatarUrl: candidate.avatarUrl,
    );

    final activity = SharedWalletActivityItem(
      id: 'act_${DateTime.now().millisecondsSinceEpoch}',
      pocketId: walletId,
      memberName: 'You',
      type: 'member_joined',
      description: 'Invited ${candidate.displayName} as $role',
      timestamp: DateTime.now(),
    );

    final updated = wallet.copyWith(
      members: [...wallet.members, newMember],
      recentActivities: [activity, ...wallet.recentActivities],
    );

    _cachedWallets[index] = updated;
    await _persist();
  }

  /// Remove member from wallet
  Future<void> removeMember({
    required String walletId,
    required String memberId,
  }) async {
    if (!_initialized) await initialize();
    final index = _cachedWallets.indexWhere((w) => w.id == walletId);
    if (index == -1) return;

    final wallet = _cachedWallets[index];
    final removed = wallet.members.firstWhere((m) => m.id == memberId, orElse: () => wallet.members.first);

    final updatedMembers = wallet.members.where((m) => m.id != memberId).toList();

    final activity = SharedWalletActivityItem(
      id: 'act_${DateTime.now().millisecondsSinceEpoch}',
      pocketId: walletId,
      memberName: 'You',
      type: 'member_joined',
      description: 'Removed ${removed.displayName} from shared wallet',
      timestamp: DateTime.now(),
    );

    final updated = wallet.copyWith(
      members: updatedMembers,
      recentActivities: [activity, ...wallet.recentActivities],
    );

    _cachedWallets[index] = updated;
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final list = _cachedWallets.map((w) => w.toJson()).toList();
      await _storage.write(key: _storageKey, value: jsonEncode(list));
    } catch (_) {}
  }
}
