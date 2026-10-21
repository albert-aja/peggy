import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/conversation.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/conversation_service.dart';
import 'package:peggy/presentation/widgets/conversation_comment_card.dart';
import 'package:peggy/presentation/widgets/conversation_reaction_bar.dart';
import 'package:peggy/presentation/widgets/mention_autocomplete_input.dart';

/// Modal bottom sheet providing the conversational interaction system
/// attached directly to a specific transaction (questions, clarifications, reactions, replies).
class TransactionConversationSheet extends StatefulWidget {
  final Transaction transaction;

  const TransactionConversationSheet({
    super.key,
    required this.transaction,
  });

  static Future<void> show(BuildContext context, {required Transaction transaction}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => TransactionConversationSheet(transaction: transaction),
    );
  }

  @override
  State<TransactionConversationSheet> createState() => _TransactionConversationSheetState();
}

class _TransactionConversationSheetState extends State<TransactionConversationSheet> {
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
    _loadData();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final conv = await _service.getTransactionConversation(widget.transaction.id);
      List<PocketMemberCandidate> members = [];
      if (widget.transaction.pocketId != null) {
        try {
          members = await _service.getPocketMembers(widget.transaction.pocketId!);
        } catch (_) {}
      }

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

  Future<void> _handleToggleTransactionReaction(String emoji) async {
    try {
      final updatedSummary = await _service.toggleTransactionReaction(widget.transaction.id, emoji);
      if (mounted && _conversation != null) {
        setState(() {
          final updatedReactions = List<ReactionSummary>.from(_conversation!.reactions);
          final idx = updatedReactions.indexWhere((r) => r.reactionType == emoji);

          if (idx != -1) {
            if (updatedSummary.count > 0) {
              updatedReactions[idx] = updatedSummary;
            } else {
              updatedReactions.removeAt(idx);
            }
          } else if (updatedSummary.count > 0) {
            updatedReactions.add(updatedSummary);
          }

          _conversation = Conversation(
            targetType: _conversation!.targetType,
            targetId: _conversation!.targetId,
            pocketId: _conversation!.pocketId,
            comments: _conversation!.comments,
            reactions: updatedReactions,
            totalCommentsCount: _conversation!.totalCommentsCount,
          );
        });
      }
    } catch (_) {}
  }

  Future<void> _handleToggleCommentReaction(ConversationComment targetComment, String emoji) async {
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
        title: const Text('Delete Comment'),
        content: const Text('Are you sure you want to delete this comment?'),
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
      _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete comment: $e')),
        );
      }
    }
  }

  Future<void> _handleSend(String text, List<int> mentionedUserIds) async {
    setState(() => _isSending = true);

    try {
      final parentId = _replyingTo?.id;
      final newComment = await _service.addTransactionComment(
        widget.transaction.id,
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

        // Scroll to bottom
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
          SnackBar(content: Text('Failed to send comment: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isIncome = widget.transaction.type == TransactionType.income;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      margin: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.grey300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Transaction summary header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: (isIncome ? AppColors.incomeGreen : AppColors.expenseRed).withValues(alpha: 0.12),
                  child: Icon(
                    isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                    color: isIncome ? AppColors.incomeGreen : AppColors.expenseRed,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.transaction.title.isNotEmpty ? widget.transaction.title : 'Transaction',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('MMM dd, yyyy').format(widget.transaction.date),
                        style: const TextStyle(fontSize: 12, color: AppColors.grey600),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isIncome ? '+' : '-'} ${widget.transaction.amount.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isIncome ? AppColors.incomeGreen : AppColors.expenseRed,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.transaction.category,
                      style: const TextStyle(fontSize: 11, color: AppColors.grey500),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Transaction Reactions Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                const Text(
                  'React:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.grey600),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ConversationReactionBar(
                    reactions: _conversation?.reactions ?? [],
                    onToggleReaction: _handleToggleTransactionReaction,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Comments & Replies List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error_outline, size: 40, color: AppColors.expenseRed),
                              const SizedBox(height: 8),
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 8),
                              ElevatedButton(onPressed: _loadData, child: const Text('Retry')),
                            ],
                          ),
                        ),
                      )
                    : (_conversation?.comments.isEmpty ?? true)
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey[400]),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'No comments yet',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Ask questions, clarify costs, or collaborate on this transaction.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: _scrollController,
                            padding: const EdgeInsets.all(16),
                            itemCount: _conversation!.comments.length,
                            separatorBuilder: (_, __) => const Divider(height: 12),
                            itemBuilder: (ctx, idx) {
                              final comment = _conversation!.comments[idx];
                              return ConversationCommentCard(
                                comment: comment,
                                onReply: (c) {
                                  setState(() {
                                    _replyingTo = c;
                                  });
                                },
                                onToggleReaction: (c, emoji) => _handleToggleCommentReaction(c, emoji),
                                onDelete: (c) => _handleDeleteComment(c),
                              );
                            },
                          ),
          ),

          // Mention-enabled comment input bar
          MentionAutocompleteInput(
            controller: _textController,
            eligibleMembers: _eligibleMembers,
            hintText: _replyingTo != null ? 'Write a reply...' : 'Comment on transaction...',
            isSending: _isSending,
            replyingToAuthor: _replyingTo?.authorName,
            onCancelReply: () => setState(() => _replyingTo = null),
            onSend: _handleSend,
          ),
        ],
      ),
    );
  }
}
