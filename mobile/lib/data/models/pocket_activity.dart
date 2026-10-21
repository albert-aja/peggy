/// Models for shared pocket activity events, real-time feed, in-pocket chat, and reactions.
class PocketActivity {
  final int id;
  final int pocketId;
  final int actorUserId;
  final String actorName;
  final String actorUserCode;
  final String? actorAvatarUrl;
  final String eventType;
  final String content;
  final String? entityType;
  final int? entityId;
  final Map<String, dynamic>? metadata;
  final List<ActivityComment> comments;
  final List<ActivityReaction> reactions;
  final DateTime createdAt;

  const PocketActivity({
    required this.id,
    required this.pocketId,
    required this.actorUserId,
    required this.actorName,
    required this.actorUserCode,
    this.actorAvatarUrl,
    required this.eventType,
    required this.content,
    this.entityType,
    this.entityId,
    this.metadata,
    this.comments = const [],
    this.reactions = const [],
    required this.createdAt,
  });

  factory PocketActivity.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic v) {
      if (v == null) return DateTime.now();
      if (v is DateTime) return v;
      return DateTime.tryParse(v.toString()) ?? DateTime.now();
    }

    final rawComments = json['comments'] as List<dynamic>? ?? [];
    final comments = rawComments
        .whereType<Map<String, dynamic>>()
        .map((e) => ActivityComment.fromJson(e))
        .toList();

    final rawReactions = json['reactions'] as List<dynamic>? ?? [];
    final reactions = rawReactions
        .whereType<Map<String, dynamic>>()
        .map((e) => ActivityReaction.fromJson(e))
        .toList();

    return PocketActivity(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      pocketId: json['pocketId'] is int
          ? json['pocketId'] as int
          : int.tryParse(json['pocketId']?.toString() ?? '0') ?? 0,
      actorUserId: json['actorUserId'] is int
          ? json['actorUserId'] as int
          : int.tryParse(json['actorUserId']?.toString() ?? '0') ?? 0,
      actorName: json['actorName'] as String? ?? 'User ${json['actorUserId']}',
      actorUserCode: json['actorUserCode'] as String? ?? 'US-${json['actorUserId']}',
      actorAvatarUrl: json['actorAvatarUrl'] as String?,
      eventType: json['eventType'] as String? ?? 'CHAT_MESSAGE',
      content: json['content'] as String? ?? '',
      entityType: json['entityType'] as String?,
      entityId: json['entityId'] != null ? int.tryParse(json['entityId'].toString()) : null,
      metadata: json['metadata'] as Map<String, dynamic>?,
      comments: comments,
      reactions: reactions,
      createdAt: parseDate(json['createdAt']),
    );
  }

  PocketActivity copyWith({
    int? id,
    int? pocketId,
    int? actorUserId,
    String? actorName,
    String? actorUserCode,
    String? actorAvatarUrl,
    String? eventType,
    String? content,
    String? entityType,
    int? entityId,
    Map<String, dynamic>? metadata,
    List<ActivityComment>? comments,
    List<ActivityReaction>? reactions,
    DateTime? createdAt,
  }) {
    return PocketActivity(
      id: id ?? this.id,
      pocketId: pocketId ?? this.pocketId,
      actorUserId: actorUserId ?? this.actorUserId,
      actorName: actorName ?? this.actorName,
      actorUserCode: actorUserCode ?? this.actorUserCode,
      actorAvatarUrl: actorAvatarUrl ?? this.actorAvatarUrl,
      eventType: eventType ?? this.eventType,
      content: content ?? this.content,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      metadata: metadata ?? this.metadata,
      comments: comments ?? this.comments,
      reactions: reactions ?? this.reactions,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  bool get isChatMessage => eventType == 'CHAT_MESSAGE';

  String get timeAgo {
    final now = DateTime.now();
    final diff = now.difference(createdAt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${createdAt.day}/${createdAt.month}';
  }
}

class ActivityComment {
  final int id;
  final int activityId;
  final int authorUserId;
  final String authorName;
  final String authorUserCode;
  final String? authorAvatarUrl;
  final String content;
  final DateTime createdAt;

  const ActivityComment({
    required this.id,
    required this.activityId,
    required this.authorUserId,
    required this.authorName,
    required this.authorUserCode,
    this.authorAvatarUrl,
    required this.content,
    required this.createdAt,
  });

  factory ActivityComment.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic v) {
      if (v == null) return DateTime.now();
      if (v is DateTime) return v;
      return DateTime.tryParse(v.toString()) ?? DateTime.now();
    }

    return ActivityComment(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      activityId: json['activityId'] is int
          ? json['activityId'] as int
          : int.tryParse(json['activityId']?.toString() ?? '0') ?? 0,
      authorUserId: json['authorUserId'] is int
          ? json['authorUserId'] as int
          : int.tryParse(json['authorUserId']?.toString() ?? '0') ?? 0,
      authorName: json['authorName'] as String? ?? 'User ${json['authorUserId']}',
      authorUserCode: json['authorUserCode'] as String? ?? 'US-${json['authorUserId']}',
      authorAvatarUrl: json['authorAvatarUrl'] as String?,
      content: json['content'] as String? ?? '',
      createdAt: parseDate(json['createdAt']),
    );
  }
}

class ActivityReaction {
  final String reactionType;
  final int count;
  final bool userReacted;

  const ActivityReaction({
    required this.reactionType,
    required this.count,
    this.userReacted = false,
  });

  factory ActivityReaction.fromJson(Map<String, dynamic> json) {
    return ActivityReaction(
      reactionType: json['reactionType'] as String? ?? 'LIKE',
      count: json['count'] is int ? json['count'] as int : int.tryParse(json['count']?.toString() ?? '0') ?? 0,
      userReacted: json['userReacted'] as bool? ?? false,
    );
  }
}
