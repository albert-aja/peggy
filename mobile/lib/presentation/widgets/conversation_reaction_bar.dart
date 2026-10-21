import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/conversation.dart';

/// Reusable emoji reaction bar supporting 👍, ❤️, 😂, 👀
/// with active toggle states, counts, and reactor details.
class ConversationReactionBar extends StatelessWidget {
  final List<ReactionSummary> reactions;
  final Function(String emoji) onToggleReaction;
  final bool compact;

  static const List<String> defaultEmojis = ['👍', '❤️', '😂', '👀'];

  const ConversationReactionBar({
    super.key,
    required this.reactions,
    required this.onToggleReaction,
    this.compact = false,
  });

  void _showReactorsModal(BuildContext context, ReactionSummary summary) {
    if (summary.reactors.isEmpty) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Text(
                  summary.reactionType,
                  style: const TextStyle(fontSize: 22),
                ),
                const SizedBox(width: 8),
                Text(
                  'Reactions (${summary.count})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: summary.reactors.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, idx) {
                  final reactor = summary.reactors[idx];
                  return Row(
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: AppColors.darkBg.withValues(alpha: 0.1),
                        child: Text(
                          reactor.name.isNotEmpty ? reactor.name[0].toUpperCase() : '?',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkBg,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reactor.name,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          if (reactor.userCode.isNotEmpty)
                            Text(
                              reactor.userCode,
                              style: const TextStyle(fontSize: 11, color: AppColors.grey600),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: defaultEmojis.map((emoji) {
        final existingIdx = reactions.indexWhere((r) => r.reactionType == emoji);
        final summary = existingIdx != -1 ? reactions[existingIdx] : null;
        final count = summary?.count ?? 0;
        final userReacted = summary?.userReacted ?? false;

        if (compact && count == 0) {
          return const SizedBox.shrink();
        }

        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => onToggleReaction(emoji),
          onLongPress: summary != null && summary.reactors.isNotEmpty
              ? () => _showReactorsModal(context, summary)
              : null,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 6 : 8,
              vertical: compact ? 2 : 4,
            ),
            decoration: BoxDecoration(
              color: userReacted
                  ? AppColors.darkBg.withValues(alpha: 0.12)
                  : (count > 0 ? AppColors.grey100 : Colors.transparent),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: userReacted
                    ? AppColors.darkBg.withValues(alpha: 0.35)
                    : (count > 0 ? AppColors.grey300 : AppColors.grey200),
                width: userReacted ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  emoji,
                  style: TextStyle(fontSize: compact ? 12 : 14),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 4),
                  Text(
                    count.toString(),
                    style: TextStyle(
                      fontSize: compact ? 11 : 12,
                      fontWeight: userReacted ? FontWeight.bold : FontWeight.w600,
                      color: userReacted ? AppColors.darkBg : AppColors.grey700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
