/// Models for Pocket Group Conversational Interactions:
/// Transaction conversations, Group discussions, comments, 1-level replies,
/// structured member mentions, and emoji reactions.

class Conversation {
  final String targetType;
  final int targetId;
  final int? pocketId;
  final List<ConversationComment> comments;
  final List<ReactionSummary> reactions;
  final int totalCommentsCount;

  const Conversation({
    required this.targetType,
    required this.targetId,
    this.pocketId,
    this.comments = const [],
    this.reactions = const [],
    this.totalCommentsCount = 0,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final rawComments = json['comments'] as List<dynamic>? ?? [];
    final comments = rawComments
        .whereType<Map<String, dynamic>>()
        .map((e) => ConversationComment.fromJson(e))
        .toList();

    final rawReactions = json['reactions'] as List<dynamic>? ?? [];
    final reactions = rawReactions
        .whereType<Map<String, dynamic>>()
        .map((e) => ReactionSummary.fromJson(e))
        .toList();

    return Conversation(
      targetType: json['targetType'] as String? ?? 'TRANSACTION',
      targetId: json['targetId'] is int
          ? json['targetId'] as int
          : int.tryParse(json['targetId']?.toString() ?? '0') ?? 0,
      pocketId: json['pocketId'] != null ? int.tryParse(json['pocketId'].toString()) : null,
      comments: comments,
      reactions: reactions,
      totalCommentsCount: json['totalCommentsCount'] is int
          ? json['totalCommentsCount'] as int
          : int.tryParse(json['totalCommentsCount']?.toString() ?? '0') ?? comments.length,
    );
  }
}

class ConversationComment {
  final int id;
  final String targetType;
  final int targetId;
  final int? pocketId;
  final int? parentId;
  final int authorUserId;
  final String authorName;
  final String authorUserCode;
  final String? authorAvatarUrl;
  final String content;
  final bool isDeleted;
  final DateTime createdAt;
  final List<ReactionSummary> reactions;
  final List<CommentMention> mentions;
  final List<ConversationComment> replies;
  final int repliesCount;

  const ConversationComment({
    required this.id,
    required this.targetType,
    required this.targetId,
    this.pocketId,
    this.parentId,
    required this.authorUserId,
    required this.authorName,
    required this.authorUserCode,
    this.authorAvatarUrl,
    required this.content,
    this.isDeleted = false,
    required this.createdAt,
    this.reactions = const [],
    this.mentions = const [],
    this.replies = const [],
    this.repliesCount = 0,
  });

  factory ConversationComment.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic v) {
      if (v == null) return DateTime.now();
      if (v is DateTime) return v;
      return DateTime.tryParse(v.toString()) ?? DateTime.now();
    }

    final rawReplies = json['replies'] as List<dynamic>? ?? [];
    final replies = rawReplies
        .whereType<Map<String, dynamic>>()
        .map((e) => ConversationComment.fromJson(e))
        .toList();

    final rawReactions = json['reactions'] as List<dynamic>? ?? [];
    final reactions = rawReactions
        .whereType<Map<String, dynamic>>()
        .map((e) => ReactionSummary.fromJson(e))
        .toList();

    final rawMentions = json['mentions'] as List<dynamic>? ?? [];
    final mentions = rawMentions
        .whereType<Map<String, dynamic>>()
        .map((e) => CommentMention.fromJson(e))
        .toList();

    return ConversationComment(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      targetType: json['targetType'] as String? ?? 'TRANSACTION',
      targetId: json['targetId'] is int
          ? json['targetId'] as int
          : int.tryParse(json['targetId']?.toString() ?? '0') ?? 0,
      pocketId: json['pocketId'] != null ? int.tryParse(json['pocketId'].toString()) : null,
      parentId: json['parentId'] != null ? int.tryParse(json['parentId'].toString()) : null,
      authorUserId: json['authorUserId'] is int
          ? json['authorUserId'] as int
          : int.tryParse(json['authorUserId']?.toString() ?? '0') ?? 0,
      authorName: json['authorName'] as String? ?? 'User ${json['authorUserId']}',
      authorUserCode: json['authorUserCode'] as String? ?? 'US-${json['authorUserId']}',
      authorAvatarUrl: json['authorAvatarUrl'] as String?,
      content: json['content'] as String? ?? '',
      isDeleted: json['deleted'] == true || json['deleted'] == 1,
      createdAt: parseDate(json['createdAt']),
      reactions: reactions,
      mentions: mentions,
      replies: replies,
      repliesCount: json['repliesCount'] is int
          ? json['repliesCount'] as int
          : int.tryParse(json['repliesCount']?.toString() ?? '0') ?? replies.length,
    );
  }

  ConversationComment copyWith({
    int? id,
    String? targetType,
    int? targetId,
    int? pocketId,
    int? parentId,
    int? authorUserId,
    String? authorName,
    String? authorUserCode,
    String? authorAvatarUrl,
    String? content,
    bool? isDeleted,
    DateTime? createdAt,
    List<ReactionSummary>? reactions,
    List<CommentMention>? mentions,
    List<ConversationComment>? replies,
    int? repliesCount,
  }) {
    return ConversationComment(
      id: id ?? this.id,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      pocketId: pocketId ?? this.pocketId,
      parentId: parentId ?? this.parentId,
      authorUserId: authorUserId ?? this.authorUserId,
      authorName: authorName ?? this.authorName,
      authorUserCode: authorUserCode ?? this.authorUserCode,
      authorAvatarUrl: authorAvatarUrl ?? this.authorAvatarUrl,
      content: content ?? this.content,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      reactions: reactions ?? this.reactions,
      mentions: mentions ?? this.mentions,
      replies: replies ?? this.replies,
      repliesCount: repliesCount ?? this.repliesCount,
    );
  }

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

class ReactionSummary {
  final String reactionType;
  final int count;
  final bool userReacted;
  final List<Reactor> reactors;

  const ReactionSummary({
    required this.reactionType,
    required this.count,
    this.userReacted = false,
    this.reactors = const [],
  });

  factory ReactionSummary.fromJson(Map<String, dynamic> json) {
    final rawReactors = json['reactors'] as List<dynamic>? ?? [];
    final reactors = rawReactors
        .whereType<Map<String, dynamic>>()
        .map((e) => Reactor.fromJson(e))
        .toList();

    return ReactionSummary(
      reactionType: json['reactionType'] as String? ?? '👍',
      count: json['count'] is int ? json['count'] as int : int.tryParse(json['count']?.toString() ?? '0') ?? 0,
      userReacted: json['userReacted'] as bool? ?? false,
      reactors: reactors,
    );
  }
}

class Reactor {
  final int userId;
  final String name;
  final String userCode;
  final String? avatarUrl;

  const Reactor({
    required this.userId,
    required this.name,
    required this.userCode,
    this.avatarUrl,
  });

  factory Reactor.fromJson(Map<String, dynamic> json) {
    return Reactor(
      userId: json['userId'] is int ? json['userId'] as int : int.tryParse(json['userId']?.toString() ?? '0') ?? 0,
      name: json['name'] as String? ?? 'User',
      userCode: json['userCode'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
    );
  }
}

class CommentMention {
  final int userId;
  final String username;
  final int? startIndex;
  final int? endIndex;

  const CommentMention({
    required this.userId,
    required this.username,
    this.startIndex,
    this.endIndex,
  });

  factory CommentMention.fromJson(Map<String, dynamic> json) {
    return CommentMention(
      userId: json['userId'] is int ? json['userId'] as int : int.tryParse(json['userId']?.toString() ?? '0') ?? 0,
      username: json['username'] as String? ?? '@user',
      startIndex: json['startIndex'] != null ? int.tryParse(json['startIndex'].toString()) : null,
      endIndex: json['endIndex'] != null ? int.tryParse(json['endIndex'].toString()) : null,
    );
  }
}

class PocketMemberCandidate {
  final int userId;
  final String name;
  final String userCode;
  final String? email;
  final String? avatarUrl;
  final String role;
  final bool isOwner;

  const PocketMemberCandidate({
    required this.userId,
    required this.name,
    required this.userCode,
    this.email,
    this.avatarUrl,
    required this.role,
    this.isOwner = false,
  });

  factory PocketMemberCandidate.fromJson(Map<String, dynamic> json) {
    return PocketMemberCandidate(
      userId: json['userId'] is int ? json['userId'] as int : int.tryParse(json['userId']?.toString() ?? '0') ?? 0,
      name: json['name'] as String? ?? 'Member',
      userCode: json['userCode'] as String? ?? 'US',
      email: json['email'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      role: json['role'] as String? ?? 'Member',
      isOwner: json['isOwner'] as bool? ?? false,
    );
  }
}
