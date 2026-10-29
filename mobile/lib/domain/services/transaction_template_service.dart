import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_template.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

/// Service managing reusable fast transaction presets and 1-tap logging.
/// Provides reactive updates via [ChangeNotifier] for Dashboard and Add Transaction screens.
class TransactionTemplateService extends ChangeNotifier {
  static final TransactionTemplateService _instance =
      TransactionTemplateService._internal();

  factory TransactionTemplateService() => _instance;

  TransactionTemplateService._internal();

  final AppDatabase _dbHelper = AppDatabase();
  final List<TransactionTemplate> _templates = [];
  bool _isInitialized = false;
  String? _lastLoadedUserId;

  bool get isInitialized => _isInitialized;
  List<TransactionTemplate> get templates => List.unmodifiable(_templates);

  /// Templates sorted for quick launch: pinned first, then by frequency, then sort order
  List<TransactionTemplate> get activeTemplates {
    final list = List<TransactionTemplate>.from(_templates);
    list.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      if (a.sortOrder != b.sortOrder) {
        return a.sortOrder.compareTo(b.sortOrder);
      }
      if (a.useCount != b.useCount) {
        return b.useCount.compareTo(a.useCount);
      }
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  String _resolveUserId(String? customUserId) {
    if (customUserId != null && customUserId.isNotEmpty) {
      return customUserId;
    }
    try {
      final current = SupabaseAuthService().currentUserId;
      if (current != null && current.isNotEmpty) {
        return current;
      }
    } catch (_) {}
    return 'local_user';
  }

  /// Initialize template cache from SQLite and pre-seed defaults if empty
  Future<void> initialize({String? userId, bool forceRefresh = false}) async {
    final targetUserId = _resolveUserId(userId);
    if (_isInitialized && !forceRefresh && _lastLoadedUserId == targetUserId) {
      return;
    }

    _lastLoadedUserId = targetUserId;
    await _loadFromDb(targetUserId);

    if (_templates.isEmpty) {
      await seedDefaultTemplatesIfEmpty(userId: targetUserId);
      await _loadFromDb(targetUserId);
    }

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _loadFromDb(String userId) async {
    try {
      final db = await _dbHelper.database;
      final results = await db.query(
        'local_transaction_templates',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'is_pinned DESC, sort_order ASC, use_count DESC',
      );

      _templates.clear();
      for (final row in results) {
        _templates.add(TransactionTemplate.fromMap(row));
      }
    } catch (e) {
      debugPrint('[TransactionTemplateService] Error loading templates: $e');
    }
  }

  /// Create a new transaction template
  Future<TransactionTemplate> createTemplate(TransactionTemplate template) async {
    final targetUserId = _resolveUserId(template.userId);
    final resolvedTemplate = template.copyWith(
      id: template.id.isNotEmpty ? template.id : const Uuid().v4(),
      userId: targetUserId,
      sortOrder: template.sortOrder != 0 ? template.sortOrder : _templates.length,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      final db = await _dbHelper.database;
      await db.insert('local_transaction_templates', resolvedTemplate.toMap());
      _templates.add(resolvedTemplate);
      notifyListeners();
    } catch (e) {
      debugPrint('[TransactionTemplateService] Error creating template: $e');
    }

    return resolvedTemplate;
  }

  /// Update an existing template
  Future<TransactionTemplate> updateTemplate(TransactionTemplate template) async {
    final updated = template.copyWith(updatedAt: DateTime.now());
    try {
      final db = await _dbHelper.database;
      await db.update(
        'local_transaction_templates',
        updated.toMap(),
        where: 'id = ? AND user_id = ?',
        whereArgs: [updated.id, updated.userId],
      );

      final index = _templates.indexWhere((t) => t.id == updated.id);
      if (index != -1) {
        _templates[index] = updated;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[TransactionTemplateService] Error updating template: $e');
    }
    return updated;
  }

  /// Delete a template by ID
  Future<void> deleteTemplate(String id) async {
    try {
      final db = await _dbHelper.database;
      await db.delete(
        'local_transaction_templates',
        where: 'id = ?',
        whereArgs: [id],
      );

      _templates.removeWhere((t) => t.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('[TransactionTemplateService] Error deleting template: $e');
    }
  }

  /// Toggle pin status for a template
  Future<void> togglePin(String id) async {
    final index = _templates.indexWhere((t) => t.id == id);
    if (index == -1) return;

    final current = _templates[index];
    final updated = current.copyWith(
      isPinned: !current.isPinned,
      updatedAt: DateTime.now(),
    );

    await updateTemplate(updated);
  }

  /// Reorder templates
  Future<void> reorderTemplates(int oldIndex, int newIndex) async {
    if (oldIndex < 0 ||
        oldIndex >= _templates.length ||
        newIndex < 0 ||
        newIndex >= _templates.length ||
        oldIndex == newIndex) {
      return;
    }

    final item = _templates.removeAt(oldIndex);
    _templates.insert(newIndex, item);

    try {
      final db = await _dbHelper.database;
      final batch = db.batch();
      for (int i = 0; i < _templates.length; i++) {
        final t = _templates[i].copyWith(sortOrder: i);
        _templates[i] = t;
        batch.update(
          'local_transaction_templates',
          {'sort_order': i, 'updated_at': DateTime.now().toUtc().toIso8601String()},
          where: 'id = ?',
          whereArgs: [t.id],
        );
      }
      await batch.commit(noResult: true);
      notifyListeners();
    } catch (e) {
      debugPrint('[TransactionTemplateService] Error reordering templates: $e');
    }
  }

  /// Record usage of a template and increment its frequency counter
  Future<void> recordTemplateUse(String id) async {
    final index = _templates.indexWhere((t) => t.id == id);
    if (index == -1) return;

    final current = _templates[index];
    final now = DateTime.now();
    final updated = current.copyWith(
      useCount: current.useCount + 1,
      lastUsedAt: now,
      updatedAt: now,
    );

    try {
      final db = await _dbHelper.database;
      await db.update(
        'local_transaction_templates',
        {
          'use_count': updated.useCount,
          'last_used_at': now.toUtc().toIso8601String(),
          'updated_at': now.toUtc().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      _templates[index] = updated;
      notifyListeners();
    } catch (e) {
      debugPrint('[TransactionTemplateService] Error recording template use: $e');
    }
  }

  /// 1-Tap execution of a template: creates and persists a new transaction,
  /// increments usage counter, and returns the committed Transaction.
  Future<Transaction> executeTemplate(
    TransactionTemplate template, {
    int? pocketId,
    DateTime? date,
    TransactionService? customTxService,
  }) async {
    final txService = customTxService ?? TransactionService();
    final targetUserId = _resolveUserId(template.userId);

    final tx = template.toTransaction(
      date: date ?? DateTime.now(),
      customUserId: targetUserId,
      fallbackPocketId: pocketId,
    );

    await txService.addTransaction(tx);
    await recordTemplateUse(template.id);

    return tx;
  }

  /// Seed default popular Indonesian everyday transaction presets
  Future<void> seedDefaultTemplatesIfEmpty({
    String? userId,
    bool force = false,
  }) async {
    final targetUserId = _resolveUserId(userId);
    if (!force && _templates.isNotEmpty) return;

    final defaults = [
      TransactionTemplate(
        id: const Uuid().v4(),
        userId: targetUserId,
        title: 'Daily Kopi Kenangan',
        amount: 22000.0,
        type: TransactionType.expense,
        category: 'food',
        tags: ['coffee', 'daily'],
        icon: 'coffee',
        colorValue: 0xFF8D6E63, // warm coffee brown
        isPinned: true,
        sortOrder: 0,
        description: 'Kopi Kenangan Mantan Regular',
      ),
      TransactionTemplate(
        id: const Uuid().v4(),
        userId: targetUserId,
        title: 'MRT Commute',
        amount: 14000.0,
        type: TransactionType.expense,
        category: 'transport',
        tags: ['commute', 'transport'],
        icon: 'train',
        colorValue: 0xFF0288D1, // transit blue
        isPinned: true,
        sortOrder: 1,
        description: 'MRT Jakarta Dukuh Atas - Lebak Bulus',
      ),
      TransactionTemplate(
        id: const Uuid().v4(),
        userId: targetUserId,
        title: 'Weekly Futsal',
        amount: 45000.0,
        type: TransactionType.expense,
        category: 'entertainment',
        tags: ['sports', 'weekly'],
        icon: 'sports',
        colorValue: 0xFF43A047, // green turf
        isPinned: true,
        sortOrder: 2,
        description: 'Patungan Sewa Lapangan Futsal Mingguan',
      ),
      TransactionTemplate(
        id: const Uuid().v4(),
        userId: targetUserId,
        title: 'Makan Siang Warteg',
        amount: 25000.0,
        type: TransactionType.expense,
        category: 'food',
        tags: ['lunch'],
        icon: 'restaurant',
        colorValue: 0xFFFFB300, // warm amber
        isPinned: false,
        sortOrder: 3,
        description: 'Nasi, ayam goreng, sayur & es teh',
      ),
      TransactionTemplate(
        id: const Uuid().v4(),
        userId: targetUserId,
        title: 'Bensin Pertalite',
        amount: 35000.0,
        type: TransactionType.expense,
        category: 'transport',
        tags: ['fuel'],
        icon: 'local_gas_station',
        colorValue: 0xFFE53935, // red fuel
        isPinned: false,
        sortOrder: 4,
        description: 'Isi Pertalite Motor SPBU Pertamina',
      ),
    ];

    try {
      final db = await _dbHelper.database;
      final batch = db.batch();
      for (final t in defaults) {
        batch.insert('local_transaction_templates', t.toMap());
      }
      await batch.commit(noResult: true);
    } catch (e) {
      debugPrint('[TransactionTemplateService] Error seeding defaults: $e');
    }
  }

  /// Reset templates to original initial defaults
  Future<void> resetToDefaults({String? userId}) async {
    final targetUserId = _resolveUserId(userId);
    try {
      final db = await _dbHelper.database;
      await db.delete(
        'local_transaction_templates',
        where: 'user_id = ?',
        whereArgs: [targetUserId],
      );
      _templates.clear();
      await seedDefaultTemplatesIfEmpty(userId: targetUserId, force: true);
      await _loadFromDb(targetUserId);
      notifyListeners();
    } catch (e) {
      debugPrint('[TransactionTemplateService] Error resetting templates: $e');
    }
  }
}
