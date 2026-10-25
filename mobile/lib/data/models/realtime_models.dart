import 'package:flutter/foundation.dart';

/// Connection states for real-time WebSocket communication
enum RealtimeConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  error,
}

/// Status of a collaborator in a collaborative pocket
enum CollaboratorStatus {
  online,
  typing,
  idle,
  offline;

  static CollaboratorStatus fromString(String? val) {
    if (val == null) return CollaboratorStatus.online;
    switch (val.toUpperCase()) {
      case 'TYPING':
        return CollaboratorStatus.typing;
      case 'IDLE':
        return CollaboratorStatus.idle;
      case 'OFFLINE':
        return CollaboratorStatus.offline;
      case 'ONLINE':
      default:
        return CollaboratorStatus.online;
    }
  }

  String get label {
    switch (this) {
      case CollaboratorStatus.typing:
        return 'Typing...';
      case CollaboratorStatus.idle:
        return 'Away';
      case CollaboratorStatus.offline:
        return 'Offline';
      case CollaboratorStatus.online:
        return 'Online';
    }
  }
}

/// Real-time live collaborator presence representation
class CollaboratorPresence {
  final String userId;
  final String userName;
  final String? avatarUrl;
  final String pocketId;
  final CollaboratorStatus status;
  final String? action;
  final DateTime lastActiveTime;

  CollaboratorPresence({
    required this.userId,
    required this.userName,
    this.avatarUrl,
    required this.pocketId,
    this.status = CollaboratorStatus.online,
    this.action,
    required this.lastActiveTime,
  });

  factory CollaboratorPresence.fromJson(Map<String, dynamic> json) {
    DateTime parseTime(dynamic val) {
      if (val == null) return DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      if (val is String) {
        final parsed = DateTime.tryParse(val);
        if (parsed != null) return parsed;
        final asInt = int.tryParse(val);
        if (asInt != null) return DateTime.fromMillisecondsSinceEpoch(asInt);
      }
      return DateTime.now();
    }

    return CollaboratorPresence(
      userId: json['userId']?.toString() ?? '',
      userName: json['userName']?.toString() ?? 'Collaborator',
      avatarUrl: json['avatarUrl'] as String?,
      pocketId: json['pocketId']?.toString() ?? '',
      status: CollaboratorStatus.fromString(json['status']?.toString()),
      action: json['action'] as String?,
      lastActiveTime: parseTime(json['lastActiveTime']),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'userName': userName,
        'avatarUrl': avatarUrl,
        'pocketId': pocketId,
        'status': status.name.toUpperCase(),
        'action': action,
        'lastActiveTime': lastActiveTime.millisecondsSinceEpoch,
      };

  CollaboratorPresence copyWith({
    String? userId,
    String? userName,
    String? avatarUrl,
    String? pocketId,
    CollaboratorStatus? status,
    String? action,
    DateTime? lastActiveTime,
  }) {
    return CollaboratorPresence(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      pocketId: pocketId ?? this.pocketId,
      status: status ?? this.status,
      action: action ?? this.action,
      lastActiveTime: lastActiveTime ?? this.lastActiveTime,
    );
  }
}

/// Real-time incoming notification or toast event payload
class RealtimeNotificationEvent {
  final String id;
  final String type; // TOAST, NOTIFICATION, TRANSACTION, BUDGET_ALERT, RECURRING, GOAL, SECURITY
  final String title;
  final String content;
  final String category; // SYSTEM, TRANSACTION, BUDGET, GOAL, SECURITY, COLLAB
  final String priority; // LOW, NORMAL, HIGH, URGENT
  final String? deepLink;
  final Map<String, dynamic>? data;
  final DateTime timestamp;

  RealtimeNotificationEvent({
    required this.id,
    required this.type,
    required this.title,
    required this.content,
    this.category = 'SYSTEM',
    this.priority = 'NORMAL',
    this.deepLink,
    this.data,
    required this.timestamp,
  });

  factory RealtimeNotificationEvent.fromJson(Map<String, dynamic> json) {
    DateTime parseTime(dynamic val) {
      if (val == null) return DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      if (val is String) {
        final parsed = DateTime.tryParse(val);
        if (parsed != null) return parsed;
        final asInt = int.tryParse(val);
        if (asInt != null) return DateTime.fromMillisecondsSinceEpoch(asInt);
      }
      return DateTime.now();
    }

    return RealtimeNotificationEvent(
      id: json['id']?.toString() ?? UniqueKey().toString(),
      type: json['type']?.toString().toUpperCase() ?? 'TOAST',
      title: json['title']?.toString() ?? 'Peggy Notification',
      content: json['content']?.toString() ?? '',
      category: json['category']?.toString().toUpperCase() ?? 'SYSTEM',
      priority: json['priority']?.toString().toUpperCase() ?? 'NORMAL',
      deepLink: json['deepLink'] as String?,
      data: json['data'] is Map<String, dynamic> ? json['data'] as Map<String, dynamic> : null,
      timestamp: parseTime(json['timestamp']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'title': title,
        'content': content,
        'category': category,
        'priority': priority,
        'deepLink': deepLink,
        'data': data,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };
}
