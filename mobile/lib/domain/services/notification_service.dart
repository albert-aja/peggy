import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/notification_model.dart';

/// Domain service for retrieving and managing in-app notifications,
/// recurring transaction execution alerts, and budget limit notifications.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  final ApiDataService? _api;
  final List<NotificationItem> _localNotifications = [];
  int _localIdCounter = 900000;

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

  /// Dispatch budget limit alert notification
  NotificationItem dispatchBudgetAlert({
    required String title,
    required String message,
    String category = 'BUDGET',
  }) {
    final notif = NotificationItem(
      id: ++_localIdCounter,
      userId: 1,
      title: title,
      content: message,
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
