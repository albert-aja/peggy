import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/commodity_price_item.dart';
import 'package:peggy/data/models/exchange_rate_data.dart';
import 'package:peggy/data/models/notification_model.dart';
import 'package:peggy/domain/services/notification_preferences_service.dart';
import 'package:peggy/domain/services/notification_tone_adapter.dart';

/// Domain service for retrieving and managing in-app notifications,
/// recurring transaction execution alerts, and budget limit notifications.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  static const _fxSnapshotKey = 'notif_fx_snapshot_v1';
  static const _spikeSeenKey = 'notif_price_spike_seen_v1';
  static const List<String> watchedFxCurrencies = ['USD', 'EUR', 'SGD', 'JPY', 'GBP', 'AUD'];

  final ApiDataService? _api;
  final List<NotificationItem> _localNotifications = [];
  int _localIdCounter = 900000;

  NotificationPreferencesService get _prefs => NotificationPreferencesService();

  /// Whether [item] should actively alert the user (push/toast/sound)
  /// under the current Do-Not-Disturb mode. Always stored in the center.
  bool shouldAlert(NotificationItem item) => _prefs.shouldAlert(item.priority);

  ({String title, String content}) _tone(String title, String content, {bool bad = false}) =>
      NotificationToneAdapter.adapt(
        title: title,
        content: content,
        mood: _prefs.mood.value,
        isBadNews: bad,
      );

  factory NotificationService({ApiDataService? api}) {
    if (api != null) {
      return NotificationService._withApi(api);
    }
    return _instance;
  }

  NotificationService._internal() : _api = null;
  NotificationService._withApi(this._api);

  ApiDataService get _apiService => _api ?? ApiDataService();

  List<NotificationItem> get localNotifications => List.unmodifiable(_localNotifications);

  /// Dispatch in-app notification when recurring transaction executes or is due
  NotificationItem dispatchRecurringNotification({
    required String title,
    required double amount,
    required String type,
    bool isReminder = false,
  }) {
    final notif = NotificationItem(
      id: ++_localIdCounter,
      userId: 1,
      title: isReminder ? 'Recurring Reminder: $title' : 'Recurring $type Processed',
      content: isReminder
          ? 'Your recurring $type "$title" ($amount) is due soon.'
          : 'Successfully recorded recurring $type "$title" for $amount.',
      category: 'TRANSACTION',
      notificationType: isReminder ? 'REMINDER' : 'EXECUTION',
      priority: 'HIGH',
      isRead: false,
      isSeen: false,
      createTime: DateTime.now(),
    );

    _localNotifications.insert(0, notif);
    return notif;
  }

  /// Dispatch morning Smart Snooze Digest notification summarizing commitments nearing snooze expiration.
  NotificationItem dispatchSnoozeDigestNotification({
    required String title,
    required String content,
    int itemCount = 1,
    double totalAmount = 0.0,
  }) {
    final notif = NotificationItem(
      id: ++_localIdCounter,
      userId: 1,
      title: title,
      content: content,
      category: 'TRANSACTION',
      notificationType: 'SNOOZE_DIGEST',
      priority: 'HIGH',
      referenceType: 'SNOOZE_DIGEST',
      referenceId: itemCount,
      isRead: false,
      isSeen: false,
      createTime: DateTime.now(),
    );

    _localNotifications.insert(0, notif);
    return notif;
  }

  /// Dispatch budget limit alert notification
  NotificationItem dispatchBudgetAlert({
    required String title,
    required String message,
    String category = 'BUDGET',
  }) {
    final toned = _tone(title, message, bad: true);
    final notif = NotificationItem(
      id: ++_localIdCounter,
      userId: 1,
      title: toned.title,
      content: toned.content,
      category: category.toUpperCase(),
      notificationType: 'ALERT',
      priority: 'HIGH',
      isRead: false,
      isSeen: false,
      createTime: DateTime.now(),
    );

    _localNotifications.insert(0, notif);
    return notif;
  }

  /// Dispatch an FX rate fluctuation alert for [pair] (e.g. 'USD/IDR').
  NotificationItem dispatchFxAlert({
    required String pair,
    required double oldRate,
    required double newRate,
  }) {
    final changePct = oldRate == 0 ? 0.0 : (newRate - oldRate) / oldRate * 100;
    final up = changePct >= 0;
    final toned = _tone(
      'FX Alert: $pair ${up ? 'up' : 'down'} ${changePct.abs().toStringAsFixed(2)}%',
      '$pair moved from ${oldRate.toStringAsFixed(2)} to ${newRate.toStringAsFixed(2)}.',
    );
    return _addLocal(toned, category: 'MARKET', type: 'FX_ALERT', priority: 'NORMAL');
  }

  /// Dispatch a commodity/fuel price spike alert.
  NotificationItem dispatchPriceSpikeAlert({
    required String itemName,
    required String formattedPrice,
    required double changePercent,
  }) {
    final toned = _tone(
      'Price Spike: $itemName',
      '$itemName rose ${changePercent.toStringAsFixed(1)}% to $formattedPrice.',
      bad: true,
    );
    return _addLocal(toned, category: 'MARKET', type: 'PRICE_SPIKE', priority: 'HIGH');
  }

  NotificationItem _addLocal(
    ({String title, String content}) text, {
    required String category,
    required String type,
    required String priority,
  }) {
    final notif = NotificationItem(
      id: ++_localIdCounter,
      userId: 1,
      title: text.title,
      content: text.content,
      category: category,
      notificationType: type,
      priority: priority,
      isRead: false,
      isSeen: false,
      createTime: DateTime.now(),
    );
    _localNotifications.insert(0, notif);
    return notif;
  }

  /// Compare fresh [rates] (vs IDR) with the last snapshot and dispatch alerts
  /// for moves at or above the user's threshold. Returns dispatched items.
  Future<List<NotificationItem>> checkFxRates(ExchangeRateData rates) async {
    await _prefs.load();
    final result = <NotificationItem>[];
    final current = <String, double>{
      for (final c in watchedFxCurrencies) c: rates.getRate(c, 'IDR'),
    };

    Map<String, double> snapshot = {};
    SharedPreferences? sp;
    try {
      sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_fxSnapshotKey);
      if (raw != null) {
        snapshot = (jsonDecode(raw) as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toDouble()));
      }
    } catch (_) {}

    final updated = Map<String, double>.of(snapshot);
    for (final entry in current.entries) {
      final old = snapshot[entry.key];
      if (old == null || old <= 0) {
        updated[entry.key] = entry.value; // first observation: baseline only
        continue;
      }
      final pct = ((entry.value - old) / old * 100).abs();
      if (_prefs.fxAlertsEnabled && pct >= _prefs.fxThresholdPercent) {
        result.add(dispatchFxAlert(
          pair: '${entry.key}/IDR',
          oldRate: old,
          newRate: entry.value,
        ));
        updated[entry.key] = entry.value;
      }
    }

    try {
      await sp?.setString(_fxSnapshotKey, jsonEncode(updated));
    } catch (_) {}
    return result;
  }

  /// Dispatch alerts for items whose price rose at or above the user's spike
  /// threshold. Each item/effective-date pair alerts only once.
  Future<List<NotificationItem>> checkPriceSpikes(List<CommodityPriceItem> items) async {
    await _prefs.load();
    if (!_prefs.priceAlertsEnabled) return [];
    final result = <NotificationItem>[];

    SharedPreferences? sp;
    var seen = <String>{};
    try {
      sp = await SharedPreferences.getInstance();
      seen = (sp.getStringList(_spikeSeenKey) ?? []).toSet();
    } catch (_) {}

    for (final item in items) {
      if (item.priceChangePercent < _prefs.priceSpikePercent) continue;
      final key = '${item.id}|${item.effectiveDate.toIso8601String().substring(0, 10)}';
      if (!seen.add(key)) continue;
      result.add(dispatchPriceSpikeAlert(
        itemName: item.name,
        formattedPrice: item.formattedPrice,
        changePercent: item.priceChangePercent,
      ));
    }

    try {
      final trimmed = seen.toList();
      if (trimmed.length > 200) trimmed.removeRange(0, trimmed.length - 200);
      await sp?.setStringList(_spikeSeenKey, trimmed);
    } catch (_) {}
    return result;
  }

  /// Retrieve list of notifications with optional category and read status filter.
  Future<List<NotificationItem>> getNotifications({
    String? category,
    bool? isRead,
    int page = 1,
    int size = 30,
  }) async {
    List<NotificationItem> remoteList = [];
    try {
      final rawList = await _apiService.getNotifications(
        category: category,
        isRead: isRead,
        page: page,
        size: size,
      );
      remoteList = rawList.map((e) => NotificationItem.fromJson(e)).toList();
    } catch (_) {
      // Offline fallback: rely on local notifications
    }

    // Filter local notifications
    var matchingLocal = _localNotifications.where((n) {
      if (category != null && category.isNotEmpty && category != 'ALL') {
        if (n.category.toUpperCase() != category.toUpperCase()) return false;
      }
      if (isRead != null && n.isRead != isRead) return false;
      return true;
    }).toList();

    final all = [...matchingLocal, ...remoteList];
    final seen = <int>{};
    final unique = all.where((n) => seen.add(n.id)).toList()
      ..sort((a, b) => b.createTime.compareTo(a.createTime));

    return unique;
  }

  /// Retrieve unread and unseen count summary.
  Future<NotificationUnreadCount> getUnreadCount() async {
    final localUnread = _localNotifications.where((n) => !n.isRead).length;
    final localUnseen = _localNotifications.where((n) => !n.isSeen).length;

    try {
      final raw = await _apiService.getNotificationUnreadCount();
      final remoteSummary = NotificationUnreadCount.fromJson(raw);
      return NotificationUnreadCount(
        unreadCount: remoteSummary.unreadCount + localUnread,
        unseenCount: remoteSummary.unseenCount + localUnseen,
      );
    } catch (_) {
      return NotificationUnreadCount(
        unreadCount: localUnread,
        unseenCount: localUnseen,
      );
    }
  }

  /// Mark single notification as read.
  Future<NotificationItem?> markAsRead(int id) async {
    final localIdx = _localNotifications.indexWhere((n) => n.id == id);
    if (localIdx >= 0) {
      final updated = _localNotifications[localIdx].copyWith(isRead: true, readAt: DateTime.now());
      _localNotifications[localIdx] = updated;
      return updated;
    }

    try {
      final raw = await _apiService.markNotificationAsRead(id);
      if (raw.isNotEmpty) {
        return NotificationItem.fromJson(raw);
      }
    } catch (_) {}
    return null;
  }

  /// Mark all notifications as read.
  Future<void> markAllAsRead() async {
    for (int i = 0; i < _localNotifications.length; i++) {
      _localNotifications[i] = _localNotifications[i].copyWith(isRead: true, readAt: DateTime.now());
    }
    try {
      await _apiService.markAllNotificationsAsRead();
    } catch (_) {}
  }

  /// Mark notifications as seen.
  Future<void> markAsSeen([List<int>? ids]) async {
    for (int i = 0; i < _localNotifications.length; i++) {
      if (ids == null || ids.contains(_localNotifications[i].id)) {
        _localNotifications[i] = _localNotifications[i].copyWith(isSeen: true, seenAt: DateTime.now());
      }
    }
    try {
      await _apiService.markNotificationsAsSeen(ids);
    } catch (_) {}
  }

  /// Delete notification.
  Future<void> deleteNotification(int id) async {
    _localNotifications.removeWhere((n) => n.id == id);
    try {
      await _apiService.deleteNotification(id);
    } catch (_) {}
  }

  void clearLocalForTesting() {
    _localNotifications.clear();
    _localIdCounter = 900000;
  }
}
