import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Supabase Database Service for all PostgreSQL operations
/// Replaces Firestore with Supabase PostgreSQL database
class SupabaseDatabaseService {
  static final SupabaseDatabaseService _instance =
      SupabaseDatabaseService._internal();

  SupabaseClient? _supabaseInstance;

  factory SupabaseDatabaseService() {
    return _instance;
  }

  SupabaseDatabaseService._internal();

  SupabaseClient get _supabase {
    if (_supabaseInstance != null) return _supabaseInstance!;
    try {
      _supabaseInstance = Supabase.instance.client;
      return _supabaseInstance!;
    } catch (_) {
      throw Exception('Supabase is not initialized');
    }
  }

  String? get currentUserId {
    try {
      return _supabase.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  bool get isAuthenticated {
    try {
      return currentUserId != null;
    } catch (_) {
      return false;
    }
  }

  // ============ USER OPERATIONS ============

  /// Create user profile in public.users table
  Future<void> createUserProfile({
    required String userId,
    required String email,
    required String displayName,
    String? photoUrl,
  }) async {
    try {
      await _supabase.from('users').insert({
        'id': userId,
        'email': email,
        'display_name': displayName,
        'photo_url': photoUrl,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw 'Failed to create user profile: $e';
    }
  }

  /// Get user profile
  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .eq('id', userId)
          .single();
      return response;
    } catch (e) {
      return null;
    }
  }

  /// Update user profile
  Future<void> updateUserProfile({
    required String userId,
    String? displayName,
    String? photoUrl,
  }) async {
    if (!isAuthenticated) throw Exception('User not authenticated');
    try {
      final updates = <String, dynamic>{};
      if (displayName != null) updates['display_name'] = displayName;
      if (photoUrl != null) updates['photo_url'] = photoUrl;

      await _supabase.from('users').update(updates).eq('id', userId);
    } catch (e) {
      throw 'Failed to update user profile: $e';
    }
  }

  // ============ TRANSACTION OPERATIONS ============

  /// Create a new transaction
  Future<String> createTransaction({
    required String title,
    required double amount,
    required String type, // 'income' or 'expense'
    required String category,
    required DateTime date,
    String? description,
    String? pocketId,
  }) async {
    if (!isAuthenticated) throw Exception('User not authenticated');

    try {
      final transactionId = const Uuid().v4();

      await _supabase.from('transactions').insert({
        'id': transactionId,
        'user_id': currentUserId,
        'title': title,
        'amount': amount,
        'type': type,
        'category': category,
        'date': date.toIso8601String(),
        'description': description,
        'pocket_id': pocketId,
        'created_at': DateTime.now().toIso8601String(),
      });

      return transactionId;
    } catch (e) {
      throw 'Failed to create transaction: $e';
    }
  }

  /// Get all transactions for current user
  Future<List<Map<String, dynamic>>> getTransactions() async {
    if (!isAuthenticated) return [];

    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .eq('user_id', currentUserId!)
          .order('date', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw 'Failed to fetch transactions: $e';
    }
  }

  /// Get transactions stream (real-time updates)
  Stream<List<Map<String, dynamic>>> getTransactionsStream() {
    if (!isAuthenticated) return Stream.value([]);

    return _supabase
        .from('transactions')
        .stream(primaryKey: ['id'])
        .eq('user_id', currentUserId!)
        .order('date', ascending: false)
        .map((data) => List<Map<String, dynamic>>.from(data));
  }

  /// Get transaction by ID
  Future<Map<String, dynamic>?> getTransaction(String transactionId) async {
    if (!isAuthenticated) return null;

    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .eq('id', transactionId)
          .eq('user_id', currentUserId!)
          .single();
      return response;
    } catch (e) {
      return null;
    }
  }

  /// Update transaction
  Future<void> updateTransaction(
    String transactionId,
    Map<String, dynamic> updates,
  ) async {
    if (!isAuthenticated) throw Exception('User not authenticated');

    try {
      await _supabase
          .from('transactions')
          .update(updates)
          .eq('id', transactionId)
          .eq('user_id', currentUserId!);
    } catch (e) {
      throw 'Failed to update transaction: $e';
    }
  }

  /// Delete transaction
  Future<void> deleteTransaction(String transactionId) async {
    if (!isAuthenticated) throw Exception('User not authenticated');

    try {
      await _supabase
          .from('transactions')
          .delete()
          .eq('id', transactionId)
          .eq('user_id', currentUserId!);
    } catch (e) {
      throw 'Failed to delete transaction: $e';
    }
  }

  /// Get transactions by category
  Future<List<Map<String, dynamic>>> getTransactionsByCategory(
    String category,
  ) async {
    if (!isAuthenticated) return [];

    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .eq('user_id', currentUserId!)
          .eq('category', category)
          .order('date', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw 'Failed to fetch transactions by category: $e';
    }
  }

  /// Get transactions by date range
  Future<List<Map<String, dynamic>>> getTransactionsByDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!isAuthenticated) return [];

    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .eq('user_id', currentUserId!)
          .gte('date', startDate.toIso8601String())
          .lte('date', endDate.toIso8601String())
          .order('date', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw 'Failed to fetch transactions by date range: $e';
    }
  }

  /// Get transactions by type (income/expense)
  Future<List<Map<String, dynamic>>> getTransactionsByType(String type) async {
    if (!isAuthenticated) return [];

    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .eq('user_id', currentUserId!)
          .eq('type', type)
          .order('date', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw 'Failed to fetch transactions by type: $e';
    }
  }

  // ============ POCKET OPERATIONS ============

  /// Create a pocket (savings goal or account)
  Future<String> createPocket({
    required String name,
    required double targetAmount,
    String? description,
  }) async {
    if (!isAuthenticated) throw Exception('User not authenticated');

    try {
      final pocketId = const Uuid().v4();

      await _supabase.from('pockets').insert({
        'id': pocketId,
        'user_id': currentUserId,
        'name': name,
        'target_amount': targetAmount,
        'description': description,
        'created_at': DateTime.now().toIso8601String(),
      });

      return pocketId;
    } catch (e) {
      throw 'Failed to create pocket: $e';
    }
  }

  /// Get all pockets for current user
  Future<List<Map<String, dynamic>>> getPockets() async {
    if (!isAuthenticated) return [];

    try {
      final response = await _supabase
          .from('pockets')
          .select()
          .eq('user_id', currentUserId!)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw 'Failed to fetch pockets: $e';
    }
  }

  /// Get pockets stream (real-time updates)
  Stream<List<Map<String, dynamic>>> getPocketsStream() {
    if (!isAuthenticated) return Stream.value([]);

    return _supabase
        .from('pockets')
        .stream(primaryKey: ['id'])
        .eq('user_id', currentUserId!)
        .order('created_at', ascending: false)
        .map((data) => List<Map<String, dynamic>>.from(data));
  }

  /// Update pocket
  Future<void> updatePocket(
    String pocketId,
    Map<String, dynamic> updates,
  ) async {
    if (!isAuthenticated) throw Exception('User not authenticated');

    try {
      await _supabase
          .from('pockets')
          .update(updates)
          .eq('id', pocketId)
          .eq('user_id', currentUserId!);
    } catch (e) {
      throw 'Failed to update pocket: $e';
    }
  }

  /// Delete pocket
  Future<void> deletePocket(String pocketId) async {
    if (!isAuthenticated) throw Exception('User not authenticated');

    try {
      await _supabase
          .from('pockets')
          .delete()
          .eq('id', pocketId)
          .eq('user_id', currentUserId!);
    } catch (e) {
      throw 'Failed to delete pocket: $e';
    }
  }

  // ============ SUMMARY OPERATIONS ============

  /// Get total income for date range
  Future<double> getTotalIncome({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!isAuthenticated) return 0;

    try {
      final response = await _supabase
          .from('transactions')
          .select('amount')
          .eq('user_id', currentUserId!)
          .eq('type', 'income')
          .gte('date', startDate.toIso8601String())
          .lte('date', endDate.toIso8601String());

      double total = 0;
      for (final item in response) {
        total += (item['amount'] as num).toDouble();
      }
      return total;
    } catch (e) {
      return 0;
    }
  }

  /// Get total expense for date range
  Future<double> getTotalExpense({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!isAuthenticated) return 0;

    try {
      final response = await _supabase
          .from('transactions')
          .select('amount')
          .eq('user_id', currentUserId!)
          .eq('type', 'expense')
          .gte('date', startDate.toIso8601String())
          .lte('date', endDate.toIso8601String());

      double total = 0;
      for (final item in response) {
        total += (item['amount'] as num).toDouble();
      }
      return total;
    } catch (e) {
      return 0;
    }
  }

  // ============ GOAL & WISHLIST OPERATIONS ============

  /// Create a goal or wishlist item in Supabase public.goals table
  Future<String> createGoal({
    required String title,
    required double targetAmount,
    double allocatedAmount = 0.0,
    String? productUrl,
    String? description,
    DateTime? targetDate,
    String priority = 'medium',
    String status = 'wishlist',
    String? pocketId,
    String currency = 'IDR',
    String category = 'general',
    String? notes,
  }) async {
    if (!isAuthenticated) throw Exception('User not authenticated');

    try {
      final goalId = const Uuid().v4();

      await _supabase.from('goals').insert({
        'id': goalId,
        'user_id': currentUserId,
        'title': title,
        'description': description,
        'target_amount': targetAmount,
        'allocated_amount': allocatedAmount,
        'product_url': productUrl,
        'target_date': targetDate?.toIso8601String(),
        'priority': priority,
        'status': status,
        'pocket_id': pocketId,
        'currency': currency,
        'category': category,
        'notes': notes,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      return goalId;
    } catch (e) {
      throw 'Failed to create goal in Supabase: $e';
    }
  }

  /// Get all goals for current user
  Future<List<Map<String, dynamic>>> getGoals() async {
    if (!isAuthenticated) return [];

    try {
      final response = await _supabase
          .from('goals')
          .select()
          .eq('user_id', currentUserId!)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw 'Failed to fetch goals from Supabase: $e';
    }
  }

  /// Get real-time stream of goals
  Stream<List<Map<String, dynamic>>> getGoalsStream() {
    if (!isAuthenticated) return Stream.value([]);

    return _supabase
        .from('goals')
        .stream(primaryKey: ['id'])
        .eq('user_id', currentUserId!)
        .order('created_at', ascending: false)
        .map((data) => List<Map<String, dynamic>>.from(data));
  }

  /// Update goal in Supabase
  Future<void> updateGoal(
    String goalId,
    Map<String, dynamic> updates,
  ) async {
    if (!isAuthenticated) throw Exception('User not authenticated');

    try {
      updates['updated_at'] = DateTime.now().toIso8601String();
      await _supabase
          .from('goals')
          .update(updates)
          .eq('id', goalId)
          .eq('user_id', currentUserId!);
    } catch (e) {
      throw 'Failed to update goal: $e';
    }
  }

  /// Delete goal in Supabase
  Future<void> deleteGoal(String goalId) async {
    if (!isAuthenticated) throw Exception('User not authenticated');

    try {
      await _supabase
          .from('goals')
          .delete()
          .eq('id', goalId)
          .eq('user_id', currentUserId!);
    } catch (e) {
      throw 'Failed to delete goal: $e';
    }
  }
}

