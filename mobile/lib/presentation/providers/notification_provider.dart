import 'package:flutter/material.dart';
import 'package:peggy/data/models/notification_model.dart';
import 'package:peggy/domain/services/notification_service.dart';

/// Provider for managing in-app notifications, badge counts, category filters, and read states.
class NotificationProvider extends ChangeNotifier {
  final NotificationService _service = NotificationService();

  List<NotificationItem> _notifications = [];
  final Map<int, NotificationItem> _dismissedForSession = {};
  String _selectedCategory = 'ALL';
  int _unreadCount = 0;
  int _unseenCount = 0;
  bool _isLoading = false;
  String? _errorMessage;

  List<NotificationItem> get notifications => List.unmodifiable(
    _notifications.where((n) => !_dismissedForSession.containsKey(n.id)),
  );
  String get selectedCategory => _selectedCategory;
  int get unreadCount => _unreadCount;
  int get unseenCount => _unseenCount;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<NotificationItem> get filteredNotifications {
    return _notifications
        .where((n) => !_dismissedForSession.containsKey(n.id))
        .where(
          (n) =>
              _selectedCategory == 'ALL' ||
              n.category.toUpperCase() == _selectedCategory.toUpperCase(),
        )
        .toList();
  }

  int unreadCountForCategory(String cat) {
    if (cat == 'ALL') {
      return _notifications.where((n) => !n.isRead).length;
    }
    return _notifications
        .where(
          (n) => n.category.toUpperCase() == cat.toUpperCase() && !n.isRead,
        )
        .length;
  }

  Future<void> initialize() async {
    await Future.wait([fetchUnreadCount(), fetchNotifications()]);
  }

  Future<void> fetchUnreadCount() async {
    try {
      final summary = await _service.getUnreadCount();
      _unreadCount = summary.unreadCount;
      _unseenCount = summary.unseenCount;
      notifyListeners();
    } catch (_) {
      // Gracefully maintain cached unread count if network fails
    }
  }

  Future<void> fetchNotifications({bool refreshCounts = true}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final list = await _service.getNotifications(
        category: _selectedCategory == 'ALL' ? null : _selectedCategory,
      );
      _notifications = list;
      if (refreshCounts) {
        _unreadCount = _notifications.where((n) => !n.isRead).length;
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  void setNotificationsForTesting(List<NotificationItem> items) {
    _notifications = List.from(items);
    _dismissedForSession.clear();
    _unreadCount = items.where((n) => !n.isRead).length;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  void dismissForSession(NotificationItem item) {
    if (_dismissedForSession.containsKey(item.id) ||
        !_notifications.any((notification) => notification.id == item.id)) {
      return;
    }

    _dismissedForSession[item.id] = item;
    notifyListeners();
  }

  void undoSessionDismiss(int id) {
    final item = _dismissedForSession.remove(id);
    if (item == null) return;

    if (!_notifications.any((notification) => notification.id == id)) {
      final insertAt = _notifications.indexWhere(
        (notification) => notification.createTime.isBefore(item.createTime),
      );
      if (insertAt == -1) {
        _notifications.add(item);
      } else {
        _notifications.insert(insertAt, item);
      }
    }
    notifyListeners();
  }

  void setCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
    fetchNotifications(refreshCounts: false);
  }

  Future<void> markAsRead(int id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1 && !_notifications[idx].isRead) {
      _notifications[idx] = _notifications[idx].copyWith(
        isRead: true,
        readAt: DateTime.now(),
      );
      if (_unreadCount > 0) _unreadCount--;
      notifyListeners();

      try {
        await _service.markAsRead(id);
      } catch (_) {
        // Optimistic update retained
      }
    }
  }

  Future<void> markAllAsRead() async {
    if (_notifications.isEmpty) return;

    _notifications = _notifications
        .map((n) => n.copyWith(isRead: true, readAt: DateTime.now()))
        .toList();
    _unreadCount = 0;
    _unseenCount = 0;
    notifyListeners();

    try {
      await _service.markAllAsRead();
    } catch (_) {
      // Optimistic update retained
    }
  }

  Future<void> deleteNotification(int id) async {
    final item = _notifications.firstWhere(
      (n) => n.id == id,
      orElse: () => NotificationItem(
        id: -1,
        userId: 0,
        title: '',
        content: '',
        createTime: DateTime.now(),
      ),
    );
    if (item.id != -1) {
      _dismissedForSession.remove(id);
      if (!item.isRead && _unreadCount > 0) _unreadCount--;
      _notifications.removeWhere((n) => n.id == id);
      notifyListeners();

      try {
        await _service.deleteNotification(id);
      } catch (_) {
        // Optimistic update retained
      }
    }
  }
}
