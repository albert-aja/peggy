import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/conversation.dart';

/// Domain service for Pocket Group conversational interactions:
/// transaction conversations, group discussions, 1-level replies,
/// structured member mentions, and emoji reactions.
class ConversationService {
  static final ConversationService _instance = ConversationService._internal();
  final ApiDataService _api = ApiDataService();

  factory ConversationService() => _instance;
  ConversationService._internal();

  /// Retrieve conversation thread and reactions for a transaction.
  Future<Conversation> getTransactionConversation(dynamic transactionId) async {
    final raw = await _api.getTransactionConversation(transactionId);
    return Conversation.fromJson(raw);
  }

  /// Add a comment or reply to a transaction.
  Future<ConversationComment> addTransactionComment(
    dynamic transactionId,
    String content, {
    int? parentId,
    List<int>? mentionedUserIds,
  }) async {
    final raw = await _api.addTransactionComment(
      transactionId,
      content,
      parentId: parentId,
      mentionedUserIds: mentionedUserIds,
    );
    return ConversationComment.fromJson(raw);
  }

  /// Toggle/change reaction on a transaction.
  Future<ReactionSummary> toggleTransactionReaction(dynamic transactionId, String reactionType) async {
    final raw = await _api.toggleTransactionReaction(transactionId, reactionType);
    return ReactionSummary.fromJson(raw);
  }

  /// Retrieve general discussion messages and replies in a Pocket Group.
  Future<Conversation> getPocketDiscussion(dynamic pocketId, {int page = 1, int size = 50}) async {
    final raw = await _api.getPocketDiscussion(pocketId, page: page, size: size);
    return Conversation.fromJson(raw);
  }

  /// Post a general discussion topic/message in a Pocket Group.
  Future<ConversationComment> postPocketDiscussion(
    dynamic pocketId,
    String content, {
    int? parentId,
    List<int>? mentionedUserIds,
  }) async {
    final raw = await _api.postPocketDiscussion(
      pocketId,
      content,
      parentId: parentId,
      mentionedUserIds: mentionedUserIds,
    );
    return ConversationComment.fromJson(raw);
  }

  /// Reply directly to any comment or discussion message.
  Future<ConversationComment> addReply(
    int commentId,
    String content, {
    List<int>? mentionedUserIds,
  }) async {
    final raw = await _api.addCommentReply(
      commentId,
      content,
      mentionedUserIds: mentionedUserIds,
    );
    return ConversationComment.fromJson(raw);
  }

  /// Soft-delete a comment or reply.
  Future<void> deleteComment(int commentId) async {
    await _api.deleteComment(commentId);
  }

  /// Toggle reaction on a comment or reply.
  Future<ReactionSummary> toggleCommentReaction(int commentId, String reactionType) async {
    final raw = await _api.toggleCommentReaction(commentId, reactionType);
    return ReactionSummary.fromJson(raw);
  }

  /// List eligible Pocket Group members for mention autocompletion.
  Future<List<PocketMemberCandidate>> getPocketMembers(dynamic pocketId) async {
    final raw = await _api.getPocketMembers(pocketId);
    return raw.map((e) => PocketMemberCandidate.fromJson(e)).toList();
  }
}
