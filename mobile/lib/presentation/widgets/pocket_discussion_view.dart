import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/conversation.dart';
import 'package:peggy/domain/services/conversation_service.dart';
import 'package:peggy/presentation/widgets/conversation_comment_card.dart';
import 'package:peggy/presentation/widgets/mention_autocomplete_input.dart';

/// General Pocket Group Discussion view, providing a shared conversation space
/// for topics that aren't tied to a specific transaction (budgets, plans, supplies, etc.).
class PocketDiscussionView extends StatefulWidget {
  final dynamic pocketId;
  final bool autoFetch;

  const PocketDiscussionView({
    super.key,
    required this.pocketId,
    this.autoFetch = true,
  });

  @override
  State<PocketDiscussionView> createState() => _PocketDiscussionViewState();
}

class _PocketDiscussionViewState extends State<PocketDiscussionView> {
  final ConversationService _service = ConversationService();
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  Conversation? _conversation;
  List<PocketMemberCandidate> _eligibleMembers = [];
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;

  ConversationComment? _replyingTo;

  @override
  void initState() {
    super.initState();
    if (widget.autoFetch) {
      _loadDiscussion();
    } else {
      _isLoading = false;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadDiscussion() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final conv = await _service.getPocketDiscussion(widget.pocketId);
      List<PocketMemberCandidate> members = [];
      try {
        members = await _service.getPocketMembers(widget.pocketId);
      } catch (_) {}

      if (mounted) {
        setState(() {
          _conversation = conv;
          _eligibleMembers = members;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleToggleReaction(ConversationComment targetComment, String emoji) async {
    try {
      final updatedSummary = await _service.toggleCommentReaction(targetComment.id, emoji);
      if (mounted && _conversation != null) {
        setState(() {
          List<ReactionSummary> updateSummaryList(List<ReactionSummary> list) {
            final res = List<ReactionSummary>.from(list);
            final idx = res.indexWhere((r) => r.reactionType == emoji);
            if (idx != -1) {
              if (updatedSummary.count > 0) {
                res[idx] = updatedSummary;
              } else {
                res.removeAt(idx);
              }
            } else if (updatedSummary.count > 0) {
              res.add(updatedSummary);
            }
            return res;
          }

          final updatedComments = _conversation!.comments.map((c) {
            if (c.id == targetComment.id) {
              return c.copyWith(reactions: updateSummaryList(c.reactions));
            }
            final updatedReplies = c.replies.map((reply) {
              if (reply.id == targetComment.id) {
                return reply.copyWith(reactions: updateSummaryList(reply.reactions));
              }
              return reply;
            }).toList();
            return c.copyWith(replies: updatedReplies);
          }).toList();

          _conversation = Conversation(
            targetType: _conversation!.targetType,
            targetId: _conversation!.targetId,
            pocketId: _conversation!.pocketId,
            comments: updatedComments,
            reactions: _conversation!.reactions,
            totalCommentsCount: _conversation!.totalCommentsCount,
          );
        });
      }
    } catch (_) {}
  }

  Future<void> _handleDeleteComment(ConversationComment comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Message'),
        content: const Text('Are you sure you want to delete this message?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.expenseRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _service.deleteComment(comment.id);
      _loadDiscussion();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete message: $e')),
        );
      }
    }
  }

  Future<void> _handleSend(String text, List<int> mentionedUserIds) async {
    setState(() => _isSending = true);

    try {
      final parentId = _replyingTo?.id;
      final newComment = await _service.postPocketDiscussion(
        widget.pocketId,
        text,
        parentId: parentId,
        mentionedUserIds: mentionedUserIds,
      );

      _textController.clear();
      if (mounted) {
        setState(() {
          _isSending = false;
          _replyingTo = null;

          if (_conversation != null) {
            final updatedComments = List<ConversationComment>.from(_conversation!.comments);
            if (parentId != null) {
              final pIdx = updatedComments.indexWhere((c) => c.id == parentId);
              if (pIdx != -1) {
                final replies = List<ConversationComment>.from(updatedComments[pIdx].replies)..add(newComment);
                updatedComments[pIdx] = updatedComments[pIdx].copyWith(
                  replies: replies,
                  repliesCount: replies.length,
                );
              }
            } else {
              updatedComments.add(newComment);
            }

            _conversation = Conversation(
              targetType: _conversation!.targetType,
              targetId: _conversation!.targetId,
              pocketId: _conversation!.pocketId,
              comments: updatedComments,
              reactions: _conversation!.reactions,
              totalCommentsCount: _conversation!.totalCommentsCount + 1,
            );
          }
        });

        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent + 80,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to post discussion message: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && (_conversation?.comments.isEmpty ?? true)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.expenseRed),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _loadDiscussion, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Discussion message list
        Expanded(
          child: (_conversation?.comments.isEmpty ?? true)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.forum_outlined, size: 56, color: Colors.grey[400]),
                        const SizedBox(height: 12),
                        const Text(
                          'No discussions yet',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Start a conversation about shared budgets, supplies, or group plans.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey[600], fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadDiscussion,
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: _conversation!.comments.length,
                    separatorBuilder: (_, __) => const Divider(height: 14),
                    itemBuilder: (ctx, idx) {
                      final item = _conversation!.comments[idx];
                      return ConversationCommentCard(
                        comment: item,
                        onReply: (c) => setState(() => _replyingTo = c),
                        onToggleReaction: _handleToggleReaction,
                        onDelete: _handleDeleteComment,
                      );
                    },
                  ),
                ),
        ),

        // Mention-enabled input bar
        MentionAutocompleteInput(
          controller: _textController,
          eligibleMembers: _eligibleMembers,
          hintText: _replyingTo != null ? 'Reply to discussion...' : 'Start a discussion topic...',
          isSending: _isSending,
          replyingToAuthor: _replyingTo?.authorName,
          onCancelReply: () => setState(() => _replyingTo = null),
          onSend: _handleSend,
        ),
      ],
    );
  }
}
