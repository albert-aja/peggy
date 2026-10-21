import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/conversation.dart';

/// Reusable input field supporting @member autocomplete,
/// reply indicators, and structured mention tracking.
class MentionAutocompleteInput extends StatefulWidget {
  final TextEditingController controller;
  final List<PocketMemberCandidate> eligibleMembers;
  final String hintText;
  final bool isSending;
  final String? replyingToAuthor;
  final VoidCallback? onCancelReply;
  final Function(String text, List<int> mentionedUserIds) onSend;

  const MentionAutocompleteInput({
    super.key,
    required this.controller,
    this.eligibleMembers = const [],
    this.hintText = 'Write a comment...',
    this.isSending = false,
    this.replyingToAuthor,
    this.onCancelReply,
    required this.onSend,
  });

  @override
  State<MentionAutocompleteInput> createState() => _MentionAutocompleteInputState();
}

class _MentionAutocompleteInputState extends State<MentionAutocompleteInput> {
  final Set<int> _selectedMentionedIds = {};
  bool _showSuggestions = false;
  String _mentionQuery = '';

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    final text = widget.controller.text;
    final selection = widget.controller.selection;

    if (selection.baseOffset <= 0) {
      if (_showSuggestions) setState(() => _showSuggestions = false);
      return;
    }

    final textBeforeCursor = text.substring(0, selection.baseOffset);
    final lastAt = textBeforeCursor.lastIndexOf('@');

    if (lastAt >= 0 && (lastAt == 0 || textBeforeCursor[lastAt - 1] == ' ')) {
      final query = textBeforeCursor.substring(lastAt + 1);
      if (!query.contains(' ')) {
        setState(() {
          _showSuggestions = true;
          _mentionQuery = query.toLowerCase();
        });
        return;
      }
    }

    if (_showSuggestions) {
      setState(() => _showSuggestions = false);
    }
  }

  void _selectMember(PocketMemberCandidate member) {
    final text = widget.controller.text;
    final selection = widget.controller.selection;
    final textBeforeCursor = text.substring(0, selection.baseOffset);
    final lastAt = textBeforeCursor.lastIndexOf('@');

    if (lastAt >= 0) {
      final beforeAt = text.substring(0, lastAt);
      final afterCursor = text.substring(selection.baseOffset);
      final mentionText = '@${member.name} ';
      final newText = '$beforeAt$mentionText$afterCursor';

      _selectedMentionedIds.add(member.userId);

      widget.controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: beforeAt.length + mentionText.length),
      );
    }

    setState(() {
      _showSuggestions = false;
      _mentionQuery = '';
    });
  }

  void _triggerMentionPicker() {
    final text = widget.controller.text;
    final prefix = text.isNotEmpty && !text.endsWith(' ') ? ' @' : '@';
    widget.controller.text = '$text$prefix';
    widget.controller.selection = TextSelection.collapsed(offset: widget.controller.text.length);
    setState(() {
      _showSuggestions = true;
      _mentionQuery = '';
    });
  }

  void _handleSend() {
    final text = widget.controller.text.trim();
    if (text.isEmpty || widget.isSending) return;

    final mentionsToSend = _selectedMentionedIds.toList();
    _selectedMentionedIds.clear();
    setState(() => _showSuggestions = false);

    widget.onSend(text, mentionsToSend);
  }

  List<PocketMemberCandidate> get _filteredMembers {
    if (_mentionQuery.isEmpty) return widget.eligibleMembers;
    return widget.eligibleMembers.where((m) {
      final nameMatches = m.name.toLowerCase().contains(_mentionQuery);
      final codeMatches = m.userCode.toLowerCase().contains(_mentionQuery);
      return nameMatches || codeMatches;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Member mention auto-complete suggestions
        if (_showSuggestions && _filteredMembers.isNotEmpty)
          Container(
            constraints: const BoxConstraints(maxHeight: 180),
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
              border: Border.all(color: AppColors.grey300),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: _filteredMembers.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, idx) {
                final member = _filteredMembers[idx];
                return Material(
                  color: Colors.transparent,
                  child: ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.darkBg.withValues(alpha: 0.1),
                      child: Text(
                        member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkBg,
                        ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(
                          member.name,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        if (member.isOwner) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Owner',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      member.userCode,
                      style: const TextStyle(fontSize: 11, color: AppColors.grey600),
                    ),
                    onTap: () => _selectMember(member),
                  ),
                );
              },
            ),
          ),

        // Replying to bar
        if (widget.replyingToAuthor != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            color: AppColors.grey100,
            child: Row(
              children: [
                const Icon(Icons.reply, size: 16, color: AppColors.darkBg),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Replying to ${widget.replyingToAuthor}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                InkWell(
                  onTap: widget.onCancelReply,
                  child: const Icon(Icons.close, size: 16, color: AppColors.grey600),
                ),
              ],
            ),
          ),

        // Text input bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.white,
            border: Border(top: BorderSide(color: AppColors.grey200)),
          ),
          child: SafeArea(
            child: Row(
              children: [
                // Quick @ mention button
                IconButton(
                  icon: const Icon(Icons.alternate_email, color: AppColors.darkBg, size: 20),
                  tooltip: 'Mention member',
                  onPressed: widget.eligibleMembers.isNotEmpty ? _triggerMentionPicker : null,
                ),
                const SizedBox(width: 4),
                // Text Field
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: widget.hintText,
                      hintStyle: const TextStyle(fontSize: 13, color: AppColors.grey500),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    onSubmitted: (_) => _handleSend(),
                  ),
                ),
                const SizedBox(width: 8),
                // Send button
                FloatingActionButton.small(
                  backgroundColor: AppColors.darkBg,
                  onPressed: widget.isSending ? null : _handleSend,
                  child: widget.isSending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded, color: AppColors.accent, size: 18),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
