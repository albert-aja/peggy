import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/core/utils/tag_utils.dart';
import 'package:peggy/data/models/tag_summary.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/notification_service.dart';

class TagBudgetService {
  final String profileId;
  const TagBudgetService(this.profileId);

  String get _key => 'tag_budgets_v1:$profileId';

  Future<Map<String, double>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return json.map((tag, cap) => MapEntry(tag, (cap as num).toDouble()));
  }

  Future<void> setCap(String tag, double? cap) async {
    final normalized = TagUtils.normalize(tag);
    if (!TagUtils.isValid(normalized) ||
        (cap != null && (!cap.isFinite || cap <= 0))) {
      throw ArgumentError('Use a valid tag and a positive monthly cap.');
    }
    final caps = await load();
    if (cap == null) {
      caps.remove(normalized);
    } else {
      caps[normalized] = cap;
    }
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, jsonEncode(caps))) {
      throw StateError('Could not save tag budgets.');
    }
  }

  Future<void> checkAlerts(
    Iterable<Transaction> transactions, {
    DateTime? now,
  }) async {
    final month = now ?? DateTime.now();
    final caps = await load();
    final totals = TagSummary.aggregate(
      transactions.where(
        (tx) => tx.date.year == month.year && tx.date.month == month.month,
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    for (final total in totals) {
      final cap = caps[total.tag];
      if (cap == null) continue;
      final level = total.totalExpense >= cap
          ? 100
          : total.totalExpense >= cap * 0.8
          ? 80
          : 0;
      if (level == 0) continue;
      final key = '$_key:alert:${month.year}-${month.month}:${total.tag}:$cap';
      if ((prefs.getInt(key) ?? 0) >= level) continue;
      NotificationService().dispatchBudgetAlert(
        title: '#${total.tag} budget ${level == 100 ? 'reached' : 'warning'}',
        message:
            '${total.totalExpense.toStringAsFixed(2)} of ${cap.toStringAsFixed(2)} monthly cap used.',
      );
      if (!await prefs.setInt(key, level)) {
        throw StateError('Could not save tag budget alert state.');
      }
    }
  }
}
