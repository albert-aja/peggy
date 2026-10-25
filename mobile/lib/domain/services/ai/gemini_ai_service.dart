import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/domain/services/ai/ai_models.dart';
import 'package:peggy/domain/services/merchant_service.dart';
import 'package:peggy/domain/services/subscription_service.dart';

/// Service powering the Peggy AI Suite (Chat Copilot, Insights Diagnostics, and OCR).
///
/// Supports:
/// 1. Google Gemini Free Tier (Gemini 2.0 Flash / 1.5 Flash) via free API key.
/// 2. Smart Local Fallback Engine (100% free, runs completely offline without any API key).
class GeminiAiService {
  static final GeminiAiService _instance = GeminiAiService._internal();
  factory GeminiAiService() => _instance;

  final Dio _dio;
  final MerchantService _merchantService;
  String? _customApiKey;
  bool _initialized = false;

  static const String _prefKeyGemini = 'peggy_gemini_api_key';
  static const String _geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  GeminiAiService._internal()
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 20),
          headers: {'Content-Type': 'application/json'},
        )),
        _merchantService = MerchantService();

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _customApiKey = prefs.getString(_prefKeyGemini);
    } catch (_) {}
    _initialized = true;
  }

  /// Get active API key (from user settings or .env file)
  String? get activeApiKey {
    if (_customApiKey != null && _customApiKey!.trim().isNotEmpty) {
      return _customApiKey!.trim();
    }
    if (dotenv.isInitialized) {
      return dotenv.env['GEMINI_API_KEY']?.trim();
    }
    return null;
  }

  bool get hasActiveApiKey => activeApiKey != null && activeApiKey!.isNotEmpty;

  /// Save or clear custom API key
  Future<void> setCustomApiKey(String? key) async {
    _customApiKey = key?.trim();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_customApiKey == null || _customApiKey!.isEmpty) {
        await prefs.remove(_prefKeyGemini);
      } else {
        await prefs.setString(_prefKeyGemini, _customApiKey!);
      }
    } catch (_) {}
  }

  // =========================================================================
  // 1. AI CHAT COPILOT
  // =========================================================================

  Future<ChatMessage> sendChatMessage({
    required String userMessage,
    required List<ChatMessage> conversationHistory,
    required FinancialContext context,
  }) async {
    // 1. First, check if user is entering a natural language transaction to log
    final draft = parseNaturalLanguageExpense(userMessage);

    // Enforce Pro / Free tier AI credit limit
    if (!SubscriptionService().canUseAiCredit()) {
      return ChatMessage(
        id: const Uuid().v4(),
        role: 'model',
        text: '⚠️ **Monthly AI Quota Limit Reached**\n\nYou have used your monthly AI query quota. Upgrade to **Peggy Pro** for 500 monthly queries or enter promo code **PEGGYPRO2026** in Settings > Membership to unlock unlimited Copilot intelligence!',
        timestamp: DateTime.now(),
        actionDraft: draft,
      );
    }
    await SubscriptionService().consumeAiCredit();

    final apiKey = activeApiKey;
    if (apiKey != null && apiKey.isNotEmpty) {
      try {
        final cloudResponse = await _callGeminiChat(
          apiKey: apiKey,
          userMessage: userMessage,
          history: conversationHistory,
          context: context,
        );
        return ChatMessage(
          id: const Uuid().v4(),
          role: 'model',
          text: cloudResponse,
          timestamp: DateTime.now(),
          actionDraft: draft,
        );
      } catch (e) {
        debugPrint('Gemini API call failed, falling back to local engine: $e');
      }
    }

    // 2. Intelligent local fallback engine (Free & Offline)
    final localResponse = _generateLocalChatResponse(
      userMessage: userMessage,
      context: context,
      draft: draft,
    );

    return ChatMessage(
      id: const Uuid().v4(),
      role: 'model',
      text: localResponse,
      timestamp: DateTime.now(),
      actionDraft: draft,
    );
  }

  Future<String> _callGeminiChat({
    required String apiKey,
    required String userMessage,
    required List<ChatMessage> history,
    required FinancialContext context,
  }) async {
    final systemPrompt = '''
You are Peggy, an intelligent, empathetic, and encouraging personal financial advisor and copilot.
Your mission is to help the user master their money, optimize their envelopes, and hit their savings goals.
Peggy is an informational cashflow tool, NOT a bank.

Rules:
- Give concise, highly actionable, friendly answers.
- Use emojis and markdown bullet points appropriately.
- Base your analysis strictly on the user's provided financial context below.
- Never invent account numbers or external banking actions.
- If the user asks whether they can afford an expense, calculate their remaining net margin realistically.

${context.toPromptContext()}
''';

    final contents = <Map<String, dynamic>>[];

    // Include recent history (last 6 messages)
    for (final m in history.take(6)) {
      contents.add({
        'role': m.isUser ? 'user' : 'model',
        'parts': [
          {'text': m.text}
        ],
      });
    }

    // Add current user prompt
    contents.add({
      'role': 'user',
      'parts': [
        {'text': userMessage}
      ],
    });

    final payload = {
      'system_instruction': {
        'parts': [
          {'text': systemPrompt}
        ]
      },
      'contents': contents,
      'generationConfig': {
        'temperature': 0.7,
        'maxOutputTokens': 800,
      }
    };

    final response = await _dio.post(
      '$_geminiBaseUrl?key=$apiKey',
      data: payload,
    );

    if (response.statusCode == 200 && response.data != null) {
      final candidates = response.data['candidates'] as List?;
      if (candidates != null && candidates.isNotEmpty) {
        final parts = candidates[0]['content']?['parts'] as List?;
        if (parts != null && parts.isNotEmpty) {
          return parts[0]['text']?.toString() ?? 'No response received.';
        }
      }
    }
    throw Exception('Empty response from Gemini API');
  }

  String _generateLocalChatResponse({
    required String userMessage,
    required FinancialContext context,
    TransactionDraft? draft,
  }) {
    final lower = userMessage.toLowerCase();

    // Check if this is an inquiry rather than a transaction log
    final isQuery = userMessage.contains('?') ||
        lower.contains('can i') ||
        lower.contains('afford') ||
        lower.contains('bisa') ||
        lower.contains('mampu') ||
        lower.contains('should i') ||
        lower.contains('summary') ||
        lower.contains('spend') ||
        lower.contains('expense') ||
        lower.contains('pengeluaran');

    // Case 1: Transaction Logging (only when not an inquiry)
    if (!isQuery && draft != null && draft.amount != null && draft.amount! > 0) {
      return '''
✨ **Transaction Detected!**

I have parsed your expense entry:
- **Merchant/Title:** ${draft.title ?? 'Expense'}
- **Amount:** ${context.currencySymbol} ${draft.amount!.toStringAsFixed(0)}
- **Category:** ${draft.category ?? 'General'}
${draft.pocketName != null ? '- **Pocket:** ${draft.pocketName}\n' : ''}
Tap **"Log This Transaction"** below to save it directly into your records!
''';
    }

    // Case 2: Spending Summary & Category distribution
    if (lower.contains('spend') ||
        lower.contains('expense') ||
        lower.contains('summary') ||
        lower.contains('pengeluaran') ||
        lower.contains('habis')) {
      final sym = context.currencySymbol;
      final fmt = NumberFormat('#,###');
      final topCat = context.categorySpending.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final highest = topCat.isNotEmpty ? topCat.first : null;

      final buffer = StringBuffer();
      buffer.writeln('📊 **Monthly Spending Summary:**\n');
      buffer.writeln('• **Total Outflow:** $sym ${fmt.format(context.totalExpense)}');
      buffer.writeln('• **Total Inflow:** $sym ${fmt.format(context.totalIncome)}');
      buffer.writeln('• **Net Margin:** $sym ${fmt.format(context.netSavings)}\n');

      if (highest != null) {
        final pct = context.totalExpense > 0
            ? (highest.value / context.totalExpense * 100).toStringAsFixed(1)
            : '0';
        buffer.writeln('🔥 **Top Outflow Category:** ${highest.key} ($sym ${fmt.format(highest.value)}, or $pct% of expenses).');
      }
      buffer.writeln('\n💡 *Pro-tip: Keeping discretionary spending below 30% of total income provides peace of mind!*');
      return buffer.toString();
    }

    // Case 3: "Can I afford..."
    if (lower.contains('afford') ||
        lower.contains('bisa beli') ||
        lower.contains('beli') ||
        lower.contains('mampu') ||
        lower.contains('buy')) {
      final numMatch = RegExp(r'(\d+[\d.,]*)').firstMatch(userMessage);
      double targetAmount = 500000;
      if (numMatch != null) {
        final parsed = double.tryParse(numMatch.group(1)!.replaceAll('.', '').replaceAll(',', ''));
        if (parsed != null && parsed > 0) targetAmount = parsed;
      }

      final sym = context.currencySymbol;
      final remaining = context.netSavings;

      if (remaining >= targetAmount * 1.5) {
        return '''
✅ **Yes, you can comfortably afford this!**

• **Requested Purchase:** $sym ${targetAmount.toStringAsFixed(0)}
• **Current Net Margin:** $sym ${remaining.toStringAsFixed(0)}
• **Remaining After Purchase:** $sym ${(remaining - targetAmount).toStringAsFixed(0)}

You will still maintain a healthy safety cushion for the rest of this month.
''';
      } else if (remaining >= targetAmount) {
        return '''
⚠️ **You can afford it, but with caution.**

• **Purchase Cost:** $sym ${targetAmount.toStringAsFixed(0)}
• **Available Net Margin:** $sym ${remaining.toStringAsFixed(0)}
• **Remaining Cushion:** $sym ${(remaining - targetAmount).toStringAsFixed(0)}

Buying this will consume most of your remaining monthly buffer. Consider pulling funds from a non-essential envelope!
''';
      } else {
        return '''
🛑 **Not recommended right now.**

• **Purchase Cost:** $sym ${targetAmount.toStringAsFixed(0)}
• **Current Net Margin:** $sym ${remaining.toStringAsFixed(0)}

This purchase would exceed your current monthly surplus and dip into core savings or debt. Consider scheduling it as a Goal in Peggy!
''';
      }
    }

    // Case 4: Tips to save money
    if (lower.contains('save') ||
        lower.contains('hemat') ||
        lower.contains('tips') ||
        lower.contains('kurang')) {
      return '''
💡 **Personalized Tips to Boost Your Savings:**

1. **Envelope Check:** Review your top spending categories and set a hard cap for the upcoming weekend.
2. **50/30/20 Rule:** Strive for 50% Needs, 30% Wants, and 20% Net Savings into your emergency pocket.
3. **Audit Recurring Outflows:** Check Peggy's **Recurring** tab for idle subscriptions or gym memberships.
4. **Micro-Habit:** Even setting aside ${context.currencySymbol} 20,000 every single morning into a subpocket builds compound resilience!
''';
    }

    // Default friendly response
    return '''
👋 Hello! I'm **Peggy Copilot**, your personal financial assistant.

Here is what I can do for you:
• 📊 **Analyze your spending** (*"How much have I spent this month?"*)
• 🛍️ **Simulate purchases** (*"Can I afford a 300k dinner?"*)
• 📝 **Quick expense logging** (*"Spent 45k at Starbucks using BCA"*)
• 💡 **Offer tailored savings strategies**

How can I help your finances today?
''';
  }

  // =========================================================================
  // 2. AI SPENDING DIAGNOSTICS & INSIGHTS
  // =========================================================================

  Future<AiDiagnosticsResult> generateDiagnostics(FinancialContext context) async {
    final apiKey = activeApiKey;
    if (apiKey != null && apiKey.isNotEmpty) {
      try {
        final result = await _callGeminiDiagnostics(apiKey, context);
        return result;
      } catch (e) {
        debugPrint('Gemini diagnostics failed, falling back to local: $e');
      }
    }

    // Rule-based diagnostic calculation (100% Free & Offline)
    return _generateLocalDiagnostics(context);
  }

  Future<AiDiagnosticsResult> _callGeminiDiagnostics(
    String apiKey,
    FinancialContext context,
  ) async {
    final prompt = '''
Analyze this user's monthly personal finances and return a structured JSON response.
Do not include any conversational filler, return ONLY raw JSON matching this schema:
{
  "healthScoreLabel": "Optimal | Balanced | Attention Needed | Critical",
  "summary": "1-2 sentence executive assessment of spending pacing and savings health",
  "positiveHighlights": ["highlight 1", "highlight 2"],
  "riskWarnings": ["warning 1", "warning 2"],
  "actionableAdvice": ["action 1", "action 2", "action 3"],
  "anomalies": [
    {
      "category": "Category name",
      "description": "Why this category is flagged",
      "changePercentage": 25.5,
      "severity": "info | warning | alert"
    }
  ]
}

Context:
${context.toPromptContext()}
''';

    final response = await _dio.post(
      '$_geminiBaseUrl?key=$apiKey',
      data: {
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ],
        'generationConfig': {
          'responseMimeType': 'application/json',
          'temperature': 0.3,
        }
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final rawText = response.data['candidates']?[0]?['content']?['parts']?[0]?['text'];
      if (rawText != null) {
        final decoded = jsonDecode(rawText.toString()) as Map<String, dynamic>;
        final anomaliesList = (decoded['anomalies'] as List? ?? [])
            .map((item) => SpendingAnomaly(
                  category: item['category']?.toString() ?? 'General',
                  description: item['description']?.toString() ?? '',
                  changePercentage: (item['changePercentage'] as num?)?.toDouble() ?? 0.0,
                  severity: item['severity']?.toString() ?? 'info',
                ))
            .toList();

        return AiDiagnosticsResult(
          healthScoreLabel: decoded['healthScoreLabel']?.toString() ?? 'Balanced',
          summary: decoded['summary']?.toString() ?? 'Financial tracking is active and balanced.',
          positiveHighlights: List<String>.from(decoded['positiveHighlights'] ?? []),
          riskWarnings: List<String>.from(decoded['riskWarnings'] ?? []),
          actionableAdvice: List<String>.from(decoded['actionableAdvice'] ?? []),
          anomalies: anomaliesList,
          generatedAt: DateTime.now(),
          isFromCloudAi: true,
        );
      }
    }
    throw Exception('Failed to decode Gemini diagnostics response');
  }

  AiDiagnosticsResult _generateLocalDiagnostics(FinancialContext context) {
    final sym = context.currencySymbol;
    final income = context.totalIncome;
    final expense = context.totalExpense;
    final net = context.netSavings;
    final savingsRate = income > 0 ? (net / income) * 100 : 0.0;

    String label = 'Balanced';
    String summary = 'Your cashflow is stable, maintaining a balanced ratio between earnings and outflows.';
    final highlights = <String>[];
    final risks = <String>[];
    final advice = <String>[];
    final anomalies = <SpendingAnomaly>[];

    if (income <= 0 && expense > 0) {
      label = 'Attention Needed';
      summary = 'Outflows logged with no primary income recorded this month. Verify if deposits were credited.';
      risks.add('Net cashflow is negative ($sym -${expense.toStringAsFixed(0)}).');
      advice.add('Log your monthly salary or transfer inflows to balance the ledger.');
    } else if (savingsRate >= 30) {
      label = 'Optimal';
      summary = 'Exceptional financial discipline! You are retaining ${savingsRate.toStringAsFixed(1)}% of total income.';
      highlights.add('Superb savings rate of ${savingsRate.toStringAsFixed(1)}% exceeds standard 20% benchmark.');
      highlights.add('Positive net surplus of $sym ${net.toStringAsFixed(0)} available for investments or goals.');
      advice.add('Consider sweeping excess cash into your designated Goal envelope.');
    } else if (savingsRate > 0) {
      label = 'Balanced';
      summary = 'Healthy cashflow with positive net savings of ${savingsRate.toStringAsFixed(1)}%.';
      highlights.add('Cashflow remains in the green with $sym ${net.toStringAsFixed(0)} saved.');
      advice.add('Target a 20% savings buffer by trimming non-essential recurring costs.');
    } else {
      label = 'Critical';
      summary = 'Expenses currently exceed total income this period ($sym -${net.abs().toStringAsFixed(0)}).';
      risks.add('Deficit of $sym ${net.abs().toStringAsFixed(0)} requires immediate budget adjustment.');
      advice.add('Pause discretionary envelopes until next payday.');
    }

    // Inspect categories for anomalies
    context.categorySpending.forEach((cat, amt) {
      if (expense > 0 && (amt / expense) >= 0.35) {
        final pct = (amt / expense * 100).toStringAsFixed(1);
        anomalies.add(SpendingAnomaly(
          category: cat,
          description: '$cat consumes $pct% ($sym ${amt.toStringAsFixed(0)}) of all monthly expenses.',
          changePercentage: double.tryParse(pct) ?? 35.0,
          severity: 'warning',
        ));
      }
    });

    if (highlights.isEmpty) {
      highlights.add('Active bookkeeping maintained with ${context.recentTransactions.length} recent entries.');
    }
    if (advice.isEmpty) {
      advice.add('Keep logging receipts regularly to ensure high diagnostic precision.');
    }

    return AiDiagnosticsResult(
      healthScoreLabel: label,
      summary: summary,
      positiveHighlights: highlights,
      riskWarnings: risks,
      actionableAdvice: advice,
      anomalies: anomalies,
      generatedAt: DateTime.now(),
      isFromCloudAi: false,
    );
  }

  // =========================================================================
  // 3. AI MULTIMODAL OCR & RECEIPT PARSING
  // =========================================================================

  Future<TransactionDraft?> parseReceiptWithAi({
    required String text,
    List<int>? imageBytes,
    String? mimeType = 'image/jpeg',
  }) async {
    final apiKey = activeApiKey;

    // Cloud AI Multimodal OCR (if Gemini Key available & image provided)
    if (apiKey != null && apiKey.isNotEmpty && imageBytes != null && imageBytes.isNotEmpty) {
      try {
        final draft = await _callGeminiVisionOcr(
          apiKey: apiKey,
          imageBytes: imageBytes,
          mimeType: mimeType ?? 'image/jpeg',
        );
        if (draft != null) return draft;
      } catch (e) {
        debugPrint('Gemini Vision OCR failed, falling back to text heuristics: $e');
      }
    }

    // Fallback: Text heuristic parser
    return parseNaturalLanguageExpense(text);
  }

  Future<TransactionDraft?> _callGeminiVisionOcr({
    required String apiKey,
    required List<int> imageBytes,
    required String mimeType,
  }) async {
    final base64Img = base64Encode(imageBytes);
    final prompt = '''
Read this receipt image carefully. Extract transaction data into JSON format:
{
  "title": "Merchant Name (e.g. Starbucks, Indomaret)",
  "amount": 125000.0,
  "category": "Food & Beverage | Groceries | Shopping | Transport | Utilities | Other",
  "date": "YYYY-MM-DD",
  "notes": "Brief summary of purchased items"
}
Return ONLY valid JSON.
''';

    final response = await _dio.post(
      '$_geminiBaseUrl?key=$apiKey',
      data: {
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {
                  'mime_type': mimeType,
                  'data': base64Img,
                }
              }
            ]
          }
        ],
        'generationConfig': {
          'responseMimeType': 'application/json',
          'temperature': 0.1,
        }
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final text = response.data['candidates']?[0]?['content']?['parts']?[0]?['text'];
      if (text != null) {
        final json = jsonDecode(text.toString()) as Map<String, dynamic>;
        return TransactionDraft(
          title: json['title']?.toString(),
          amount: (json['amount'] as num?)?.toDouble(),
          category: json['category']?.toString(),
          notes: json['notes']?.toString(),
          date: json['date'] != null ? DateTime.tryParse(json['date'].toString()) : DateTime.now(),
        );
      }
    }
    return null;
  }

  // =========================================================================
  // 4. NATURAL LANGUAGE EXPENSE PARSER ("Quick Log")
  // =========================================================================

  TransactionDraft? parseNaturalLanguageExpense(String input) {
    if (input.trim().isEmpty) return null;

    final lower = input.toLowerCase();
    // Do not parse questions as expense entries
    if (input.contains('?') ||
        lower.contains('can i') ||
        lower.contains('bisa') ||
        lower.contains('afford') ||
        lower.contains('mampu') ||
        lower.contains('should i') ||
        lower.contains('how much')) {
      return null;
    }

    final trimmed = input.trim();
    // Regex for amount: e.g. "50k", "50.000", "50000", "Rp 50.000", "$25", "35rb"
    double? extractedAmount;
    String? matchedAmountStr;

    // Check for "50k" or "50rb"
    final kMatch = RegExp(r'(\d+[\d.,]*)\s*(?:k|rb|ribu)\b', caseSensitive: false).firstMatch(trimmed);
    if (kMatch != null) {
      final base = double.tryParse(kMatch.group(1)!.replaceAll(',', '.'));
      if (base != null) {
        extractedAmount = base * 1000;
        matchedAmountStr = kMatch.group(0);
      }
    }

    if (extractedAmount == null) {
      final currMatch = RegExp(r'(?:rp|\$)\s*([\d.,]+)', caseSensitive: false).firstMatch(trimmed);
      if (currMatch != null) {
        final val = _cleanNumber(currMatch.group(1)!);
        if (val != null) {
          extractedAmount = val;
          matchedAmountStr = currMatch.group(0);
        }
      }
    }

    if (extractedAmount == null) {
      final pureNumMatch = RegExp(r'\b(\d{4,9})\b').firstMatch(trimmed);
      if (pureNumMatch != null) {
        extractedAmount = double.tryParse(pureNumMatch.group(1)!);
        matchedAmountStr = pureNumMatch.group(0);
      }
    }

    if (extractedAmount == null) return null;

    // Detect pocket keywords (e.g. BCA, Mandiri, GoPay, OVO, Cash, Dana)
    String? detectedPocket;
    final pocketKeywords = ['bca', 'mandiri', 'bni', 'bri', 'gopay', 'ovo', 'dana', 'cash', 'tunai', 'jago'];
    for (final pk in pocketKeywords) {
      if (RegExp('\\b$pk\\b', caseSensitive: false).hasMatch(trimmed)) {
        detectedPocket = pk.toUpperCase();
        break;
      }
    }

    // Clean text to extract title/merchant
    var cleanTitle = trimmed;
    if (matchedAmountStr != null) {
      cleanTitle = cleanTitle.replaceAll(matchedAmountStr, '');
    }
    final removeWords = [
      'spent',
      'paid',
      'bayar',
      'beli',
      'makan',
      'for',
      'at',
      'di',
      'pakai',
      'using',
      'via',
      'with',
      'dengan',
      'ke',
      'to',
    ];
    for (final w in removeWords) {
      cleanTitle = cleanTitle.replaceAll(RegExp('\\b$w\\b', caseSensitive: false), ' ');
    }
    if (detectedPocket != null) {
      cleanTitle = cleanTitle.replaceAll(RegExp('\\b${detectedPocket.toLowerCase()}\\b', caseSensitive: false), ' ');
    }
    cleanTitle = cleanTitle.replaceAll(RegExp(r'\s+'), ' ').trim();

    final title = cleanTitle.isNotEmpty ? cleanTitle : 'Expense';
    final category = _merchantService.inferCategoryForMerchant(title) ?? 'food';

    return TransactionDraft(
      title: title,
      amount: extractedAmount,
      category: category,
      pocketName: detectedPocket,
      date: DateTime.now(),
      notes: 'Logged via Peggy AI Quick Add',
    );
  }

  double? _cleanNumber(String str) {
    final cleaned = str.replaceAll(RegExp(r'[^\d.,]'), '');
    if (cleaned.isEmpty) return null;
    if (cleaned.contains('.') && cleaned.contains(',')) {
      return double.tryParse(cleaned.replaceAll('.', '').replaceAll(',', '.'));
    } else if (cleaned.contains('.')) {
      final parts = cleaned.split('.');
      if (parts.last.length == 3) {
        return double.tryParse(cleaned.replaceAll('.', ''));
      }
      return double.tryParse(cleaned);
    } else if (cleaned.contains(',')) {
      final parts = cleaned.split(',');
      if (parts.last.length == 3) {
        return double.tryParse(cleaned.replaceAll(',', ''));
      }
      return double.tryParse(cleaned.replaceAll(',', '.'));
    }
    return double.tryParse(cleaned);
  }
}
