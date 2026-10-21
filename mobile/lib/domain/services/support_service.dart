import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/datasources/local/local_support_ticket_repository.dart';
import 'package:peggy/data/models/support_ticket.dart';

/// Interactive message used in the AI FAQ Bot and troubleshooting assistant.
class BotMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final List<String> suggestionChips;
  final String? actionType; // 'open_ticket', 'live_chat', 'voice_call', 'faq_detail'
  final dynamic actionPayload;

  BotMessage({
    required this.id,
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.suggestionChips = const [],
    this.actionType,
    this.actionPayload,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Call status enumeration for Voice Hotline Simulator.
enum VoiceCallStatus {
  idle,
  dialing,
  ringing,
  connected,
  onHold,
  ended,
}

class SupportService extends ChangeNotifier {
  static final SupportService _instance = SupportService._internal();

  final ISupportTicketRepository _ticketRepo;
  final List<SupportTicket> _tickets = [];
  bool _isInitialized = false;
  String _currentUserId = 'default_user';
  bool _isDisposed = false;
  bool enableSimulatedDelays = true;

  @override
  void notifyListeners() {
    if (_isDisposed) return;
    super.notifyListeners();
  }

  void cancelAllTimers() {
    _liveChatSimulationTimer?.cancel();
    _ticketAckTimer?.cancel();
    _staffReplyTimer?.cancel();
    _ringingTimer?.cancel();
    _connectTimer?.cancel();
    _officerRoutingTimer?.cancel();
    _callTickerTimer?.cancel();
    _waveformTimer?.cancel();
  }

  // --- FAQ Knowledge Base ---
  final List<FaqItem> _faqs = [];

  // --- FAQ Chatbot / Troubleshooter State ---
  final List<BotMessage> _botMessages = [];
  bool _isBotTyping = false;

  // --- Live Support Chat State ---
  bool _isLiveChatActive = false;
  bool _isAgentTyping = false;
  int _queuePosition = 0;
  String _liveAgentName = 'Clara S.';
  String _liveAgentRole = 'Senior Financial Care Specialist';
  final List<TicketMessage> _liveChatMessages = [];
  Timer? _liveChatSimulationTimer;

  // --- Voice Call Center Simulator State ---
  VoiceCallStatus _callStatus = VoiceCallStatus.idle;
  int _callDurationSeconds = 0;
  Timer? _callTickerTimer;
  Timer? _ringingTimer;
  Timer? _connectTimer;
  Timer? _officerRoutingTimer;
  bool _isMuted = false;
  bool _isSpeakerOn = true;
  String _currentIvrPrompt = '';
  final List<String> _callTranscripts = [];
  double _waveformLevel = 0.0;
  Timer? _waveformTimer;

  factory SupportService({ISupportTicketRepository? ticketRepo}) {
    if (ticketRepo != null) {
      return SupportService._custom(ticketRepo);
    }
    return _instance;
  }

  SupportService._internal() : _ticketRepo = LocalSupportTicketRepository() {
    _initFaqKnowledgeBase();
    _initBotGreeting();
  }

  SupportService._custom(this._ticketRepo) {
    _initFaqKnowledgeBase();
    _initBotGreeting();
  }

  // --- Getters ---
  List<SupportTicket> get tickets => List.unmodifiable(_tickets);
  bool get isInitialized => _isInitialized;
  String get currentUserId => _currentUserId;

  List<FaqItem> get allFaqs => List.unmodifiable(_faqs);
  List<BotMessage> get botMessages => List.unmodifiable(_botMessages);
  bool get isBotTyping => _isBotTyping;

  bool get isLiveChatActive => _isLiveChatActive;
  bool get isAgentTyping => _isAgentTyping;
  int get queuePosition => _queuePosition;
  String get liveAgentName => _liveAgentName;
  String get liveAgentRole => _liveAgentRole;
  List<TicketMessage> get liveChatMessages => List.unmodifiable(_liveChatMessages);

  VoiceCallStatus get callStatus => _callStatus;
  int get callDurationSeconds => _callDurationSeconds;
  bool get isMuted => _isMuted;
  bool get isSpeakerOn => _isSpeakerOn;
  String get currentIvrPrompt => _currentIvrPrompt;
  List<String> get callTranscripts => List.unmodifiable(_callTranscripts);
  double get waveformLevel => _waveformLevel;

  String get formattedCallDuration {
    final minutes = (_callDurationSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_callDurationSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  // ===========================================================================
  // 1. INITIALIZATION & TICKETS CRUD
  // ===========================================================================

  void setUserId(String userId) {
    if (_currentUserId != userId) {
      _currentUserId = userId;
      _isInitialized = false;
    }
  }

  Future<void> init(String userId) async {
    _currentUserId = userId;
    await reloadTickets();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> reloadTickets() async {
    try {
      final loaded = await _ticketRepo.getTickets(_currentUserId);
      _tickets.clear();
      _tickets.addAll(loaded);
      notifyListeners();
    } catch (e) {
      debugPrint('[SupportService] reloadTickets error: $e');
    }
  }

  Future<SupportTicket> createTicket({
    required String title,
    required String description,
    required TicketCategory category,
    TicketPriority priority = TicketPriority.medium,
    String? attachmentUrl,
  }) async {
    final now = DateTime.now();
    final dateStr =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final randomSuffix = (Random().nextInt(9000) + 1000).toString();
    final ticketNumber = 'TCK-$dateStr-$randomSuffix';

    final initialMessage = TicketMessage(
      id: const Uuid().v4(),
      senderName: 'You',
      isStaff: false,
      message: description,
      timestamp: now,
      attachmentUrl: attachmentUrl,
    );

    final newTicket = SupportTicket(
      id: const Uuid().v4(),
      ticketNumber: ticketNumber,
      userId: _currentUserId,
      title: title.trim(),
      description: description.trim(),
      category: category,
      priority: priority,
      status: TicketStatus.submitted,
      messages: [initialMessage],
      attachmentUrl: attachmentUrl,
      createdAt: now,
      updatedAt: now,
    );

    await _ticketRepo.saveTicket(newTicket, _currentUserId);
    _tickets.insert(0, newTicket);
    notifyListeners();

    // Trigger an automated acknowledgment from support after a brief pause
    _simulateTicketAutoAcknowledgment(newTicket.id);

    return newTicket;
  }

  Timer? _ticketAckTimer;
  Timer? _staffReplyTimer;

  void _simulateTicketAutoAcknowledgment(String ticketId) {
    if (!enableSimulatedDelays) return;
    _ticketAckTimer?.cancel();
    _ticketAckTimer = Timer(const Duration(milliseconds: 1500), () async {
      final index = _tickets.indexWhere((t) => t.id == ticketId);
      if (index == -1) return;

      final ackMessage = TicketMessage(
        id: const Uuid().v4(),
        senderName: 'Peggy Helpdesk Bot',
        isStaff: true,
        message:
            'Hello! We have received your inquiry and assigned it to our Tier-2 Support Specialists. We typically respond within 15–30 minutes during business hours.',
        timestamp: DateTime.now(),
      );

      final updated = _tickets[index].copyWith(
        status: TicketStatus.underReview,
        messages: [..._tickets[index].messages, ackMessage],
        updatedAt: DateTime.now(),
      );

      _tickets[index] = updated;
      await _ticketRepo.saveTicket(updated, _currentUserId);
      notifyListeners();
    });
  }

  Future<void> addReply(
    String ticketId,
    String text, {
    bool isStaff = false,
    String senderName = 'You',
    String? attachmentUrl,
  }) async {
    final index = _tickets.indexWhere((t) => t.id == ticketId);
    if (index == -1) return;

    final newMessage = TicketMessage(
      id: const Uuid().v4(),
      senderName: senderName,
      isStaff: isStaff,
      message: text.trim(),
      timestamp: DateTime.now(),
      attachmentUrl: attachmentUrl,
    );

    final current = _tickets[index];
    final updated = current.copyWith(
      messages: [...current.messages, newMessage],
      status: isStaff ? current.status : TicketStatus.inProgress,
      updatedAt: DateTime.now(),
    );

    _tickets[index] = updated;
    await _ticketRepo.saveTicket(updated, _currentUserId);
    notifyListeners();

    // If user replied and ticket is open, simulate a staff follow-up if none yet
    if (!isStaff && updated.isOpen) {
      _simulateStaffReply(ticketId);
    }
  }

  void _simulateStaffReply(String ticketId) {
    if (!enableSimulatedDelays) return;
    _staffReplyTimer?.cancel();
    _staffReplyTimer = Timer(const Duration(seconds: 3), () async {
      final index = _tickets.indexWhere((t) => t.id == ticketId);
      if (index == -1) return;

      final current = _tickets[index];
      if (!current.isOpen) return;

      final reply = TicketMessage(
        id: const Uuid().v4(),
        senderName: 'Agent Dimas (Support Lead)',
        isStaff: true,
        message:
            'Thank you for providing the update. Our operations team is cross-referencing your transaction reference ID with the settlement gateway. We will notify you once verified.',
        timestamp: DateTime.now(),
      );

      final updated = current.copyWith(
        messages: [...current.messages, reply],
        status: TicketStatus.inProgress,
        updatedAt: DateTime.now(),
      );

      _tickets[index] = updated;
      await _ticketRepo.saveTicket(updated, _currentUserId);
      notifyListeners();
    });
  }

  Future<void> updateTicketStatus(String ticketId, TicketStatus newStatus) async {
    final index = _tickets.indexWhere((t) => t.id == ticketId);
    if (index == -1) return;

    final updated = _tickets[index].copyWith(
      status: newStatus,
      updatedAt: DateTime.now(),
    );

    _tickets[index] = updated;
    await _ticketRepo.saveTicket(updated, _currentUserId);
    notifyListeners();
  }

  Future<void> deleteTicket(String ticketId) async {
    _tickets.removeWhere((t) => t.id == ticketId);
    await _ticketRepo.deleteTicket(ticketId, _currentUserId);
    notifyListeners();
  }

  SupportTicket? getTicketById(String id) {
    try {
      return _tickets.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  List<SupportTicket> filterTickets({
    TicketStatus? status,
    TicketCategory? category,
    String? query,
  }) {
    return _tickets.where((t) {
      if (status != null && t.status != status) return false;
      if (category != null && t.category != category) return false;
      if (query != null && query.trim().isNotEmpty) {
        final q = query.toLowerCase();
        final matchTitle = t.title.toLowerCase().contains(q);
        final matchDesc = t.description.toLowerCase().contains(q);
        final matchNum = t.ticketNumber.toLowerCase().contains(q);
        if (!matchTitle && !matchDesc && !matchNum) return false;
      }
      return true;
    }).toList();
  }

  // ===========================================================================
  // 2. FAQ KNOWLEDGE BASE
  // ===========================================================================

  void _initFaqKnowledgeBase() {
    _faqs.clear();
    _faqs.addAll([
      const FaqItem(
        id: 'faq_1',
        category: 'Payments',
        question: 'Why is my QRIS payment showing as pending or delayed?',
        answer:
            'QRIS transactions are normally settled instantly via Bank Indonesia National Payment Gateway. During peak banking hours (11:00–14:00 WIB), acquirer settlement may experience a slight propagation delay of up to 15 minutes. If your balance was deducted, the merchant will receive automated settlement callback within 1x24 hours.',
        tags: ['qris', 'pending', 'delay', 'merchant', 'transfer'],
        helpfulVotes: 142,
        isTrending: true,
      ),
      const FaqItem(
        id: 'faq_2',
        category: 'Pockets',
        question: 'How do internal pocket transfers affect Safe-To-Spend?',
        answer:
            'Internal transfers between your Spending and Savings pockets do NOT reduce your overall net worth or count as real expenses. Safe-To-Spend only updates when moving funds into Locked / Goal Pockets or when an external transaction occurs.',
        tags: ['pocket', 'safe-to-spend', 'budget', 'allocation'],
        helpfulVotes: 98,
        isTrending: true,
      ),
      const FaqItem(
        id: 'faq_3',
        category: 'Security',
        question: 'What happens if I enter my PIN incorrectly 3 times?',
        answer:
            'For your financial protection, Peggy locks biometric & PIN authentication after 3 consecutive failed attempts for a cooling period of 15 minutes. You can initiate a secure biometric recovery via your registered email or phone.',
        tags: ['pin', 'security', 'biometrics', 'lock', 'recovery'],
        helpfulVotes: 75,
        isTrending: false,
      ),
      const FaqItem(
        id: 'faq_4',
        category: 'Reconciliation',
        question: 'How does E-Statement parsing match missing transactions?',
        answer:
            'Peggy’s automated OCR & PDF parser analyzes your bank e-statement mutasi, checks amounts, dates, and counterparty names against local transactions, and flags any discrepancies or duplicate deductions with smart visual tags.',
        tags: ['statement', 'mutasi', 'reconciliation', 'ocr', 'bank'],
        helpfulVotes: 110,
        isTrending: true,
      ),
      const FaqItem(
        id: 'faq_5',
        category: 'Offline',
        question: 'Can I record transactions without an internet connection?',
        answer:
            'Yes! Peggy utilizes an Offline-First SQLite local database architecture. All transactions, pocket edits, and notes created offline are queued and seamlessly synchronized with Supabase cloud once connectivity is restored.',
        tags: ['offline', 'sync', 'database', 'internet', 'connection'],
        helpfulVotes: 64,
        isTrending: false,
      ),
      const FaqItem(
        id: 'faq_6',
        category: 'Budgets',
        question: 'How are Category Overspend warnings calculated?',
        answer:
            'When your cumulative expenses in a specific category exceed 80% and 100% of your allocated monthly budget, Peggy triggers dynamic alert banners and adjusts your Daily Safe-To-Spend guidance accordingly.',
        tags: ['budget', 'alert', 'category', 'spending', 'limit'],
        helpfulVotes: 52,
        isTrending: false,
      ),
      const FaqItem(
        id: 'faq_7',
        category: 'Goal Pockets',
        question: 'Can I withdraw money from a Goal Pocket before the deadline?',
        answer:
            'Yes, flexible Goal Pockets allow you to withdraw funds anytime with zero penalties. If it is a Locked Goal Pocket, premature unlocking requires a 2-step confirmation to protect your savings discipline.',
        tags: ['goal', 'target', 'withdraw', 'lock', 'savings'],
        helpfulVotes: 88,
        isTrending: true,
      ),
      const FaqItem(
        id: 'faq_8',
        category: 'Security',
        question: 'How do I export my financial audit trail or tax summary?',
        answer:
            'Navigate to Settings > Export & Reports > choose your desired date range and file format (CSV, Excel, or PDF). The export includes full transaction timestamps, pocket categories, and reconciliation notes.',
        tags: ['export', 'report', 'csv', 'pdf', 'audit'],
        helpfulVotes: 41,
        isTrending: false,
      ),
    ]);
  }

  List<String> get faqCategories {
    final set = _faqs.map((f) => f.category).toSet();
    return ['All', ...set];
  }

  List<FaqItem> searchFaqs(String query, {String? category}) {
    final cleanQuery = query.trim().toLowerCase();
    return _faqs.where((faq) {
      if (category != null && category != 'All' && faq.category != category) {
        return false;
      }
      if (cleanQuery.isEmpty) return true;
      final matchQ = faq.question.toLowerCase().contains(cleanQuery);
      final matchA = faq.answer.toLowerCase().contains(cleanQuery);
      final matchTag = faq.tags.any((t) => t.toLowerCase().contains(cleanQuery));
      return matchQ || matchA || matchTag;
    }).toList();
  }

  void voteFaq(String faqId, bool isHelpful) {
    final index = _faqs.indexWhere((f) => f.id == faqId);
    if (index != -1) {
      final current = _faqs[index];
      final delta = isHelpful ? 1 : -1;
      _faqs[index] = current.copyWith(
        helpfulVotes: max(0, current.helpfulVotes + delta),
      );
      notifyListeners();
    }
  }

  // ===========================================================================
  // 3. FAQ CHATBOT & SMART TROUBLESHOOTING ASSISTANT
  // ===========================================================================

  void _initBotGreeting() {
    _botMessages.clear();
    _botMessages.add(
      BotMessage(
        id: 'bot_welcome',
        text:
            'Hello! I am Peggy’s AI Financial Assistant 🤖. How can I assist you with your finances, transactions, or account today?',
        isUser: false,
        suggestionChips: [
          'QRIS Payment Pending',
          'Safe-To-Spend Calculation',
          'Biometrics & PIN Reset',
          'Talk to Live Human Agent',
        ],
      ),
    );
  }

  Future<void> sendBotMessage(String userText) async {
    final clean = userText.trim();
    if (clean.isEmpty) return;

    // Add user message
    _botMessages.add(BotMessage(
      id: const Uuid().v4(),
      text: clean,
      isUser: true,
    ));
    _isBotTyping = true;
    notifyListeners();

    // Simulate smart thinking delay
    await Future.delayed(const Duration(milliseconds: 900));

    final botReply = _generateBotResponse(clean);
    _botMessages.add(botReply);
    _isBotTyping = false;
    notifyListeners();
  }

  BotMessage _generateBotResponse(String input) {
    final lower = input.toLowerCase();

    // Diagnostic Rule 1: QRIS or Payment Delay
    if (lower.contains('qris') || lower.contains('pending') || lower.contains('delay') || lower.contains('payment')) {
      return BotMessage(
        id: const Uuid().v4(),
        text:
            '🔍 **QRIS & Transaction Diagnostics**:\n\n'
            '1. Check if the payment status is marked as "Pending" in your Transaction History.\n'
            '2. Most QRIS acquirers reconcile within 15 minutes.\n'
            '3. If balance was debited but the merchant did not receive confirmation, please have your Transaction Reference ID ready.\n\n'
            'Would you like to open a structured support ticket or connect with our Live Support Team?',
        isUser: false,
        suggestionChips: ['Open a Ticket', 'Connect with Live Agent', 'Call 24/7 Hotline'],
        actionType: 'open_ticket',
        actionPayload: TicketCategory.qris,
      );
    }

    // Diagnostic Rule 2: Safe to spend or pocket balance
    if (lower.contains('safe to spend') || lower.contains('pocket') || lower.contains('balance') || lower.contains('budget')) {
      return BotMessage(
        id: const Uuid().v4(),
        text:
            '💡 **Safe-To-Spend Logic Breakdown**:\n\n'
            'Your Safe-To-Spend is dynamically computed as:\n'
            '`[Unallocated Main Pocket Balance] - [Upcoming Fixed Obligations] - [Active Goal Targets]`.\n\n'
            'Moving funds between Spending pockets does not count as spending.',
        isUser: false,
        suggestionChips: ['View Budgets FAQ', 'Recalculate Safe-To-Spend', 'Ask Another Question'],
        actionType: 'faq_detail',
        actionPayload: 'faq_2',
      );
    }

    // Diagnostic Rule 3: PIN / Biometrics / Account Security
    if (lower.contains('pin') || lower.contains('biometric') || lower.contains('password') || lower.contains('lock')) {
      return BotMessage(
        id: const Uuid().v4(),
        text:
            '🔐 **Security & PIN Reset Guide**:\n\n'
            'If your account is temporarily locked due to failed PIN attempts, please wait 15 minutes or proceed with Identity Verification.\n\n'
            'Our security officer can also assist you directly via 24/7 Phone Hotline.',
        isUser: false,
        suggestionChips: ['Call 24/7 Hotline', 'Open Security Ticket', 'Back to Help Topics'],
        actionType: 'voice_call',
      );
    }

    // Diagnostic Rule 4: Human agent request
    if (lower.contains('human') || lower.contains('agent') || lower.contains('live') || lower.contains('person') || lower.contains('cs')) {
      return BotMessage(
        id: const Uuid().v4(),
        text:
            '👤 **Connecting you to Human Support**:\n\n'
            'Our customer care team is available 24/7. You can jump directly into a Live Chat session or dial our interactive Voice Hotline.',
        isUser: false,
        suggestionChips: ['Start Live Chat', 'Dial Phone Hotline', 'Submit a Ticket'],
        actionType: 'live_chat',
      );
    }

    // Default Fallback
    return BotMessage(
      id: const Uuid().v4(),
      text:
          'I understand you are asking about "$input". Let me search our knowledge base or guide you to our dedicated support channels.',
      isUser: false,
      suggestionChips: [
        'Browse FAQ Articles',
        'Submit a Ticket',
        'Start Live Chat',
        'Call 24/7 Hotline',
      ],
    );
  }

  void resetBotConversation() {
    _initBotGreeting();
    notifyListeners();
  }

  // ===========================================================================
  // 4. LIVE SUPPORT CHAT SIMULATOR
  // ===========================================================================

  void startLiveChat({String? initialTopic}) {
    _isLiveChatActive = true;
    _queuePosition = 1;
    _isAgentTyping = false;
    _liveChatMessages.clear();

    _liveChatMessages.add(
      TicketMessage(
        id: const Uuid().v4(),
        senderName: 'System',
        isStaff: true,
        message: 'Connecting to an available representative... You are position #1 in queue.',
        timestamp: DateTime.now(),
      ),
    );

    notifyListeners();

    if (!enableSimulatedDelays) {
      _queuePosition = 0;
      _liveAgentName = 'Clara S.';
      _liveAgentRole = 'Senior Financial Care Specialist';
      final greeting = initialTopic != null
          ? 'Hi there! I am Clara from Peggy Support. I see you are inquiring regarding "$initialTopic". How can I assist you right now?'
          : 'Hi there! I am Clara from Peggy Support. How can I help you today?';
      _liveChatMessages.add(
        TicketMessage(
          id: const Uuid().v4(),
          senderName: _liveAgentName,
          isStaff: true,
          message: greeting,
          timestamp: DateTime.now(),
        ),
      );
      notifyListeners();
      return;
    }

    // Simulate Agent connecting in 2 seconds
    _liveChatSimulationTimer?.cancel();
    _liveChatSimulationTimer = Timer(const Duration(milliseconds: 1800), () {
      _queuePosition = 0;
      _liveAgentName = 'Clara S.';
      _liveAgentRole = 'Senior Financial Care Specialist';

      final greeting = initialTopic != null
          ? 'Hi there! I am Clara from Peggy Support. I see you are inquiring regarding "$initialTopic". How can I assist you right now?'
          : 'Hi there! I am Clara from Peggy Support. How can I help you today?';

      _liveChatMessages.add(
        TicketMessage(
          id: const Uuid().v4(),
          senderName: _liveAgentName,
          isStaff: true,
          message: greeting,
          timestamp: DateTime.now(),
        ),
      );
      notifyListeners();
    });
  }

  Future<void> sendLiveChatMessage(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;

    _liveChatMessages.add(
      TicketMessage(
        id: const Uuid().v4(),
        senderName: 'You',
        isStaff: false,
        message: clean,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();

    // Trigger typing simulation
    _isAgentTyping = true;
    notifyListeners();

    _liveChatSimulationTimer?.cancel();
    _liveChatSimulationTimer = Timer(const Duration(milliseconds: 2200), () {
      _isAgentTyping = false;
      final replyText = _generateLiveAgentReply(clean);
      _liveChatMessages.add(
        TicketMessage(
          id: const Uuid().v4(),
          senderName: _liveAgentName,
          isStaff: true,
          message: replyText,
          timestamp: DateTime.now(),
        ),
      );
      notifyListeners();
    });
  }

  String _generateLiveAgentReply(String userMessage) {
    final lower = userMessage.toLowerCase();
    if (lower.contains('qris') || lower.contains('transfer') || lower.contains('pending')) {
      return 'I have checked our settlement monitor. The transaction is currently queued for automated reconciliation. Could you confirm the last 4 digits of the reference ID so I can expedite this for you?';
    } else if (lower.contains('refund') || lower.contains('money')) {
      return 'Understood. Refund settlements from merchant gateways typically process within 1x24 hours on working days. I will also log a priority follow-up ticket in your account.';
    } else if (lower.contains('thank') || lower.contains('ok') || lower.contains('sip')) {
      return 'You are most welcome! Is there anything else I can assist you with regarding your Peggy pockets or transactions?';
    } else {
      return 'Got it! I am looking into your account details now. Everything looks secure and our database sync is fully operational.';
    }
  }

  void endLiveChat() {
    _isLiveChatActive = false;
    _isAgentTyping = false;
    _liveChatSimulationTimer?.cancel();
    _liveChatMessages.add(
      TicketMessage(
        id: const Uuid().v4(),
        senderName: 'System',
        isStaff: true,
        message: 'Live chat session ended. A transcript has been saved to your support history.',
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  // ===========================================================================
  // 5. VOICE CALL CENTER & IVR SIMULATOR (HOTLINE)
  // ===========================================================================

  void startVoiceCall() {
    _ringingTimer?.cancel();
    _connectTimer?.cancel();
    _officerRoutingTimer?.cancel();
    _callTickerTimer?.cancel();
    _waveformTimer?.cancel();

    _callStatus = VoiceCallStatus.dialing;
    _callDurationSeconds = 0;
    _currentIvrPrompt = 'Dialing Peggy 24/7 Priority Hotline (1500-73449)...';
    _callTranscripts.clear();
    _callTranscripts.add('[System] Dialing 1500-PEGGY...');
    notifyListeners();

    // Ringing state after 1 sec
    _ringingTimer = Timer(const Duration(seconds: 1), () {
      if (_callStatus != VoiceCallStatus.dialing) return;
      _callStatus = VoiceCallStatus.ringing;
      _currentIvrPrompt = 'Ringing...';
      _callTranscripts.add('[System] Call ringing...');
      notifyListeners();

      // Connect after 2 sec
      _connectTimer = Timer(const Duration(seconds: 2), () {
        if (_callStatus != VoiceCallStatus.ringing) return;
        _callStatus = VoiceCallStatus.connected;
        _startCallTimer();
        _startWaveformSimulation();
        _currentIvrPrompt =
            'Welcome to Peggy 24/7 Financial Support Hotline.\n\n'
            '• Press 1 for QRIS & Transaction issues\n'
            '• Press 2 for Pocket & Safe-to-Spend inquiries\n'
            '• Press 3 for Account Security & PIN lock\n'
            '• Press 0 to speak directly with an officer\n'
            '• Press # to end call';
        _callTranscripts.add(
          '[IVR Bot] "Thank you for calling Peggy Support Hotline. Please select from the menu using your dialpad."',
        );
        notifyListeners();
      });
    });
  }

  void pressKeypad(String key) {
    if (_callStatus != VoiceCallStatus.connected) return;

    _callTranscripts.add('[User Dialpad] Pressed: $key');

    switch (key) {
      case '1':
        _currentIvrPrompt =
            'Selected: Transaction & QRIS Support.\n'
            'If your payment was debited without merchant receipt, settlement is guaranteed within 1x24 hours.\n\n'
            'Press 0 for an agent or * to return to main menu.';
        _callTranscripts.add(
          '[IVR Bot] "Transaction support selected. Acquirer reconciliations are verified hourly. Press 0 for an agent."',
        );
        break;
      case '2':
        _currentIvrPrompt =
            'Selected: Pockets & Budget Guidance.\n'
            'Your Safe-To-Spend reflects disposable income after deducting goals and scheduled bills.\n\n'
            'Press 0 for an agent or * to return to main menu.';
        _callTranscripts.add(
          '[IVR Bot] "Pockets guidance selected. Pockets remain isolated and secure."',
        );
        break;
      case '3':
        _currentIvrPrompt =
            'Selected: Account Security & PIN.\n'
            'For identity verification and immediate PIN unlocking, an SMS authorization code can be dispatched.\n\n'
            'Press 0 for an agent or * to return to main menu.';
        _callTranscripts.add(
          '[IVR Bot] "Account security selected. Transferring to verification protocol."',
        );
        break;
      case '0':
        _currentIvrPrompt = 'Routing call to Customer Care Specialist... Please hold.';
        _callTranscripts.add('[System] Routing to live support queue...');
        _callStatus = VoiceCallStatus.onHold;
        notifyListeners();

        _officerRoutingTimer?.cancel();
        _officerRoutingTimer = Timer(const Duration(seconds: 2), () {
          if (_callStatus != VoiceCallStatus.onHold) return;
          _callStatus = VoiceCallStatus.connected;
          _currentIvrPrompt = 'Officer Dimas has joined the call.\n"Hello, this is Dimas from Peggy Support. How can I assist you today?"';
          _callTranscripts.add('[Officer Dimas] "Hello, thank you for waiting. I am Dimas from Customer Care. How can I assist you?"');
          notifyListeners();
        });
        break;
      case '*':
        _currentIvrPrompt =
            'Main Menu:\n'
            '• Press 1 for QRIS & Transactions\n'
            '• Press 2 for Pocket & Budget\n'
            '• Press 3 for Account Security\n'
            '• Press 0 for Agent\n'
            '• Press # to end call';
        _callTranscripts.add('[IVR Bot] "Returning to main menu."');
        break;
      case '#':
        endVoiceCall();
        return;
      default:
        _currentIvrPrompt = 'Invalid option. Press 1, 2, 3, or 0.';
        _callTranscripts.add('[IVR Bot] "Unrecognized input. Please choose an option."');
    }
    notifyListeners();
  }

  void toggleMute() {
    _isMuted = !_isMuted;
    _callTranscripts.add(_isMuted ? '[System] Microphone muted' : '[System] Microphone unmuted');
    notifyListeners();
  }

  void toggleSpeaker() {
    _isSpeakerOn = !_isSpeakerOn;
    notifyListeners();
  }

  void _startCallTimer() {
    _callTickerTimer?.cancel();
    _callTickerTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _callDurationSeconds++;
      notifyListeners();
    });
  }

  void _startWaveformSimulation() {
    _waveformTimer?.cancel();
    _waveformTimer = Timer.periodic(const Duration(milliseconds: 150), (_) {
      if (_callStatus == VoiceCallStatus.connected) {
        _waveformLevel = 0.2 + Random().nextDouble() * 0.8;
      } else {
        _waveformLevel = 0.0;
      }
      notifyListeners();
    });
  }

  void endVoiceCall() {
    _ringingTimer?.cancel();
    _connectTimer?.cancel();
    _officerRoutingTimer?.cancel();
    _callTickerTimer?.cancel();
    _waveformTimer?.cancel();
    _callStatus = VoiceCallStatus.ended;
    _waveformLevel = 0.0;
    _currentIvrPrompt = 'Call ended. Duration: $formattedCallDuration';
    _callTranscripts.add('[System] Call ended ($formattedCallDuration)');
    notifyListeners();
  }

  @override
  void dispose() {
    _liveChatSimulationTimer?.cancel();
    _ticketAckTimer?.cancel();
    _staffReplyTimer?.cancel();
    _ringingTimer?.cancel();
    _connectTimer?.cancel();
    _officerRoutingTimer?.cancel();
    _callTickerTimer?.cancel();
    _waveformTimer?.cancel();
    super.dispose();
  }
}
