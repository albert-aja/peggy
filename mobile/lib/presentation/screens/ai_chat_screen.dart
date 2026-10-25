import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/domain/services/ai/ai_models.dart';
import 'package:peggy/domain/services/ai/gemini_ai_service.dart';
import 'package:peggy/data/models/feature_flag_config.dart';
import 'package:peggy/domain/services/feature_flag_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/add_transaction_screen.dart';

class AiChatScreen extends StatefulWidget {
  final String? initialPrompt;

  const AiChatScreen({super.key, this.initialPrompt});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GeminiAiService _aiService = GeminiAiService();
  final TransactionService _txService = TransactionService();
  final PocketService _pocketService = PocketService();

  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  late FinancialContext _context;

  final List<String> _quickPrompts = [
    '📊 Spending summary this month',
    '🛍️ Can I afford a Rp 500k purchase?',
    '💡 Where can I cut spending?',
    '📝 45k lunch at Warteg using BCA',
  ];

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    await _aiService.initialize();
    _refreshFinancialContext();

    // Add initial welcome message
    _messages.add(
      ChatMessage(
        id: const Uuid().v4(),
        role: 'model',
        text: '''
👋 Hi there! I'm **Peggy Copilot**, your personal financial assistant.

I'm connected to your pockets and transactions. Ask me anything like:
• *"How much have I spent on food this month?"*
• *"Can I afford a 400k dinner?"*
• Or type natural language to log: *"Spent 65k on groceries with Mandiri"*
''',
        timestamp: DateTime.now(),
      ),
    );

    if (mounted) setState(() {});

    if (widget.initialPrompt != null && widget.initialPrompt!.trim().isNotEmpty) {
      _sendMessage(widget.initialPrompt!.trim());
    }
  }

  void _refreshFinancialContext() {
    final now = DateTime.now();
    final theme = Provider.of<ThemeProvider>(context, listen: false);
    final symbol = theme.currencySymbol;

    final income = _txService.getTotalIncome(now);
    final expense = _txService.getTotalExpense(now);
    final net = income - expense;
    final catSpending = _txService.getSpendingByCategory(now);
    final pockets = _pocketService.getAll();
    final recentTx = _txService.getMonthTransactions(now);

    _context = FinancialContext(
      totalIncome: income,
      totalExpense: expense,
      netSavings: net,
      currencySymbol: symbol,
      categorySpending: catSpending,
      pocketBalances: pockets.map((p) => '${p.name}: $symbol ${p.balance.toStringAsFixed(0)}').toList(),
      recentTransactions: recentTx.map((t) => '${t.title}: $symbol ${t.amount.toStringAsFixed(0)} (${t.category})').toList(),
      month: now,
    );
  }

  Future<void> _sendMessage(String text) async {
    final clean = text.trim();
    if (clean.isEmpty || _isLoading) return;

    if (!FeatureFlagService().isFeatureEnabled(FeatureFlagKeys.geminiCopilot)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gemini AI Copilot is currently paused via remote config kill-switch.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    _inputController.clear();
    _refreshFinancialContext();

    final userMsg = ChatMessage(
      id: const Uuid().v4(),
      role: 'user',
      text: clean,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(userMsg);
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      final aiResponse = await _aiService.sendChatMessage(
        userMessage: clean,
        conversationHistory: _messages.where((m) => m.id != userMsg.id).toList(),
        context: _context,
      );

      if (mounted) {
        setState(() {
          _messages.add(aiResponse);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(
            ChatMessage(
              id: const Uuid().v4(),
              role: 'model',
              text: '⚠️ An error occurred while processing your request: $e',
              timestamp: DateTime.now(),
              isError: true,
            ),
          );
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _openDraftTransaction(TransactionDraft draft) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(
          initialTitle: draft.title,
          initialAmount: draft.amount,
        ),
      ),
    );
  }

  void _showApiKeyDialog() {
    final controller = TextEditingController(text: _aiService.activeApiKey ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.key, color: Colors.amber),
            SizedBox(width: 8),
            Text('Gemini Free Tier Key'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Peggy AI runs 100% free with the Google Gemini 2.0 Free Tier (no credit card needed).',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Google AI Studio API Key',
                hintText: 'AIzaSy...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Leave empty to use Peggy’s built-in Smart Local Engine (offline & free).',
              style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.deepPurple),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _aiService.setCustomApiKey(controller.text);
              if (mounted) {
                Navigator.pop(ctx);
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(controller.text.trim().isNotEmpty
                        ? 'Gemini API Key activated!'
                        : 'Switched to Smart Local Engine.'),
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasKey = _aiService.hasActiveApiKey;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.purple.shade100,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.deepPurple, size: 18),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Peggy Copilot', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text(
                  hasKey ? '✨ Gemini 2.0 Flash (Free)' : '⚡ Smart Local Engine (Free)',
                  style: TextStyle(fontSize: 11, color: hasKey ? Colors.green : Colors.grey),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(hasKey ? Icons.vpn_key : Icons.vpn_key_outlined, color: hasKey ? Colors.green : Colors.grey),
            tooltip: 'Configure Free Gemini Key',
            onPressed: _showApiKeyDialog,
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Clear Chat',
            onPressed: () {
              setState(() {
                _messages.clear();
                _initializeServices();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (!FeatureFlagService().isFeatureEnabled(FeatureFlagKeys.geminiCopilot))
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.amber.shade900.withOpacity(0.25),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined, color: Colors.amber, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Gemini AI Copilot is paused by remote admin configuration.',
                      style: TextStyle(color: Colors.amber, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          // 1. Quick Prompts Scroll
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _quickPrompts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                return ActionChip(
                  label: Text(_quickPrompts[i], style: const TextStyle(fontSize: 12)),
                  backgroundColor: isDark ? Colors.grey.shade800 : Colors.purple.shade50,
                  side: BorderSide(color: Colors.purple.shade200),
                  onPressed: () => _sendMessage(_quickPrompts[i]),
                );
              },
            ),
          ),
          const Divider(height: 1),

          // 2. Chat messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (ctx, index) {
                final msg = _messages[index];
                return _buildMessageItem(msg, isDark);
              },
            ),
          ),

          // 3. Typing indicator
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Peggy is analyzing your finances...',
                    style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),

          // 4. Input bar
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    offset: const Offset(0, -2),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Ask Peggy about budgets, advice, or log...',
                        hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                        filled: true,
                        fillColor: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: _sendMessage,
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: AppColors.darkBg,
                    radius: 22,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white, size: 18),
                      onPressed: () => _sendMessage(_inputController.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageItem(ChatMessage msg, bool isDark) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
          decoration: BoxDecoration(
            color: AppColors.darkBg,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Text(
            msg.text,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
      );
    }

    // Model message
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.88),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey.shade900 : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
          border: Border.all(
            color: msg.isError ? Colors.red.shade300 : (isDark ? Colors.grey.shade800 : Colors.grey.shade200),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome, size: 15, color: Colors.deepPurple),
                const SizedBox(width: 6),
                const Text(
                  'Peggy Copilot',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.deepPurple),
                ),
                const Spacer(),
                Text(
                  '${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText(
              msg.text,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: isDark ? Colors.grey.shade200 : Colors.grey.shade900,
              ),
            ),
            if (msg.actionDraft != null && msg.actionDraft!.amount != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.purple.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.receipt_long, color: Colors.deepPurple, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg.actionDraft!.title ?? 'Transaction',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.deepPurple),
                          ),
                          Text(
                            'Rp ${msg.actionDraft!.amount!.toStringAsFixed(0)} • ${msg.actionDraft!.category ?? "General"}',
                            style: const TextStyle(fontSize: 11, color: Colors.black87),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                      icon: const Icon(Icons.add_task, size: 14),
                      label: const Text('Log'),
                      onPressed: () => _openDraftTransaction(msg.actionDraft!),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
