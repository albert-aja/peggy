import 'dart:async';
import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/pocket_activity.dart';
import 'package:peggy/domain/services/pocket_activity_service.dart';

/// Interactive activity feed, timeline events, and in-pocket chat discussion component.
class PocketActivityFeedView extends StatefulWidget {
  final dynamic pocketId;
  final bool autoFetch;

  const PocketActivityFeedView({
    super.key,
    required this.pocketId,
    this.autoFetch = true,
  });

  @override
  State<PocketActivityFeedView> createState() => _PocketActivityFeedViewState();
}

class _PocketActivityFeedViewState extends State<PocketActivityFeedView> {
  final PocketActivityService _service = PocketActivityService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  StreamSubscription<PocketActivity>? _streamSubscription;
  List<PocketActivity> _activities = [];
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.autoFetch) {
      _loadActivities();
    } else {
      _isLoading = false;
    }
  }

  void _startStreamSubscription() {
    if (!widget.autoFetch) return;
    _streamSubscription?.cancel();
    _streamSubscription = _service.streamActivities(widget.pocketId).listen(
      (incoming) {
        if (!mounted) return;
        setState(() {
          final index = _activities.indexWhere((a) => a.id == incoming.id);
          if (index >= 0) {
            _activities[index] = incoming;
          } else {
            _activities.insert(0, incoming);
          }
        });
      },
      onError: (_) {
        // Stream disconnect or network retry handled silently
      },
    );
  }

  @override
  void dispose() {
    _streamSubscription?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadActivities() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await _service.getPocketActivities(widget.pocketId);
      if (mounted) {
        setState(() {
          _activities = list;
          _isLoading = false;
        });
        _startStreamSubscription();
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

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);

    try {
      final newActivity = await _service.postMessage(widget.pocketId, text);
      _messageController.clear();
      if (mounted) {
        setState(() {
          _activities.insert(0, newActivity);
          _isSending = false;
        });
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send message: $e'),
            backgroundColor: AppColors.expenseRed,
          ),
        );
      }
    }
  }

  Future<void> _toggleReaction(PocketActivity activity, String reactionType) async {
    try {
      final res = await _service.toggleReaction(activity.id, reactionType);
      if (mounted) {
        setState(() {
          final idx = _activities.indexWhere((a) => a.id == activity.id);
          if (idx != -1) {
            final existingReactions = List<ActivityReaction>.from(_activities[idx].reactions);
            final rIdx = existingReactions.indexWhere((r) => r.reactionType == reactionType);
            if (rIdx != -1) {
              if (res.count > 0) {
                existingReactions[rIdx] = res;
              } else {
                existingReactions.removeAt(rIdx);
              }
            } else if (res.count > 0) {
              existingReactions.add(res);
            }
            _activities[idx] = _activities[idx].copyWith(reactions: existingReactions);
          }
        });
      }
    } catch (_) {
      // Gracefully ignore network errors on reactions
    }
  }

  void _showCommentsModal(PocketActivity activity) {
    final commentController = TextEditingController();
    bool isPosting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          final comments = activity.comments;

          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.75,
            ),
            margin: EdgeInsets.only(bottom: bottomInset),
            decoration: const BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // Modal Handle
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.grey300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Discussion (${comments.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: comments.isEmpty
                      ? const Center(
                          child: Text(
                            'No replies yet. Start the conversation!',
                            style: TextStyle(color: AppColors.grey600, fontSize: 13),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: comments.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (ctx, idx) {
                            final c = comments[idx];
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: AppColors.darkBg.withOpacity(0.1),
                                  child: Text(
                                    c.authorName.isNotEmpty ? c.authorName[0].toUpperCase() : '?',
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkBg),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.grey100,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              c.authorName,
                                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                                            ),
                                            Text(
                                              '${c.createdAt.hour.toString().padLeft(2, '0')}:${c.createdAt.minute.toString().padLeft(2, '0')}',
                                              style: const TextStyle(fontSize: 10, color: AppColors.grey600),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(c.content, style: const TextStyle(fontSize: 13)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                ),
                // Comment input
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    border: Border(top: BorderSide(color: AppColors.grey200)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: commentController,
                          decoration: InputDecoration(
                            hintText: 'Add a reply...',
                            hintStyle: const TextStyle(fontSize: 13),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: isPosting
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.send, color: AppColors.darkBg),
                        onPressed: isPosting
                            ? null
                            : () async {
                                final text = commentController.text.trim();
                                if (text.isEmpty) return;
                                setModalState(() => isPosting = true);
                                try {
                                  final newComment = await _service.addComment(activity.id, text);
                                  commentController.clear();
                                  setModalState(() {
                                    isPosting = false;
                                  });
                                  setState(() {
                                    final aIdx = _activities.indexWhere((a) => a.id == activity.id);
                                    if (aIdx != -1) {
                                      final updatedComments = List<ActivityComment>.from(_activities[aIdx].comments)..add(newComment);
                                      _activities[aIdx] = _activities[aIdx].copyWith(comments: updatedComments);
                                    }
                                  });
                                } catch (_) {
                                  setModalState(() => isPosting = false);
                                }
                              },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _setActivitiesForTesting(List<PocketActivity> list) {
    setState(() {
      _activities = list;
      _isLoading = false;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _activities.isEmpty) {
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
              ElevatedButton(onPressed: _loadActivities, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Live Sync Active Indicator
        if (_streamSubscription != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Live Sync Active',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Feed & Chat List
        Expanded(
          child: _activities.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.forum_outlined, size: 56, color: Colors.grey[400]),
                      const SizedBox(height: 12),
                      const Text(
                        'No activity yet',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Messages, allocations, and member events will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadActivities,
                  child: ListView.builder(
                    controller: _scrollController,
                    reverse: false,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: _activities.length,
                    itemBuilder: (ctx, idx) {
                      final item = _activities[idx];
                      return _buildActivityCard(item);
                    },
                  ),
                ),
        ),

        // Message input bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 6,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Message collaborators...',
                      hintStyle: const TextStyle(fontSize: 13, color: AppColors.grey500),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                FloatingActionButton.small(
                  backgroundColor: AppColors.darkBg,
                  onPressed: _isSending ? null : _sendMessage,
                  child: _isSending
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2))
                      : const Icon(Icons.send_rounded, color: AppColors.accent, size: 18),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityCard(PocketActivity item) {
    if (item.isChatMessage) {
      return _buildChatBubble(item);
    } else {
      return _buildTimelineEventCard(item);
    }
  }

  Widget _buildChatBubble(PocketActivity item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.darkBg.withOpacity(0.12),
            child: Text(
              item.actorName.isNotEmpty ? item.actorName[0].toUpperCase() : '?',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.darkBg),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      item.actorName,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      item.timeAgo,
                      style: const TextStyle(fontSize: 11, color: AppColors.grey600),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.grey100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    item.content,
                    style: const TextStyle(fontSize: 14, height: 1.3),
                  ),
                ),
                const SizedBox(height: 4),
                _buildReactionsAndReplyBar(item),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineEventCard(PocketActivity item) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.grey200),
      ),
      color: AppColors.grey50,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bolt, size: 16, color: AppColors.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    item.content.isNotEmpty ? item.content : '${item.actorName} performed ${item.eventType}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
                Text(item.timeAgo, style: const TextStyle(fontSize: 11, color: AppColors.grey600)),
              ],
            ),
            const SizedBox(height: 4),
            _buildReactionsAndReplyBar(item),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionsAndReplyBar(PocketActivity item) {
    return Row(
      children: [
        // Quick reaction buttons
        _buildReactionChip(item, 'LIKE', '👍'),
        const SizedBox(width: 4),
        _buildReactionChip(item, 'HEART', '❤️'),
        const SizedBox(width: 4),
        _buildReactionChip(item, 'CLAP', '👏'),
        const Spacer(),
        // Discussion reply button
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => _showCommentsModal(item),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble_outline, size: 14, color: AppColors.grey600),
                const SizedBox(width: 4),
                Text(
                  item.comments.isEmpty ? 'Reply' : '${item.comments.length}',
                  style: const TextStyle(fontSize: 11, color: AppColors.grey600, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReactionChip(PocketActivity item, String reactionType, String emoji) {
    final r = item.reactions.firstWhere(
      (r) => r.reactionType == reactionType,
      orElse: () => ActivityReaction(reactionType: reactionType, count: 0, userReacted: false),
    );

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _toggleReaction(item, reactionType),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: r.userReacted ? AppColors.accent.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: r.userReacted ? AppColors.accent : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 12)),
            if (r.count > 0) ...[
              const SizedBox(width: 2),
              Text(
                '${r.count}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: r.userReacted ? AppColors.darkBg : AppColors.grey700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
