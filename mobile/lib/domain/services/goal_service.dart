import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/datasources/local/local_goal_repository.dart';
import 'package:peggy/data/models/goal.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/supabase_database_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/local_workflow_memory.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';

class GoalService extends ChangeNotifier {
  static final GoalService _instance = GoalService._internal();

  final LocalGoalRepository _localRepo;
  final SupabaseDatabaseService _supabaseService;
  final PocketService _pocketService;
  final TransactionService _txService;

  final List<Goal> _goals = [];
  bool _isInitialized = false;
  String _currentUserId = 'default_user';

  factory GoalService({
    LocalGoalRepository? localRepo,
    SupabaseDatabaseService? supabaseService,
    PocketService? pocketService,
    TransactionService? txService,
  }) {
    if (localRepo != null || supabaseService != null || pocketService != null || txService != null) {
      return GoalService._custom(
        localRepo ?? LocalGoalRepository(),
        supabaseService ?? SupabaseDatabaseService(),
        pocketService ?? PocketService(),
        txService ?? TransactionService(),
      );
    }
    return _instance;
  }

  GoalService._internal()
      : _localRepo = LocalGoalRepository(),
        _supabaseService = SupabaseDatabaseService(),
        _pocketService = PocketService(),
        _txService = TransactionService();

  GoalService._custom(
    this._localRepo,
    this._supabaseService,
    this._pocketService,
    this._txService,
  );

  List<Goal> get goals => List.unmodifiable(_goals);

  bool get isInitialized => _isInitialized;

  /// Reads persisted goals for projections without creating starter sample goals.
  Future<List<Goal>> getStoredGoalsForProjection() async {
    final authenticatedUserId = _supabaseService.currentUserId;
    if (authenticatedUserId != null && authenticatedUserId.isNotEmpty) {
      _currentUserId = authenticatedUserId;
    }
    try {
      final localGoals = await _localRepo.getGoals(_currentUserId);
      if (localGoals.isNotEmpty) return localGoals;
    } catch (_) {}
    if (_supabaseService.isAuthenticated) {
      try {
        return (await _supabaseService.getGoals())
            .map((goal) => Goal.fromJson(goal))
            .toList();
      } catch (_) {}
    }
    return [];
  }

  void setUserId(String userId) {
    if (_currentUserId != userId) {
      _currentUserId = userId;
      _isInitialized = false;
    }
  }

  /// Initial load from local SQLite, starter items fallback, and best-effort Supabase sync.
  Future<void> initialize({String? userId}) async {
    if (userId != null && userId.isNotEmpty) {
      _currentUserId = userId;
    } else if (_supabaseService.currentUserId != null) {
      _currentUserId = _supabaseService.currentUserId!;
    }

    try {
      // 1. Load from local SQLite cache
      final localGoals = await _localRepo.getGoals(_currentUserId);
      _goals.clear();
      _goals.addAll(localGoals);

      // 2. If completely empty, insert default sample goals/wishlist items
      if (_goals.isEmpty) {
        final defaults = _getDefaultSampleGoals(_currentUserId);
        _goals.addAll(defaults);
        try {
          await _localRepo.saveAllGoals(defaults, _currentUserId);
        } catch (_) {}
      }

      _isInitialized = true;
      notifyListeners();

      // 3. Best-effort Supabase remote sync if authenticated
      if (_supabaseService.isAuthenticated) {
        _syncFromSupabase();
      }
    } catch (_) {
      // Fallback in-memory defaults
      if (_goals.isEmpty) {
        _goals.addAll(_getDefaultSampleGoals(_currentUserId));
      }
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<void> _syncFromSupabase() async {
    try {
      final remoteList = await _supabaseService.getGoals();
      if (remoteList.isNotEmpty) {
        final parsed = remoteList.map((e) => Goal.fromJson(e)).toList();
        _goals.clear();
        _goals.addAll(parsed);
        await _localRepo.saveAllGoals(parsed, _currentUserId);
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Add a new Wishlist item / Goal
  Future<Goal> createGoal({
    required String title,
    required double targetAmount,
    double initialAllocation = 0.0,
    String? productUrl,
    String? description,
    DateTime? targetDate,
    GoalPriority priority = GoalPriority.medium,
    String? pocketId,
    String currency = 'IDR',
    String category = 'general',
    String? notes,
    bool isShared = false,
    List<GoalMember>? members,
    List<GoalContribution>? contributions,
  }) async {
    final goalId = const Uuid().v4();
    GoalStatus initialStatus = GoalStatus.wishlist;
    if (initialAllocation > 0) {
      initialStatus = initialAllocation >= targetAmount ? GoalStatus.reached : GoalStatus.inProgress;
    }

    final initialMembers = members ?? (isShared
        ? [
            GoalMember(
              id: const Uuid().v4(),
              name: 'You (Owner)',
              role: 'owner',
              totalContributed: initialAllocation,
            ),
          ]
        : <GoalMember>[]);

    final initialContributions = contributions ?? (initialAllocation > 0
        ? [
            GoalContribution(
              id: const Uuid().v4(),
              goalId: goalId,
              userId: _currentUserId,
              userName: 'You',
              amount: initialAllocation,
              date: DateTime.now(),
              note: 'Initial deposit',
            ),
          ]
        : <GoalContribution>[]);

    final newGoal = Goal(
      id: goalId,
      userId: _currentUserId,
      title: title,
      targetAmount: targetAmount,
      allocatedAmount: initialAllocation,
      productUrl: productUrl,
      description: description,
      targetDate: targetDate,
      priority: priority,
      status: initialStatus,
      pocketId: pocketId,
      currency: currency,
      category: category,
      notes: notes,
      isShared: isShared,
      members: initialMembers,
      contributions: initialContributions,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _goals.insert(0, newGoal);
    notifyListeners();

    // 1. Save to local SQLite
    try {
      await _localRepo.saveGoal(newGoal, _currentUserId);
    } catch (_) {}

    // 2. Sync to Supabase
    try {
      if (_supabaseService.isAuthenticated) {
        await _supabaseService.createGoal(
          title: newGoal.title,
          targetAmount: newGoal.targetAmount,
          allocatedAmount: newGoal.allocatedAmount,
          productUrl: newGoal.productUrl,
          description: newGoal.description,
          targetDate: newGoal.targetDate,
          priority: newGoal.priority.name,
          status: newGoal.status.toDbString(),
          pocketId: newGoal.pocketId,
          currency: newGoal.currency,
          category: newGoal.category,
          notes: newGoal.notes,
        );
      }
    } catch (_) {}

    return newGoal;
  }

  /// Update an existing goal's details
  Future<void> updateGoal(Goal updated) async {
    final idx = _goals.indexWhere((g) => g.id == updated.id);
    if (idx < 0) return;

    final goalWithTimestamp = updated.copyWith(updatedAt: DateTime.now());
    _goals[idx] = goalWithTimestamp;
    notifyListeners();

    try {
      await _localRepo.saveGoal(goalWithTimestamp, _currentUserId);
    } catch (_) {}

    try {
      if (_supabaseService.isAuthenticated) {
        await _supabaseService.updateGoal(goalWithTimestamp.id, goalWithTimestamp.toJson());
      }
    } catch (_) {}
  }

  /// Virtually allocate funds from a Pocket into this Goal/Wishlist item.
  Future<void> allocateFunds({
    required String goalId,
    required double amount,
    String? pocketId,
  }) async {
    final learningScope = SupabaseAuthService().currentUserId;
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx < 0) throw Exception('Goal not found');
    if (amount <= 0) throw Exception('Allocation amount must be greater than zero');

    final current = _goals[idx];
    final effectivePocketId = pocketId ?? current.pocketId;

    // Validate pocket balance if pocket is selected
    if (effectivePocketId != null && effectivePocketId.isNotEmpty) {
      final pocket = _pocketService.getPocketById(effectivePocketId);
      if (pocket != null && amount > pocket.balance) {
        throw Exception('Insufficient funds in ${pocket.name} (Balance: ${pocket.formattedBalance})');
      }
    }

    final newAllocated = current.allocatedAmount + amount;
    GoalStatus newStatus = current.status;
    if (newAllocated >= current.targetAmount && current.targetAmount > 0) {
      newStatus = GoalStatus.reached;
    } else if (newAllocated > 0 && current.status == GoalStatus.wishlist) {
      newStatus = GoalStatus.inProgress;
    }

    // Add contribution record
    final contribution = GoalContribution(
      id: const Uuid().v4(),
      goalId: goalId,
      userId: _currentUserId,
      userName: 'You',
      amount: amount,
      date: DateTime.now(),
      sourcePocketName: effectivePocketId != null ? _pocketService.getPocketById(effectivePocketId)?.name : null,
      note: 'Virtual allocation',
    );

    final updatedContributions = List<GoalContribution>.from(current.contributions)..insert(0, contribution);

    final updated = current.copyWith(
      allocatedAmount: newAllocated,
      status: newStatus,
      pocketId: effectivePocketId,
      contributions: updatedContributions,
      updatedAt: DateTime.now(),
    );

    _goals[idx] = updated;
    notifyListeners();

    try {
      await _localRepo.saveGoal(updated, _currentUserId);
      if (SupabaseAuthService().currentUserId == learningScope &&
          (learningScope == null || learningScope == _currentUserId)) {
        try {
          final memory = LocalWorkflowMemory(userScope: learningScope);
          await memory.recordChoice(context: 'allocation_target',
              value: goalId, eventId: contribution.id);
          if (effectivePocketId != null) {
            await memory.recordChoice(context: 'goal_source:$goalId',
                value: effectivePocketId, eventId: '${contribution.id}:source');
          }
        } on Exception catch (error) {
          debugPrint('Allocation preference save failed: ${error.runtimeType}');
        }
      }
    } catch (_) {}

    try {
      if (_supabaseService.isAuthenticated) {
        await _supabaseService.updateGoal(updated.id, {
          'allocated_amount': updated.allocatedAmount,
          'status': updated.status.toDbString(),
          'pocket_id': updated.pocketId,
        });
      }
    } catch (_) {}
  }

  /// Add a deposit / contribution toward a collaborative or personal goal pocket.
  Future<GoalContribution> addContribution({
    required String goalId,
    required double amount,
    String? userName,
    String? pocketId,
    String? note,
  }) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx < 0) throw Exception('Goal not found');
    if (amount <= 0) throw Exception('Contribution amount must be greater than zero');

    final current = _goals[idx];
    final effectivePocketId = pocketId ?? current.pocketId;
    String? pocketName;

    // Validate pocket balance if pocket is selected
    if (effectivePocketId != null && effectivePocketId.isNotEmpty) {
      final pocket = _pocketService.getPocketById(effectivePocketId);
      if (pocket != null) {
        pocketName = pocket.name;
        if (amount > pocket.balance) {
          throw Exception('Insufficient funds in ${pocket.name} (Balance: ${pocket.formattedBalance})');
        }
      }
    }

    final contributorName = userName ?? 'You';
    final contribution = GoalContribution(
      id: const Uuid().v4(),
      goalId: goalId,
      userId: _currentUserId,
      userName: contributorName,
      amount: amount,
      date: DateTime.now(),
      sourcePocketName: pocketName,
      note: note,
    );

    final updatedContributions = List<GoalContribution>.from(current.contributions)..insert(0, contribution);
    final newAllocated = current.allocatedAmount + amount;

    // Update members list
    final updatedMembers = List<GoalMember>.from(current.members);
    final memberIdx = updatedMembers.indexWhere((m) => m.name.toLowerCase() == contributorName.toLowerCase());
    if (memberIdx != -1) {
      final existing = updatedMembers[memberIdx];
      updatedMembers[memberIdx] = GoalMember(
        id: existing.id,
        name: existing.name,
        email: existing.email,
        role: existing.role,
        totalContributed: existing.totalContributed + amount,
      );
    } else {
      updatedMembers.add(GoalMember(
        id: const Uuid().v4(),
        name: contributorName,
        role: updatedMembers.isEmpty ? 'owner' : 'contributor',
        totalContributed: amount,
      ));
    }

    GoalStatus newStatus = current.status;
    if (newAllocated >= current.targetAmount && current.targetAmount > 0) {
      newStatus = GoalStatus.reached;
    } else if (newAllocated > 0 && current.status == GoalStatus.wishlist) {
      newStatus = GoalStatus.inProgress;
    }

    final updated = current.copyWith(
      allocatedAmount: newAllocated,
      status: newStatus,
      pocketId: effectivePocketId,
      members: updatedMembers,
      contributions: updatedContributions,
      updatedAt: DateTime.now(),
    );

    _goals[idx] = updated;
    notifyListeners();

    try {
      await _localRepo.saveGoal(updated, _currentUserId);
    } catch (_) {}

    try {
      if (_supabaseService.isAuthenticated) {
        await _supabaseService.updateGoal(updated.id, {
          'allocated_amount': updated.allocatedAmount,
          'status': updated.status.toDbString(),
          'pocket_id': updated.pocketId,
        });
      }
    } catch (_) {}

    return contribution;
  }

  /// Toggle collaborative shared goal mode
  Future<void> toggleSharedGoal({
    required String goalId,
    required bool isShared,
    List<GoalMember>? members,
  }) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx < 0) throw Exception('Goal not found');

    final current = _goals[idx];
    List<GoalMember> updatedMembers = members ?? List.from(current.members);
    if (isShared && updatedMembers.isEmpty) {
      updatedMembers = [
        GoalMember(
          id: const Uuid().v4(),
          name: 'You (Owner)',
          role: 'owner',
          totalContributed: current.allocatedAmount,
        ),
      ];
    }

    final updated = current.copyWith(
      isShared: isShared,
      members: updatedMembers,
      updatedAt: DateTime.now(),
    );

    _goals[idx] = updated;
    notifyListeners();

    try {
      await _localRepo.saveGoal(updated, _currentUserId);
    } catch (_) {}
  }

  /// Invite a collaborator into a shared goal
  Future<void> inviteCollaborator({
    required String goalId,
    required String name,
    String? email,
    String role = 'contributor',
  }) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx < 0) throw Exception('Goal not found');

    final current = _goals[idx];
    final updatedMembers = List<GoalMember>.from(current.members);

    final alreadyExists = updatedMembers.any((m) => m.name.toLowerCase() == name.toLowerCase());
    if (!alreadyExists) {
      updatedMembers.add(GoalMember(
        id: const Uuid().v4(),
        name: name,
        email: email,
        role: role,
        totalContributed: 0.0,
      ));
    }

    final updated = current.copyWith(
      isShared: true,
      members: updatedMembers,
      updatedAt: DateTime.now(),
    );

    _goals[idx] = updated;
    notifyListeners();

    try {
      await _localRepo.saveGoal(updated, _currentUserId);
    } catch (_) {}
  }

  /// Release virtually allocated funds back to unallocated status.
  Future<void> releaseFunds({
    required String goalId,
    required double amount,
  }) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx < 0) throw Exception('Goal not found');
    if (amount <= 0) throw Exception('Release amount must be greater than zero');

    final current = _goals[idx];
    final newAllocated = (current.allocatedAmount - amount).clamp(0.0, double.infinity);

    GoalStatus newStatus = current.status;
    if (newAllocated == 0) {
      newStatus = GoalStatus.wishlist;
    } else if (newAllocated < current.targetAmount && current.status == GoalStatus.reached) {
      newStatus = GoalStatus.inProgress;
    }

    final updated = current.copyWith(
      allocatedAmount: newAllocated,
      status: newStatus,
      updatedAt: DateTime.now(),
    );

    _goals[idx] = updated;
    notifyListeners();

    try {
      await _localRepo.saveGoal(updated, _currentUserId);
    } catch (_) {}

    try {
      if (_supabaseService.isAuthenticated) {
        await _supabaseService.updateGoal(updated.id, {
          'allocated_amount': updated.allocatedAmount,
          'status': updated.status.toDbString(),
        });
      }
    } catch (_) {}
  }

  /// Mark goal as purchased.
  Future<void> markPurchased({
    required String goalId,
    bool createTransaction = true,
  }) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx < 0) throw Exception('Goal not found');

    final current = _goals[idx];
    final now = DateTime.now();

    final updated = current.copyWith(
      status: GoalStatus.purchased,
      purchasedAt: now,
      updatedAt: now,
    );

    _goals[idx] = updated;
    notifyListeners();

    try {
      await _localRepo.saveGoal(updated, _currentUserId);
    } catch (_) {}

    try {
      if (_supabaseService.isAuthenticated) {
        await _supabaseService.updateGoal(updated.id, {
          'status': 'purchased',
          'purchased_at': now.toIso8601String(),
        });
      }
    } catch (_) {}

    // Optionally create real transaction in Peggy ledger
    if (createTransaction && current.pocketId != null) {
      final pId = int.tryParse(current.pocketId!);
      final actualCost = current.allocatedAmount > 0 ? current.allocatedAmount : current.targetAmount;

      try {
        final tx = Transaction(
          id: const Uuid().v4(),
          title: 'Purchased: ${current.title}',
          amount: actualCost,
          type: TransactionType.expense,
          category: 'shopping',
          date: now,
          pocketId: pId,
          description: current.productUrl != null
              ? 'Wishlist item fulfilled. Link: ${current.productUrl}'
              : 'Wishlist item fulfilled.',
        );
        await _txService.addTransaction(tx);
        // Adjust physical balance in pocket
        await _pocketService.adjustBalance(current.pocketId!, -actualCost);
      } catch (_) {}
    }
  }

  /// Delete a goal
  Future<void> deleteGoal(String goalId) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx < 0) return;

    _goals.removeAt(idx);
    notifyListeners();

    try {
      await _localRepo.deleteGoal(goalId, _currentUserId);
    } catch (_) {}

    try {
      if (_supabaseService.isAuthenticated) {
        await _supabaseService.deleteGoal(goalId);
      }
    } catch (_) {}
  }

  // --- Aggregate & Filter Helpers ---

  List<Goal> getWishlistItems() =>
      _goals.where((g) => g.status == GoalStatus.wishlist).toList();

  List<Goal> getActiveGoals() =>
      _goals.where((g) => g.status == GoalStatus.inProgress || g.status == GoalStatus.reached).toList();

  List<Goal> getCompletedGoals() =>
      _goals.where((g) => g.status == GoalStatus.purchased).toList();

  List<Goal> getSharedGoals() =>
      _goals.where((g) => g.isShared).toList();

  double get totalWishlistValue =>
      _goals.where((g) => g.status != GoalStatus.purchased).fold(0.0, (s, g) => s + g.targetAmount);

  double get totalAllocatedValue =>
      _goals.where((g) => g.status != GoalStatus.purchased).fold(0.0, (s, g) => s + g.allocatedAmount);

  int get purchasedCount =>
      _goals.where((g) => g.status == GoalStatus.purchased).length;

  static List<Goal> _getDefaultSampleGoals(String userId) {
    final now = DateTime.now();
    return [
      Goal(
        id: 'sample-goal-1',
        userId: userId,
        title: 'Sony WH-1000XM5 Headphones',
        description: 'Noise-cancelling wireless headphones for focus work and travel.',
        targetAmount: 4500000.0,
        allocatedAmount: 1500000.0,
        productUrl: 'https://www.tokopedia.com/sony/wh-1000xm5-wireless-anc',
        priority: GoalPriority.high,
        status: GoalStatus.inProgress,
        currency: 'IDR',
        category: 'electronics',
        targetDate: now.add(const Duration(days: 45)),
        contributions: [
          GoalContribution(
            id: 'c-init-1',
            goalId: 'sample-goal-1',
            userId: userId,
            userName: 'You',
            amount: 1500000.0,
            date: now.subtract(const Duration(days: 10)),
            sourcePocketName: 'Bank BCA',
            note: 'Initial momentum deposit 🎧',
          ),
        ],
      ),
      Goal(
        id: 'sample-goal-2',
        userId: userId,
        title: 'Ergonomic Mechanical Keyboard',
        description: 'Split low-profile mechanical keyboard with wrist rest.',
        targetAmount: 1800000.0,
        allocatedAmount: 1800000.0,
        productUrl: 'https://shopee.co.id/product/keychron-q1-pro-wireless',
        priority: GoalPriority.medium,
        status: GoalStatus.reached,
        currency: 'IDR',
        category: 'electronics',
        targetDate: now.add(const Duration(days: 10)),
        contributions: [
          GoalContribution(
            id: 'c-init-2',
            goalId: 'sample-goal-2',
            userId: userId,
            userName: 'You',
            amount: 1800000.0,
            date: now.subtract(const Duration(days: 2)),
            sourcePocketName: 'GoPay',
            note: 'Full allocation completed! Ready to buy ✨',
          ),
        ],
      ),
      Goal(
        id: 'sample-goal-3',
        userId: userId,
        title: 'Japan Autumn Trip Fund',
        description: 'Flight tickets, JR rail pass, and accommodation in Kyoto/Tokyo.',
        targetAmount: 18000000.0,
        allocatedAmount: 6500000.0,
        productUrl: 'https://www.traveloka.com/flight/japan',
        priority: GoalPriority.urgent,
        status: GoalStatus.inProgress,
        currency: 'IDR',
        category: 'travel',
        targetDate: now.add(const Duration(days: 120)),
        isShared: true,
        members: [
          const GoalMember(
            id: 'm-1',
            name: 'You (Owner)',
            role: 'owner',
            totalContributed: 4000000.0,
          ),
          const GoalMember(
            id: 'm-2',
            name: 'Sarah (Partner)',
            email: 'sarah@example.com',
            role: 'contributor',
            totalContributed: 2500000.0,
          ),
        ],
        contributions: [
          GoalContribution(
            id: 'c-3a',
            goalId: 'sample-goal-3',
            userId: userId,
            userName: 'You',
            amount: 4000000.0,
            date: now.subtract(const Duration(days: 15)),
            sourcePocketName: 'BCA Main',
            note: 'Initial trip fund deposit 🍁',
          ),
          GoalContribution(
            id: 'c-3b',
            goalId: 'sample-goal-3',
            userId: 'sarah-id',
            userName: 'Sarah',
            amount: 2500000.0,
            date: now.subtract(const Duration(days: 4)),
            sourcePocketName: 'GoPay',
            note: 'Flight ticket portion ✈️',
          ),
        ],
      ),
      Goal(
        id: 'sample-goal-4',
        userId: userId,
        title: 'Kindle Paperwhite 16GB',
        description: 'Waterproof e-reader with warm light for evening reading.',
        targetAmount: 2200000.0,
        allocatedAmount: 0.0,
        productUrl: 'https://www.amazon.com/dp/B08KTZ8249',
        priority: GoalPriority.low,
        status: GoalStatus.wishlist,
        currency: 'IDR',
        category: 'hobby',
        targetDate: now.add(const Duration(days: 90)),
      ),
    ];
  }
}
