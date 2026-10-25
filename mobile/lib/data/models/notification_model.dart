import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';

/// In-app notification item representation.
class NotificationItem {
  final int id;
  final int userId;
  final String title;
  final String content;
  final bool isRead;
  final bool isSeen;
  final DateTime? seenAt;
  final DateTime? readAt;
  final String notificationType;
  final String category;
  final String priority;
  final String? referenceType;
  final int? referenceId;
  final String? deepLink;
  final DateTime createTime;

  NotificationItem({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    this.isRead = false,
    this.isSeen = false,
    this.seenAt,
    this.readAt,
    this.notificationType = 'GENERAL',
    this.category = 'SYSTEM',
    this.priority = 'NORMAL',
    this.referenceType,
    this.referenceId,
    this.deepLink,
    required this.createTime,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic v) {
      if (v == null) return DateTime.now();
      if (v is DateTime) return v;
      return DateTime.tryParse(v.toString()) ?? DateTime.now();
    }

    return NotificationItem(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      userId: json['userId'] is int
          ? json['userId'] as int
          : int.tryParse(json['userId']?.toString() ?? '0') ?? 0,
      title: json['title'] as String? ?? 'Notification',
      content: json['content'] as String? ?? '',
      isRead: json['isRead'] as bool? ?? false,
      isSeen: json['isSeen'] as bool? ?? false,
      seenAt: json['seenAt'] != null ? parseDate(json['seenAt']) : null,
      readAt: json['readAt'] != null ? parseDate(json['readAt']) : null,
      notificationType: json['notificationType'] as String? ?? 'GENERAL',
      category: (json['category'] as String? ?? 'SYSTEM').toUpperCase(),
      priority: (json['priority'] as String? ?? 'NORMAL').toUpperCase(),
      referenceType: json['referenceType'] as String?,
      referenceId: json['referenceId'] != null
          ? (json['referenceId'] is int
              ? json['referenceId'] as int
              : int.tryParse(json['referenceId'].toString()))
          : null,
      deepLink: json['deepLink'] as String?,
      createTime: parseDate(json['createTime']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'title': title,
        'content': content,
        'isRead': isRead,
        'isSeen': isSeen,
        'seenAt': seenAt?.toIso8601String(),
        'readAt': readAt?.toIso8601String(),
        'notificationType': notificationType,
        'category': category,
        'priority': priority,
        'referenceType': referenceType,
        'referenceId': referenceId,
        'deepLink': deepLink,
        'createTime': createTime.toIso8601String(),
      };

  NotificationItem copyWith({
    int? id,
    int? userId,
    String? title,
    String? content,
    bool? isRead,
    bool? isSeen,
    DateTime? seenAt,
    DateTime? readAt,
    String? notificationType,
    String? category,
    String? priority,
    String? referenceType,
    int? referenceId,
    String? deepLink,
    DateTime? createTime,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      content: content ?? this.content,
      isRead: isRead ?? this.isRead,
      isSeen: isSeen ?? this.isSeen,
      seenAt: seenAt ?? this.seenAt,
      readAt: readAt ?? this.readAt,
      notificationType: notificationType ?? this.notificationType,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      referenceType: referenceType ?? this.referenceType,
      referenceId: referenceId ?? this.referenceId,
      deepLink: deepLink ?? this.deepLink,
      createTime: createTime ?? this.createTime,
    );
  }

  /// Human-friendly relative timestamp (e.g., 'Just now', '12m ago', '2h ago', 'Yesterday').
  String get timeAgo {
    final now = DateTime.now();
    final diff = now.difference(createTime);

    if (diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return '${createTime.day}/${createTime.month}/${createTime.year}';
    }
  }

  /// Icon corresponding to notification category.
  IconData get categoryIcon {
    switch (category) {
      case 'TRANSACTION':
        return Icons.receipt_long_outlined;
      case 'BUDGET':
        return Icons.pie_chart_outline;
      case 'SOCIAL':
      case 'POCKET':
        return Icons.people_outline;
      case 'MARKET':
        return Icons.show_chart;
      case 'REMINDER':
        return Icons.alarm_outlined;
      case 'SECURITY':
        return Icons.shield_outlined;
      case 'SYSTEM':
      default:
        return Icons.notifications_none_outlined;
    }
  }

  /// Color corresponding to notification category.
  Color get categoryColor {
    switch (category) {
      case 'TRANSACTION':
        return AppColors.incomeGreen;
      case 'BUDGET':
        return const Color(0xFFE65100); // Amber orange
      case 'SOCIAL':
      case 'POCKET':
        return AppColors.darkBg;
      case 'MARKET':
        return const Color(0xFF00897B); // Teal
      case 'REMINDER':
        return const Color(0xFF7B1FA2); // Purple
      case 'SECURITY':
        return AppColors.expenseRed;
      case 'SYSTEM':
      default:
        return const Color(0xFF0288D1); // Light blue
    }
  }
}

/// Unread & unseen count summary model.
class NotificationUnreadCount {
  final int unreadCount;
  final int unseenCount;

  const NotificationUnreadCount({
    this.unreadCount = 0,
    this.unseenCount = 0,
  });

  factory NotificationUnreadCount.fromJson(Map<String, dynamic> json) {
    return NotificationUnreadCount(
      unreadCount: json['unreadCount'] is int
          ? json['unreadCount'] as int
          : int.tryParse(json['unreadCount']?.toString() ?? '0') ?? 0,
      unseenCount: json['unseenCount'] is int
          ? json['unseenCount'] as int
          : int.tryParse(json['unseenCount']?.toString() ?? '0') ?? 0,
    );
  }
}
