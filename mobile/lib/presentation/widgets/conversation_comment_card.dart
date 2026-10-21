import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/conversation.dart';
import 'package:peggy/presentation/widgets/conversation_reaction_bar.dart';

/// Renders a comment (or 1-level nested reply) with structured mention formatting,
/// deleted comment preservation, and emoji reaction support.
class ConversationCommentCard extends StatelessWidget {
  final ConversationComment comment;
  final bool isReply;
  final Function(ConversationComment) onReply;
  final Function(ConversationComment, String emoji) onToggleReaction;
  final Function(ConversationComment)? onDelete;

  const ConversationCommentCard({
    super.key,
    required this.comment,
    this.isReply = false,
    required this.onReply,
    required this.onToggleReaction,
    this.onDelete,
  });

  Widget _buildFormattedContent(String text, List<CommentMention> mentions) {
    if (comment.isDeleted) {
      return Text(
        comment.content,
        style: const TextStyle(
          fontSize: 13,
          fontStyle: FontStyle.italic,
          color: AppColors.grey500,
        ),
      );
    }

    if (!text.contains('@')) {
      return Text(
        text,
        style: const TextStyle(fontSize: 13, color: AppColors.black, height: 1.3),
      );
    }

    final words = text.split(' ');
    final spans = <InlineSpan>[];

    for (var i = 0; i < words.length; i++) {
      final word = words[i];
      final isMention = word.startsWith('@') && word.length > 1;

      if (isMention) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(
                color: AppColors.darkBg.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                word,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBg,
                ),
              ),
            ),
          ),
        );
      } else {
        spans.add(TextSpan(
          text: '$word ',
          style: const TextStyle(fontSize: 13, color: AppColors.black, height: 1.3),
        ));
      }
    }

    return Text.rich(TextSpan(children: spans));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: isReply ? 36.0 : 0.0,
        top: 6.0,
        bottom: 6.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Author Avatar
              CircleAvatar(
                radius: isReply ? 12 : 15,
                backgroundColor: comment.isDeleted
                    ? AppColors.grey300
                    : AppColors.darkBg.withValues(alpha: 0.12),
                child: Text(
                  comment.isDeleted
                      ? '?'
                      : (comment.authorName.isNotEmpty
                          ? comment.authorName[0].toUpperCase()
                          : 'U'),
                  style: TextStyle(
                    fontSize: isReply ? 10 : 12,
                    fontWeight: FontWeight.bold,
                    color: comment.isDeleted ? AppColors.grey600 : AppColors.darkBg,
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Comment Bubble
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: comment.isDeleted ? AppColors.grey50 : AppColors.grey100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: comment.isDeleted ? AppColors.grey300 : AppColors.grey200,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Author row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text(
                                comment.authorName,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                  color: comment.isDeleted ? AppColors.grey600 : AppColors.black,
                                ),
                              ),
                              if (comment.authorUserCode.isNotEmpty && !comment.isDeleted) ...[
                                const SizedBox(width: 6),
                                Text(
                                  comment.authorUserCode,
                                  style: const TextStyle(fontSize: 10, color: AppColors.grey500),
                                ),
                              ],
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                comment.timeAgo,
                                style: const TextStyle(fontSize: 10, color: AppColors.grey600),
                              ),
                              if (!comment.isDeleted && onDelete != null) ...[
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: () => onDelete?.call(comment),
                                  child: const Icon(Icons.delete_outline, size: 14, color: AppColors.grey500),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Content
                      _buildFormattedContent(comment.content, comment.mentions),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Actions & Reaction Bar (if active)
          if (!comment.isDeleted)
            Padding(
              padding: EdgeInsets.only(left: isReply ? 32.0 : 38.0, top: 4.0),
              child: Row(
                children: [
                  // Quick Reactions
                  ConversationReactionBar(
                    compact: true,
                    reactions: comment.reactions,
                    onToggleReaction: (emoji) => onToggleReaction(comment, emoji),
                  ),
                  const SizedBox(width: 8),
                  // Reply action button
                  if (!isReply)
                    InkWell(
                      borderRadius: BorderRadius.circular(4),
                      onTap: () => onReply(comment),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        child: Text(
                          'Reply',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkBg,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // 1-Level Nested Replies
          if (comment.replies.isNotEmpty) ...[
            const SizedBox(height: 2),
            ...comment.replies.map(
              (reply) => ConversationCommentCard(
                comment: reply,
                isReply: true,
                onReply: onReply,
                onToggleReaction: onToggleReaction,
                onDelete: onDelete,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
