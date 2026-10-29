import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:peggy/domain/repositories/pocket_repository.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/domain/models/pocket_allocation_summary.dart';
import 'package:peggy/data/models/invite_candidate.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/orphan_reclaimer_service.dart';

class PocketService {
  static final PocketService _instance = PocketService._internal();
  final ApiDataService _api;
  final IPocketRepository _localRepo;
  final List<Pocket> _cached = [];
  final Map<String, List<Subpocket>> _subpocketCache = {};
  final Set<String> _illustrativeSubpocketDefaults = {};
  bool _usingIllustrativeDefaults = false;
  OrphanReclaimerService? _reclaimerService;

  bool get isUsingIllustrativeDefaults => _usingIllustrativeDefaults;

  bool isUsingIllustrativeSubpockets(String pocketId) =>
      _illustrativeSubpocketDefaults.contains(pocketId);

  void setReclaimerService(OrphanReclaimerService reclaimer) {
    _reclaimerService = reclaimer;
  }

  static const String _storageKey = 'local_cached_pockets_v1';
  static const String _subpocketsStorageKey = 'local_cached_subpockets_v1';
  static const String _illustrativePocketDefaultsKey = 'local_pockets_illustrative_v1';

  static final List<Pocket> _defaultPockets = [
    const Pocket(
      id: '1',
      name: 'Main Wallet',
      type: PocketType.cash,
      balance: 1500000.0,
      currency: 'IDR',
    ),
    const Pocket(
      id: '2',
      name: 'BCA Account',
      type: PocketType.bank,
      balance: 8500000.0,
      currency: 'IDR',
      institutionId: 'Bank Central Asia (BCA)',
    ),
    const Pocket(
      id: '3',
      name: 'GoPay',
      type: PocketType.ewallet,
      balance: 350000.0,
      currency: 'IDR',
      institutionId: 'GoPay',
    ),
  ];

  static final Map<String, List<Subpocket>> _defaultSubpockets = {
    '1': [
      const Subpocket(
        id: '101',
        pocketId: '1',
        name: 'Groceries & Dining',
        balance: 500000.0,
        targetAmount: 1000000.0,
        type: SubpocketType.spending,
      ),
      const Subpocket(
        id: '102',
        pocketId: '1',
        name: 'Bills & Utilities Reservation',
        balance: 450000.0,
        targetAmount: 450000.0,
        type: SubpocketType.bill,
      ),
      const Subpocket(
        id: '103',
        pocketId: '1',
        name: 'Bali Travel Goal',
        balance: 250000.0,
        targetAmount: 1500000.0,
        type: SubpocketType.goal,
      ),
    ],
  };

  factory PocketService({IPocketRepository? repository, ApiDataService? api}) {
    if (repository != null || api != null) {
      return PocketService._custom(
        repository ?? LocalPocketRepository(),
        api ?? ApiDataService(),
      );
    }
    return _instance;
  }

  PocketService._internal()
      : _api = ApiDataService(),
        _localRepo = LocalPocketRepository();

  PocketService._custom(this._localRepo, this._api);

  Future<void> initialize() => _load();
  Future<void> refresh() => _load();

  Future<void> _load() async {
    _cached.clear();
    _usingIllustrativeDefaults = false;
    try {
      final data = await _api.getPockets();
      if (data.isNotEmpty) {
        _cached
          ..clear()
          ..addAll(data.map((e) => Pocket.fromJson(e)));
        await _setIllustrativePocketDefaults(false);
        await _saveToLocalCache();
        try {
          await _localRepo.saveAllPockets(_cached, 'default_user');
        } catch (_) {}
        return;
      }
    } catch (_) {
      // Remote unavailable, fallback to local storage
    }

    // Try SQLite first
    try {
      final fromDb = await _localRepo.getPockets('default_user');
      if (fromDb.isNotEmpty) {
        _cached
          ..clear()
          ..addAll(fromDb);
        try {
          final prefs = await SharedPreferences.getInstance();
          _usingIllustrativeDefaults =
              prefs.getBool(_illustrativePocketDefaultsKey) ??
                  _matchesStarterPockets(fromDb);
          await prefs.setBool(
            _illustrativePocketDefaultsKey,
            _usingIllustrativeDefaults,
          );
        } catch (_) {}
        return;
      }
    } catch (_) {}

    await _loadFromLocalCache();
    if (_cached.isEmpty) {
      _cached.addAll(_defaultPockets);
      _usingIllustrativeDefaults = true;
      await _setIllustrativePocketDefaults(true);
      await _saveToLocalCache();
      try {
        await _localRepo.saveAllPockets(_cached, 'default_user');
      } catch (_) {}
    }
  }

  Future<void> _saveToLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _cached.map((p) => p.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(list));
      await prefs.setBool(_illustrativePocketDefaultsKey, _usingIllustrativeDefaults);
    } catch (_) {}
  }

  Future<void> _setIllustrativePocketDefaults(bool value) async {
    _usingIllustrativeDefaults = value;
    try {
      await (await SharedPreferences.getInstance())
          .setBool(_illustrativePocketDefaultsKey, value);
    } catch (_) {}
  }

  bool _matchesStarterPockets(List<Pocket> pockets) {
    if (pockets.length != _defaultPockets.length) return false;
    return _defaultPockets.every((starter) => pockets.any((pocket) =>
        pocket.id == starter.id &&
        pocket.name == starter.name &&
        pocket.balance == starter.balance &&
        pocket.currency == starter.currency));
  }

  Future<void> _loadFromLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        _cached
          ..clear()
          ..addAll(decoded.map((e) => Pocket.fromJson(e as Map<String, dynamic>)));
        _usingIllustrativeDefaults =
          prefs.getBool(_illustrativePocketDefaultsKey) ??
            _matchesStarterPockets(_cached);
      }
    } catch (_) {}
  }

  List<Pocket> getAll() => List.unmodifiable(_cached);

  Pocket? getPocketById(String id) {
    try {
      return _cached.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  double getTotalBalance() => _cached.fold(0.0, (s, p) => s + p.balance);

  /// Adjusts the balance of a specific pocket by [delta] (positive for credit, negative for debit).
  /// Updates local memory cache, SharedPreferences, SQLite, and best-effort remote API.
  Future<Pocket?> adjustBalance(String pocketId, double delta) async {
    final idx = _cached.indexWhere((p) => p.id == pocketId);
    if (idx < 0) return null;

    final current = _cached[idx];
    final updated = current.copyWith(
      balance: current.balance + delta,
    );
    _cached[idx] = updated;

    await _saveToLocalCache();
    try {
      await _localRepo.saveAllPockets([updated], 'default_user');
    } catch (_) {}

    try {
      await _api.updatePocket(pocketId, {'balance': updated.balance});
    } catch (_) {}

    return updated;
  }

  Future<Pocket> createPocket({
    required String name,
    required PocketType type,
    String currency = 'IDR',
    double initialBalance = 0.0,
    String? institutionId,
    List<PocketInviteeInput>? invitees,
  }) async {
    Map<String, dynamic> data;
    try {
      if (invitees != null && invitees.isNotEmpty) {
        data = await _api.createSharedPocket(
          name: name,
          type: type.name,
          currency: currency,
          invitees: invitees.map((e) => e.toJson()).toList(),
        );
      } else {
        data = await _api.createPocket(
          name: name,
          type: type.name,
          currency: currency,
        );
      }
    } catch (_) {
      // Offline fallback: Generate local entity
      data = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': name,
        'type': type.name,
        'balance': initialBalance,
        'currency': currency,
        if (institutionId != null) 'institution_id': institutionId,
      };
    }

    final pocket = Pocket.fromJson(data).copyWith(
      balance: initialBalance > 0 ? initialBalance : null,
      institutionId: institutionId,
    );
    _cached.add(pocket);
    await _saveToLocalCache();
    try {
      await _localRepo.saveAllPockets([pocket], 'default_user');
    } catch (_) {}
    return pocket;
  }

  Future<void> updatePocket(Pocket pocket) async {
    try {
      await _api.updatePocket(pocket.id, {
        'name': pocket.name,
        'type': pocket.type.name,
        'currency': pocket.currency,
        'balance': pocket.balance,
      });
    } catch (_) {}

    final idx = _cached.indexWhere((p) => p.id == pocket.id);
    if (idx >= 0) {
      _cached[idx] = pocket;
    } else {
      _cached.add(pocket);
    }
    await _saveToLocalCache();
    try {
      await _localRepo.saveAllPockets([pocket], 'default_user');
    } catch (_) {}
  }

  Future<void> deletePocket(String id) async {
    try {
      await _api.deletePocket(id);
    } catch (_) {}

    _cached.removeWhere((p) => p.id == id);
    _subpocketCache.remove(id);
    await _saveToLocalCache();
    try {
      await _localRepo.deletePocket(id, 'default_user');
    } catch (_) {}

    // Auto-reclaim orphaned envelopes and sweep stranded cash
    try {
      final reclaimer = _reclaimerService ??
          OrphanReclaimerService(
            pocketRepo: _localRepo,
            pocketService: this,
          );
      await reclaimer.autoReclaimOnPocketDeleted(id);
    } catch (_) {}
  }

  Future<void> transferBetweenPockets({
    required String fromPocketId,
    required String toPocketId,
    required double amount,
    String? notes,
  }) async {
    final fromIdx = _cached.indexWhere((p) => p.id == fromPocketId);
    final toIdx = _cached.indexWhere((p) => p.id == toPocketId);

    if (fromIdx == -1 || toIdx == -1) {
      throw ArgumentError('One or both selected pockets do not exist');
    }
    if (fromPocketId == toPocketId) {
      throw ArgumentError('Source and destination pockets must be different');
    }
    if (amount <= 0) {
      throw ArgumentError('Transfer amount must be greater than zero');
    }

    final fromPocket = _cached[fromIdx];
    final toPocket = _cached[toIdx];

    if (fromPocket.balance < amount) {
      throw ArgumentError('Insufficient balance in source pocket');
    }

    // 1. Record transactions (which automatically and atomically adjust pocket balances)
    final txService = TransactionService();
    final now = DateTime.now();
    final note = (notes != null && notes.trim().isNotEmpty) ? notes.trim() : null;

    // Outgoing transfer (expense from source pocket)
    await txService.addTransaction(
      Transaction(
        id: '',
        title: 'Transfer to ${toPocket.name}',
        amount: amount,
        type: TransactionType.expense,
        category: 'transfer',
        date: now,
        pocketId: int.tryParse(fromPocket.id),
        description: note != null ? '$note (To: ${toPocket.name})' : 'Transfer to ${toPocket.name}',
        institution: fromPocket.institutionId,
      ),
    );

    // Incoming transfer (income to destination pocket)
    await txService.addTransaction(
      Transaction(
        id: '',
        title: 'Transfer from ${fromPocket.name}',
        amount: amount,
        type: TransactionType.income,
        category: 'transfer',
        date: now,
        pocketId: int.tryParse(toPocket.id),
        description: note != null ? '$note (From: ${fromPocket.name})' : 'Transfer from ${fromPocket.name}',
        institution: toPocket.institutionId,
      ),
    );
  }

  // ========================================================
  // SUBPOCKET ENVELOPES & ALLOCATIONS
  // ========================================================

  List<Subpocket> getAllSubpocketsCached(String pocketId) {
    if (_subpocketCache.containsKey(pocketId) && _subpocketCache[pocketId]!.isNotEmpty) {
      return List.unmodifiable(_subpocketCache[pocketId]!);
    }
    return _defaultSubpockets[pocketId] ?? [];
  }

  Future<List<Subpocket>> getSubpockets(String pocketId) async {
    // 1. Try remote API
    try {
      final remoteData = await _api.getSubpockets(pocketId);
      if (remoteData.isNotEmpty) {
        final list = remoteData.map((e) => Subpocket.fromJson(e)).toList();
        _illustrativeSubpocketDefaults.remove(pocketId);
        _subpocketCache[pocketId] = list;
        await _saveSubpocketsToLocalCache(pocketId);
        try {
          await _localRepo.saveAllSubpockets(list, pocketId);
        } catch (_) {}
        return list;
      }
    } catch (_) {}

    // 2. Try in-memory cache
    if (_subpocketCache.containsKey(pocketId) && _subpocketCache[pocketId]!.isNotEmpty) {
      return List.unmodifiable(_subpocketCache[pocketId]!);
    }

    // 3. Try SQLite local repo
    try {
      final fromDb = await _localRepo.getSubpockets(pocketId);
      if (fromDb.isNotEmpty) {
        _illustrativeSubpocketDefaults.remove(pocketId);
        _subpocketCache[pocketId] = fromDb;
        return fromDb;
      }
    } catch (_) {}

    // 4. Try SharedPreferences
    await _loadSubpocketsFromLocalCache(pocketId);
    if (_subpocketCache.containsKey(pocketId) && _subpocketCache[pocketId]!.isNotEmpty) {
      return List.unmodifiable(_subpocketCache[pocketId]!);
    }

    // 5. Default starter envelopes if any
    final defaults = _defaultSubpockets[pocketId] ?? [];
    if (defaults.isNotEmpty) _illustrativeSubpocketDefaults.add(pocketId);
    _subpocketCache[pocketId] = List.from(defaults);
    await _saveSubpocketsToLocalCache(pocketId);
    return List.unmodifiable(_subpocketCache[pocketId]!);
  }

  Future<void> _saveSubpocketsToLocalCache(String pocketId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = (_subpocketCache[pocketId] ?? []).map((s) => s.toJson()).toList();
      await prefs.setString('${_subpocketsStorageKey}_$pocketId', jsonEncode(list));
    } catch (_) {}
  }

  Future<void> _loadSubpocketsFromLocalCache(String pocketId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('${_subpocketsStorageKey}_$pocketId');
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        _subpocketCache[pocketId] = decoded.map((e) => Subpocket.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
  }

  Future<Subpocket> createSubpocket({
    required String pocketId,
    required String name,
    double targetAmount = 0.0,
    double initialBalance = 0.0,
    SubpocketType type = SubpocketType.spending,
  }) async {
    final pocket = getPocketById(pocketId);
    if (pocket != null && initialBalance > 0) {
      final list = _subpocketCache[pocketId] ?? [];
      final currentAllocated = list.fold(0.0, (s, sub) => s + sub.balance);
      final unallocated = pocket.balance - currentAllocated;
      if (initialBalance > unallocated) {
        throw ArgumentError('Insufficient unallocated balance in pocket for initial allocation');
      }
    }

    Map<String, dynamic> data;
    try {
      data = await _api.createSubpocket(
        pocketId: pocketId,
        name: name,
        targetAmount: targetAmount,
        balance: initialBalance,
      );
    } catch (_) {
      data = {
        'id': 'sub_${DateTime.now().millisecondsSinceEpoch}',
        'pocket_id': pocketId,
        'name': name,
        'balance': initialBalance,
        'target_amount': targetAmount,
        'type': type.name,
      };
    }

    final created = Subpocket.fromJson(data).copyWith(type: type);
    _subpocketCache.putIfAbsent(pocketId, () => []);
    _subpocketCache[pocketId]!.add(created);
    await _saveSubpocketsToLocalCache(pocketId);
    try {
      await _localRepo.saveSubpocket(created);
    } catch (_) {}
    return created;
  }

  Future<void> updateSubpocket(Subpocket subpocket) async {
    try {
      await _api.updateSubpocket(subpocket.id, subpocket.toJson());
    } catch (_) {}

    final list = _subpocketCache[subpocket.pocketId];
    if (list != null) {
      final idx = list.indexWhere((s) => s.id == subpocket.id);
      if (idx >= 0) {
        list[idx] = subpocket;
      } else {
        list.add(subpocket);
      }
      await _saveSubpocketsToLocalCache(subpocket.pocketId);
    }
    try {
      await _localRepo.updateSubpocket(subpocket);
    } catch (_) {}
  }

  Future<void> deleteSubpocket(String subpocketId, String pocketId) async {
    try {
      await _api.deleteSubpocket(subpocketId);
    } catch (_) {}

    final list = _subpocketCache[pocketId];
    if (list != null) {
      list.removeWhere((s) => s.id == subpocketId);
      await _saveSubpocketsToLocalCache(pocketId);
    }
    try {
      await _localRepo.deleteSubpocket(subpocketId);
    } catch (_) {}
  }

  /// Allocate funds to a Subpocket envelope or reservation.
  ///
  /// Assigning money to food, travel, savings, goals, or bills assigns
  /// money from unallocated cash WITHOUT altering the physical account balance.
  /// The pocket still holds its full actual balance (e.g. at the bank).
  Future<void> allocateFunds({
    required String pocketId,
    required String subpocketId,
    required double amount,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Allocation amount must be greater than zero');
    }

    final pocket = getPocketById(pocketId);
    if (pocket == null) {
      throw ArgumentError('Master pocket not found');
    }

    final list = _subpocketCache[pocketId] ?? [];
    final subIdx = list.indexWhere((s) => s.id == subpocketId);
    if (subIdx < 0) {
      throw ArgumentError('Subpocket not found');
    }

    // Verify unallocated balance in master pocket
    final currentAllocated = list.fold(0.0, (s, sub) => s + sub.balance);
    final unallocated = pocket.balance - currentAllocated;
    if (amount > unallocated) {
      throw ArgumentError(
        'Insufficient unallocated balance (Available unallocated: ${pocket.currencySymbol} ${unallocated.toStringAsFixed(0)})',
      );
    }

    // 1. Update subpocket envelope balance
    final targetSub = list[subIdx];
    final updatedSub = targetSub.copyWith(balance: targetSub.balance + amount);
    list[subIdx] = updatedSub;
    await _saveSubpocketsToLocalCache(pocketId);
    try {
      await _localRepo.updateSubpocket(updatedSub);
    } catch (_) {}

    // Master pocket actual balance at bank remains intact!

    // 2. Call remote backend API (best-effort)
    try {
      await _api.allocateToSubpocket(subpocketId, amount);
    } catch (_) {}
  }

  /// Deallocate funds from a Subpocket envelope back to the unallocated pool.
  ///
  /// Releasing money from an envelope returns it to unallocated money
  /// without changing the actual physical account balance at the bank.
  Future<void> deallocateFunds({
    required String pocketId,
    required String subpocketId,
    required double amount,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Deallocation amount must be greater than zero');
    }

    final pocket = getPocketById(pocketId);
    if (pocket == null) {
      throw ArgumentError('Master pocket not found');
    }

    final list = _subpocketCache[pocketId] ?? [];
    final subIdx = list.indexWhere((s) => s.id == subpocketId);
    if (subIdx < 0) {
      throw ArgumentError('Subpocket not found');
    }

    final targetSub = list[subIdx];
    if (targetSub.balance < amount) {
      throw ArgumentError(
        'Cannot release more than current envelope balance (${targetSub.formattedBalance(pocket.currencySymbol)})',
      );
    }

    // 1. Update subpocket envelope balance
    final updatedSub = targetSub.copyWith(balance: targetSub.balance - amount);
    list[subIdx] = updatedSub;
    await _saveSubpocketsToLocalCache(pocketId);
    try {
      await _localRepo.updateSubpocket(updatedSub);
    } catch (_) {}

    // Master pocket actual balance at bank remains intact!

    // 2. Call remote backend API (best-effort)
    try {
      await _api.deallocateFromSubpocket(subpocketId, amount);
    } catch (_) {}
  }

  /// Compute live Allocation Summary for a Pocket distinguishing actual balance,
  /// unallocated money, reserved bills, and available-to-spend estimates.
  PocketAllocationSummary getAllocationSummary(Pocket pocket) {
    final subpockets = getAllSubpocketsCached(pocket.id);
    return PocketAllocationSummary.calculate(
      actualBalance: pocket.balance,
      subpockets: subpockets,
    );
  }

  /// Auto-distribute unallocated money:
  /// Prioritizes fulfilling bill reservations up to target, then goals up to target.
  Future<int> autoDistributeToBillsAndGoals(String pocketId) async {
    final pocket = getPocketById(pocketId);
    if (pocket == null) return 0;

    final list = List<Subpocket>.from(await getSubpockets(pocketId));
    final currentAllocated = list.fold(0.0, (s, sub) => s + sub.balance);
    double unallocated = pocket.balance - currentAllocated;
    if (unallocated <= 0) return 0;

    int fundedCount = 0;

    // 1. Prioritize bill reservations first
    for (int i = 0; i < list.length; i++) {
      final s = list[i];
      if (s.isReservation && s.targetAmount > s.balance && unallocated > 0) {
        final needed = s.targetAmount - s.balance;
        final toAllocate = needed <= unallocated ? needed : unallocated;
        final updated = s.copyWith(balance: s.balance + toAllocate);
        list[i] = updated;
        unallocated -= toAllocate;
        fundedCount++;
        await updateSubpocket(updated);
      }
    }

    // 2. Fund goals if unallocated money remains
    for (int i = 0; i < list.length; i++) {
      final s = list[i];
      if (s.isSavingsOrGoal && s.targetAmount > s.balance && unallocated > 0) {
        final needed = s.targetAmount - s.balance;
        final toAllocate = needed <= unallocated ? needed : unallocated;
        final updated = s.copyWith(balance: s.balance + toAllocate);
        list[i] = updated;
        unallocated -= toAllocate;
        fundedCount++;
        await updateSubpocket(updated);
      }
    }

    return fundedCount;
  }

  // ========================================================
  // POCKET COLLABORATION & INVITATIONS
  // ========================================================

  Future<List<Map<String, dynamic>>> getPocketMembers(dynamic pocketId) async {
    try {
      final members = await _api.getPocketUsers(pocketId);
      if (members.isNotEmpty) return members;
    } catch (_) {}
    return [
      {'id': 1, 'userId': 1, 'email': 'you@peggy.app', 'role': 'Owner', 'status': 'Active'},
    ];
  }

  Future<List<Map<String, dynamic>>> getPocketInvitations(dynamic pocketId) async {
    try {
      return await _api.getPocketInvitations(pocketId);
    } catch (_) {
      return [];
    }
  }

  Future<void> inviteCollaborators(dynamic pocketId, List<Map<String, dynamic>> invitees) async {
    await _api.sendPocketInvitations(pocketId, invitees);
  }

  Future<void> removePocketMember(dynamic memberId) async {
    await _api.removePocketUser(memberId);
  }

  Future<void> cancelPocketInvitation(dynamic invitationId) async {
    await _api.cancelPocketInvitation(invitationId);
  }
}
