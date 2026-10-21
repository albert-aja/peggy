import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/support_ticket.dart';
import 'package:peggy/domain/services/support_service.dart';
import 'package:peggy/presentation/screens/support_ticket_screen.dart';

class LiveSupportChatScreen extends StatefulWidget {
  final SupportService supportService;
  final String? initialTopic;

  const LiveSupportChatScreen({
    super.key,
    required this.supportService,
    this.initialTopic,
  });

  @override
  State<LiveSupportChatScreen> createState() => _LiveSupportChatScreenState();
}

class _LiveSupportChatScreenState extends State<LiveSupportChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // Start session if not currently active
    if (!widget.supportService.isLiveChatActive) {
      widget.supportService.startLiveChat(initialTopic: widget.initialTopic);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _textController.clear();
    widget.supportService.sendLiveChatMessage(text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: widget.supportService,
      builder: (context, _) {
        final messages = widget.supportService.liveChatMessages;
        final isActive = widget.supportService.isLiveChatActive;
        final queue = widget.supportService.queuePosition;
        final isTyping = widget.supportService.isAgentTyping;

        return Scaffold(
          appBar: AppBar(
            elevation: 1,
            title: Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.teal.shade100,
                      child: const Icon(Icons.person, color: Colors.teal, size: 22),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: isActive ? Colors.green : Colors.grey,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.supportService.liveAgentName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      Text(
                        queue > 0
                            ? 'Position in queue: #$queue'
                            : (isActive ? widget.supportService.liveAgentRole : 'Session Concluded'),
                        style: TextStyle(
                          fontSize: 11,
                          color: queue > 0 ? Colors.orange : (isDark ? Colors.grey[400] : Colors.grey[600]),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              if (isActive)
                TextButton(
                  onPressed: () {
                    widget.supportService.endLiveChat();
                  },
                  child: const Text('End Chat', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          body: Column(
            children: [
              // Queue or Security Notice Banner
              if (queue > 0)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: Colors.amber.shade100,
                  child: Row(
                    children: [
                      const Icon(Icons.hourglass_top, color: Colors.amber, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Estimated wait time: < 1 minute. Connecting you with a specialist...',
                          style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
                        ),
                      ),
                    ],
                  ),
                ),

              // Chat Messages Stream
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: messages.length,
                  itemBuilder: (context, idx) {
                    final msg = messages[idx];
                    return _buildLiveMessageBubble(msg, isDark);
                  },
                ),
              ),

              // Animated Typing Indicator
              if (isTyping) _buildTypingIndicator(isDark),

              // Input Bar
              _buildInputArea(isActive, isDark),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLiveMessageBubble(TicketMessage msg, bool isDark) {
    final isSystem = msg.senderName == 'System';
    if (isSystem) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            msg.message,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final isStaff = msg.isStaff;
    final timeStr = DateFormat('HH:mm').format(msg.timestamp);

    return Align(
      alignment: isStaff ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.76,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isStaff
              ? (isDark ? const Color(0xFF282E3E) : Colors.grey.shade100)
              : Theme.of(context).primaryColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isStaff ? 2 : 16),
            bottomRight: Radius.circular(isStaff ? 16 : 2),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              isStaff ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          children: [
            Text(
              msg.message,
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                color: isStaff
                    ? (isDark ? Colors.white : Colors.black87)
                    : Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  timeStr,
                  style: TextStyle(
                    fontSize: 10,
                    color: isStaff ? Colors.grey : Colors.white70,
                  ),
                ),
                if (!isStaff) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.done_all, size: 12, color: Colors.white70),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicator(bool isDark) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(left: 16, bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF282E3E) : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${widget.supportService.liveAgentName} is typing',
              style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.teal),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: Colors.teal.shade400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea(bool isActive, bool isDark) {
    if (!isActive) {
      return Container(
        padding: const EdgeInsets.all(16),
        color: isDark ? const Color(0xFF1E222D) : Colors.grey.shade100,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Chat ended. Need further investigation?', style: TextStyle(fontSize: 12)),
            TextButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SupportTicketScreen(supportService: widget.supportService),
                  ),
                );
              },
              child: const Text('Open Formal Ticket'),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E222D) : Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _textController,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Type your message to ${widget.supportService.liveAgentName}...',
                  hintStyle: const TextStyle(fontSize: 13),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF2A3040) : Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _sendMessage,
              icon: const Icon(Icons.send_rounded, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
