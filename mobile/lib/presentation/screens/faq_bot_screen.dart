import 'package:flutter/material.dart';
import 'package:peggy/data/models/support_ticket.dart';
import 'package:peggy/domain/services/support_service.dart';
import 'package:peggy/presentation/screens/live_support_chat_screen.dart';
import 'package:peggy/presentation/screens/support_ticket_screen.dart';
import 'package:peggy/presentation/widgets/voice_support_call_sheet.dart';

class FaqBotScreen extends StatefulWidget {
  final SupportService supportService;

  const FaqBotScreen({
    super.key,
    required this.supportService,
  });

  @override
  State<FaqBotScreen> createState() => _FaqBotScreenState();
}

class _FaqBotScreenState extends State<FaqBotScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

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

  void _handleSendMessage(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;
    _textController.clear();
    widget.supportService.sendBotMessage(clean);
    _scrollToBottom();
  }

  void _handleBotAction(String actionType, dynamic payload) {
    if (actionType == 'open_ticket') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SupportTicketScreen(
            supportService: widget.supportService,
            preselectedCategory: payload is TicketCategory ? payload : null,
          ),
        ),
      );
    } else if (actionType == 'live_chat') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LiveSupportChatScreen(
            supportService: widget.supportService,
            initialTopic: payload is String ? payload : null,
          ),
        ),
      );
    } else if (actionType == 'voice_call') {
      VoiceSupportCallSheet.show(context, widget.supportService);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.smart_toy_outlined, color: Colors.teal),
            SizedBox(width: 8),
            Text('Peggy AI Assistant', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reset Conversation',
            onPressed: () {
              widget.supportService.resetBotConversation();
            },
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: widget.supportService,
        builder: (context, _) {
          final messages = widget.supportService.botMessages;
          final isTyping = widget.supportService.isBotTyping;

          return Column(
            children: [
              // Chat Message List
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  itemCount: messages.length,
                  itemBuilder: (context, idx) {
                    final msg = messages[idx];
                    return _buildBotBubble(msg, isDark);
                  },
                ),
              ),

              // Bot Typing Indicator
              if (isTyping)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(left: 16, bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF282E3E) : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Peggy is analyzing...', style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
                        SizedBox(width: 6),
                        SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.teal),
                        ),
                      ],
                    ),
                  ),
                ),

              // Bottom Input Bar
              _buildInputArea(isDark),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBotBubble(BotMessage msg, bool isDark) {
    final isUser = msg.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
                isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) ...[
                CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.teal.withValues(alpha: 0.15),
                  child: const Icon(Icons.smart_toy, color: Colors.teal, size: 16),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.78,
                  ),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isUser
                        ? Theme.of(context).primaryColor
                        : (isDark ? const Color(0xFF252A38) : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: isUser
                          ? Colors.white
                          : (isDark ? Colors.white : Colors.black87),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Suggestion Chips (if any)
          if (!isUser && msg.suggestionChips.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 36),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: msg.suggestionChips.map((chipText) {
                  return ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(chipText, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    backgroundColor: Colors.teal.withValues(alpha: 0.1),
                    side: BorderSide(color: Colors.teal.withValues(alpha: 0.3)),
                    onPressed: () {
                      if (chipText == 'Open a Ticket' || chipText == 'Submit a Ticket') {
                        _handleBotAction('open_ticket', msg.actionPayload);
                      } else if (chipText == 'Connect with Live Agent' || chipText == 'Start Live Chat' || chipText == 'Talk to Live Human Agent') {
                        _handleBotAction('live_chat', null);
                      } else if (chipText == 'Call 24/7 Hotline' || chipText == 'Dial Phone Hotline') {
                        _handleBotAction('voice_call', null);
                      } else {
                        _handleSendMessage(chipText);
                      }
                    },
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInputArea(bool isDark) {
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
                onSubmitted: (val) => _handleSendMessage(val),
                decoration: InputDecoration(
                  hintText: 'Ask troubleshooting questions...',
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
              onPressed: () => _handleSendMessage(_textController.text),
              icon: const Icon(Icons.send_rounded, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
