import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:peggy/data/models/pocket.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Profile-scoped snapshot of personally owned, non-shared pockets that the
/// server most recently listed as entry-eligible. It exists only so manual
/// entry keeps working while the server is unreachable; it is never an
/// authorization grant for shared pockets, never consulted after an explicit
/// server denial, and the server re-checks every synced write.
class OfflineEntryPocketCache {
  /// SharedPreferences key prefix (`offline_entry_pockets_v1:<userScope>`).
  /// Device-local authorization residue: app-managed backup/restore must
  /// neither export nor import keys with this prefix.
  static const String keyPrefix = 'offline_entry_pockets_v1:';

  static bool isBackupExcludedKey(String key) => key.startsWith(keyPrefix);

  const OfflineEntryPocketCache();

  static const Set<String> offlineTransactionTypes = {'income', 'expense'};

  static String keyFor(String userScope) => '$keyPrefix$userScope';

  /// Server-verified owner pockets only: eligible with the exact write grant,
  /// owner role (no collaborator role id), and not shared.
  static bool isOfflineCacheable(PocketEntryEligibility decision) {
    final pocket = decision.pocket;
    return pocket != null &&
        !pocket.isShared &&
        decision.eligible &&
        decision.capabilityGranted &&
        decision.capability == 'transactions:write' &&
        decision.roleId == null &&
        decision.roleName == 'owner';
  }

  Future<void> replaceFromVerifiedList(
    String userScope,
    Iterable<PocketEntryEligibility> decisions,
  ) async {
    final pockets = decisions
        .where(isOfflineCacheable)
        .map((decision) => decision.pocket!.toJson())
        .toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyFor(userScope), jsonEncode(pockets));
  }

  Future<List<Pocket>> load(String userScope) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyFor(userScope));
      if (raw == null || raw.isEmpty) return const [];
      return (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(Pocket.fromJson)
          .where((pocket) => pocket.id.isNotEmpty && !pocket.isShared)
          .toList();
    } on FormatException catch (error) {
      debugPrint('Offline pocket snapshot unreadable: ${error.runtimeType}');
      return const [];
    } on TypeError catch (error) {
      debugPrint('Offline pocket snapshot unreadable: ${error.runtimeType}');
      return const [];
    }
  }

  Future<void> forget(String userScope, String pocketId) async {
    final remaining = (await load(
      userScope,
    )).where((pocket) => pocket.id != pocketId).map((p) => p.toJson()).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyFor(userScope), jsonEncode(remaining));
  }

  Future<void> clear(String userScope) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyFor(userScope));
  }

  /// Offline manual selection/save check against a snapshot already loaded
  /// for the same profile.
  static bool permitsOffline(
    List<Pocket> offlinePockets, {
    required String pocketId,
    required String transactionType,
    required String currency,
  }) =>
      offlineTransactionTypes.contains(transactionType) &&
      offlinePockets.any(
        (pocket) =>
            pocket.id == pocketId &&
            !pocket.isShared &&
            pocket.currency == currency,
      );
}
