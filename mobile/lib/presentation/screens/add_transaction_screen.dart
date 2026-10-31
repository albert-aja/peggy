import 'package:peggy/domain/services/peep_shield_service.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/presentation/widgets/master_data_icon.dart';
import 'package:peggy/presentation/widgets/tag_autocomplete.dart';
import 'package:flutter/services.dart';
import 'package:collection/collection.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;
import 'package:peggy/core/utils/currency_amount_helper.dart';
import 'package:peggy/core/utils/tag_utils.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/institution_model.dart';
import 'package:peggy/data/models/merchant_model.dart';
import 'package:peggy/domain/services/category_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/merchant_service.dart';
import 'package:peggy/domain/services/merchant_category_memory.dart';
import 'package:peggy/domain/services/entry_preference_memory.dart';
import 'package:peggy/domain/services/personalization_metrics.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/domain/services/receipt_ocr_service.dart';
import 'package:peggy/domain/services/ai/gemini_ai_service.dart';
import 'package:peggy/domain/services/institution_service.dart';
import 'package:peggy/domain/services/qris_parser.dart';
import 'package:peggy/domain/services/bank_launcher_service.dart';
import 'package:peggy/presentation/screens/qris_scanner_screen.dart';
import 'package:peggy/presentation/screens/category_management_screen.dart';
import 'package:peggy/presentation/widgets/institution_badge.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/presentation/screens/master_data_requests_screen.dart';
import 'package:peggy/presentation/widgets/currency_conversion_scratchpad_sheet.dart';
import 'package:peggy/domain/models/receipt_attestation.dart';
import 'package:peggy/domain/services/receipt_attestation_service.dart';
import 'package:peggy/presentation/widgets/receipt_attestation_badge.dart';
import 'package:peggy/core/utils/amount_expression_parser.dart';
import 'package:peggy/presentation/widgets/inline_calculator_toolbar.dart';
import 'package:peggy/data/models/transaction_category_split.dart';
import 'package:peggy/presentation/widgets/category_split_editor.dart';
import 'package:peggy/presentation/widgets/form_discard_protection.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/offline_entry_pocket_cache.dart';
import 'package:peggy/domain/models/money_availability_summary.dart';
import 'package:peggy/domain/services/money_availability_service.dart';
import 'package:peggy/domain/services/step_up_auth_service.dart';
import 'package:peggy/data/models/auto_categorization_rule.dart';
import 'package:peggy/domain/services/auto_categorization_rule_service.dart';
import 'package:peggy/data/models/smart_rule_suggestion.dart';
import 'package:peggy/domain/services/smart_rule_suggester_service.dart';
import 'package:peggy/presentation/widgets/smart_rule_suggestion_sheet.dart';
import 'package:peggy/data/models/transaction_template.dart';
import 'package:peggy/domain/services/transaction_template_service.dart';
import 'package:peggy/presentation/widgets/manage_transaction_templates_sheet.dart';

class AddTransactionScreen extends StatefulWidget {
  final Transaction? transaction;
  final String? initialTitle;
  final DateTime? initialDate;
  final double? initialAmount;
  final TransactionType? initialType;
  final int? initialPocketId;

  const AddTransactionScreen({
    super.key,
    this.transaction,
    this.initialTitle,
    this.initialDate,
    this.initialAmount,
    this.initialType,
    this.initialPocketId,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  late TextEditingController _descriptionController;
  late TextEditingController _correctionReasonController;
  late DateTime _selectedDate;
  late TransactionType _selectedType;
  late String _selectedCategory;
  int? _selectedPocketId;
  final TransactionService _service = TransactionService();
  final PocketService _pocketService = PocketService();
  final CategoryService _categoryService = CategoryService();
  final ApiDataService _apiDataService = ApiDataService();
  final MerchantService _merchantService = MerchantService();
  String? _memoryUserScope = SupabaseAuthService().currentUserId;
  StreamSubscription<AuthState>? _memoryAuthSubscription;
  MerchantCategoryMemory get _merchantCategoryMemory =>
      MerchantCategoryMemory(userScope: SupabaseAuthService().currentUserId);
  EntryPreferenceMemory get _entryMemory =>
      EntryPreferenceMemory(userScope: SupabaseAuthService().currentUserId);
  List<EntrySuggestion> _entrySuggestions = [];
  final Set<EntryField> _explicitEntryFields = {};
  final Map<EntryField, Set<String>> _acceptedEntryValues = {};
  String? _acceptedEntryMerchant;
  final Map<EntryField, String> _shownEntrySuggestions = {};
  final Map<EntryField, String> _feedbackShownSuggestions = {};
  String? _feedbackMerchant;
  bool _learningEnabled = true;
  bool _learningSaving = false;
  BuildContext? _memoryDialogContext;
  final ReceiptOcrService _receiptOcrService = ReceiptOcrService();
  final InstitutionService _institutionService = InstitutionService();

  List<Pocket> _pockets = [];
  final OfflineEntryPocketCache _offlineEntryPocketCache =
      const OfflineEntryPocketCache();
  bool _entryPocketsOffline = false;
  List<Category> _categories = [];
  List<InstitutionModel> _institutions = [];
  List<Map<String, dynamic>> _merchantCandidates = [];
  bool _isSearchingMerchants = false;
  bool _categoryWasManuallySelected = false;
  bool _categoryMemoryApplied = false;
  String? _categoryMemoryEvidence;
  bool _memoryDecayEnabled = false;
  bool _memoryDecaySaving = false;
  int _memorySettingsRevision = 0;
  int _merchantQueryRevision = 0;
  final Stopwatch _entryWatch = Stopwatch();
  String? _metricsScope;
  bool _metricsLookupDone = false;
  bool _metricsCompleted = false;
  int? _metricsShownRevision;
  String? _selectedInstitution;
  String? _attachmentUrl;
  ReceiptAttestation? _receiptAttestation;
  final ReceiptAttestationService _attestationService =
      ReceiptAttestationService();
  String _selectedRegion = 'ID'; // 'ID' (Indonesia) or 'GLOBAL'
  String? _selectedSubcategoryId;
  QrisData? _scannedQris;
  final BankLauncherService _bankLauncherService = BankLauncherService();
  bool _isAddNominalMode = false;
  final FocusNode _amountFocusNode = FocusNode();
  AmountCalculationResult? _inlineCalcResult;
  bool _showCalculatorBar = false;
  bool _isSplitMode = false;
  List<TransactionCategorySplit> _splits = [];
  String? _detectedReceiptCurrency;
  double? _detectedReceiptForeignAmount;
  String? _detectedReceiptSymbol;
  final AutoCategorizationRuleService _autoRuleService =
      AutoCategorizationRuleService();
  AutoCategorizationRule? _activeMatchedRule;
  final TransactionTemplateService _templateService =
      TransactionTemplateService();
  bool _isCommitted = false;

  bool get _isFormDirty {
    if (_isCommitted) return false;
    if (widget.transaction != null) {
      final tx = widget.transaction!;
      final currentAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;
      final isAmountChanged = (currentAmount - tx.amount).abs() > 0.001;
      final isTitleChanged = _titleController.text.trim() != tx.title;
      final isDescChanged = _descriptionController.text.trim() != (tx.description ?? '');
      final isTypeChanged = _selectedType != tx.type;
      final isCategoryChanged = _selectedCategory != tx.category;
      final isPocketChanged = _selectedPocketId != tx.pocketId;
      final isDateChanged = _selectedDate.year != tx.date.year ||
          _selectedDate.month != tx.date.month ||
          _selectedDate.day != tx.date.day;
      final isSplitsChanged = _splits.isNotEmpty;
      return isAmountChanged ||
          isTitleChanged ||
          isDescChanged ||
          isTypeChanged ||
          isCategoryChanged ||
          isPocketChanged ||
          isDateChanged ||
          isSplitsChanged;
    }
    final rawAmount = _amountController.text.trim();
    final hasAmount = rawAmount.isNotEmpty && rawAmount != '0' && rawAmount != '0.00';
    final hasTitle = _titleController.text.trim().isNotEmpty;
    final hasDesc = _descriptionController.text.trim().isNotEmpty;
    final hasAttachment = _attachmentUrl != null;
    final hasQris = _scannedQris != null;
    final hasSplits = _splits.isNotEmpty;
    return hasAmount || hasTitle || hasDesc || hasAttachment || hasQris || hasSplits;
  }

  String _getActiveCurrency() {
    if (_selectedPocketId != null) {
      final pocket = _pockets.firstWhereOrNull(
        (p) => int.tryParse(p.id) == _selectedPocketId,
      );
      if (pocket != null && pocket.currency.isNotEmpty) {
        return pocket.currency;
      }
    }
    try {
      final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
      return themeProvider.currency;
    } catch (_) {
      return 'IDR';
    }
  }

  void _markEntryExplicit(EntryField field) {
    final shown = _shownEntrySuggestions[field];
    if (shown != null) {
      _feedbackShownSuggestions[field] = shown;
    } else {
      _feedbackShownSuggestions.remove(field);
    }
    _feedbackMerchant = EntryPreferenceMemory.merchantKey(
      _titleController.text,
    );
    if (field != EntryField.category) {
      _explicitEntryFields.add(field);
    }
    _acceptedEntryValues.remove(field);
  }

  void _onNominalPillTapped(double pillAmount, {bool forceAdd = false}) {
    _markEntryExplicit(EntryField.amount);
    HapticFeedback.lightImpact();
    final isAdd = forceAdd || _isAddNominalMode;
    double current = 0.0;
    final rawText = _amountController.text.trim();
    if (AmountExpressionParser.isMathExpression(rawText)) {
      current = AmountExpressionParser.tryEvaluate(rawText) ?? 0.0;
    } else {
      current = double.tryParse(rawText.replaceAll(',', '')) ?? 0.0;
    }
    final nextAmount = isAdd ? (current + pillAmount) : pillAmount;

    final currency = _getActiveCurrency();
    final isZeroDec = CurrencyAmountHelper.isZeroDecimal(currency);
    setState(() {
      _amountController.text = isZeroDec
          ? nextAmount.toStringAsFixed(0)
          : (nextAmount % 1 == 0
                ? nextAmount.toInt().toString()
                : nextAmount.toStringAsFixed(2));
      _amountController.selection = TextSelection.fromPosition(
        TextPosition(offset: _amountController.text.length),
      );
      _inlineCalcResult = null;
    });
  }

  Future<void> _openCurrencyScratchpad(
    String activeCurrency, {
    String? initialForeignCurrency,
    double? initialForeignAmount,
  }) async {
    HapticFeedback.lightImpact();
    final currentParsed = double.tryParse(
      _amountController.text.trim().replaceAll(',', ''),
    );
    final result = await CurrencyConversionScratchpadSheet.show(
      context,
      targetCurrency: activeCurrency,
      initialForeignCurrency:
          initialForeignCurrency ?? _detectedReceiptCurrency,
      initialForeignAmount:
          initialForeignAmount ??
          _detectedReceiptForeignAmount ??
          ((currentParsed != null && currentParsed > 0) ? currentParsed : null),
    );

    if (result != null && mounted) {
      _markEntryExplicit(EntryField.amount);
      final isZeroDec = CurrencyAmountHelper.isZeroDecimal(activeCurrency);
      final formattedAmount = isZeroDec
          ? result.convertedAmount.round().toString()
          : (result.convertedAmount % 1 == 0
                ? result.convertedAmount.toInt().toString()
                : result.convertedAmount.toStringAsFixed(2));

      setState(() {
        _amountController.text = formattedAmount;
        _amountController.selection = TextSelection.fromPosition(
          TextPosition(offset: _amountController.text.length),
        );
        _detectedReceiptCurrency = null;
        _detectedReceiptForeignAmount = null;
        _detectedReceiptSymbol = null;

        if (result.appendToDescription &&
            result.note != null &&
            result.note!.isNotEmpty) {
          final existingDesc = _descriptionController.text.trim();
          if (existingDesc.isEmpty) {
            _descriptionController.text = result.note!;
          } else if (!existingDesc.contains(result.foreignCurrency)) {
            _descriptionController.text = '$existingDesc\n${result.note!}';
          }
        }
      });

      final targetSym = CurrencyAmountHelper.getSymbol(activeCurrency);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '💱 Converted ${result.foreignCurrency} ${result.foreignAmount.toStringAsFixed(CurrencyAmountHelper.isZeroDecimal(result.foreignCurrency) ? 0 : 2)} ➔ $targetSym$formattedAmount',
          ),
          backgroundColor: Colors.teal.shade700,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _applyTemplateToForm(TransactionTemplate template) {
    HapticFeedback.lightImpact();
    final activeCurrency = _getActiveCurrency();
    final isZeroDec = CurrencyAmountHelper.isZeroDecimal(activeCurrency);

    setState(() {
      _titleController.text = template.title;
      _amountController.text = isZeroDec
          ? template.amount.toStringAsFixed(0)
          : (template.amount % 1 == 0
              ? template.amount.toInt().toString()
              : template.amount.toStringAsFixed(2));
      _selectedType = template.type;
      _selectedCategory = template.category;
      if (template.pocketId != null) {
        _selectedPocketId = template.pocketId;
      }
      if (template.institution != null && template.institution!.isNotEmpty) {
        _selectedInstitution = template.institution;
      }
      if (template.description != null && template.description!.isNotEmpty) {
        _descriptionController.text = template.description!;
      }
      _inlineCalcResult = null;
      _categoryWasManuallySelected = true;
    });

    _markEntryExplicit(EntryField.amount);
    _markEntryExplicit(EntryField.category);

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('⚡ Applied preset "${template.title}"'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveCurrentFormAsPreset() async {
    final title = _titleController.text.trim();
    final rawAmount = _amountController.text.trim().replaceAll(',', '');
    final amount = double.tryParse(rawAmount) ?? 0.0;

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title to save preset')),
      );
      return;
    }
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an amount > 0')),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    final template = TransactionTemplate(
      id: '',
      title: title,
      amount: amount,
      type: _selectedType,
      category: _selectedCategory,
      pocketId: _selectedPocketId,
      institution: _selectedInstitution,
      description: _descriptionController.text.trim(),
    );

    await _templateService.createTemplate(template);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚡ Saved "$title" as 1-tap Fast Preset!'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildFastPresetsBar(BuildContext context) {
    return AnimatedBuilder(
      animation: _templateService,
      builder: (context, _) {
        final presets = _templateService.activeTemplates;
        if (presets.isEmpty) return const SizedBox.shrink();

        final isDark = Theme.of(context).brightness == Brightness.dark;
        final currency = _getActiveCurrency();
        final sym = CurrencyAmountHelper.getSymbol(currency);
        final isZeroDec = CurrencyAmountHelper.isZeroDecimal(currency);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bolt_rounded, color: Colors.amber, size: 18),
                const SizedBox(width: 4),
                const Text(
                  'Fast Presets',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                InkWell(
                  onTap: () {
                    ManageTransactionTemplatesSheet.show(
                      context,
                      service: _templateService,
                      onSelectTemplate: _applyTemplateToForm,
                    );
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      'Manage ⚙️',
                      style: TextStyle(fontSize: 11, color: Colors.blue),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: presets.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  if (index == presets.length) {
                    return ActionChip(
                      key: const ValueKey('save_current_as_preset_pill'),
                      avatar: const Icon(Icons.bookmark_add_outlined, size: 14),
                      label: const Text('+ Save Form', style: TextStyle(fontSize: 11)),
                      visualDensity: VisualDensity.compact,
                      onPressed: _saveCurrentFormAsPreset,
                    );
                  }

                  final t = presets[index];
                  final formattedAmt = isZeroDec
                      ? NumberFormat('#,###', 'id_ID').format(t.amount)
                      : NumberFormat('#,##0.00', 'id_ID').format(t.amount);

                  return ActionChip(
                    key: ValueKey('fast_preset_pill_${t.id}'),
                    avatar: Text(
                      t.icon ?? (t.category == 'food' ? '☕' : (t.category == 'transport' ? '🚇' : '⚡')),
                      style: const TextStyle(fontSize: 12),
                    ),
                    label: Text(
                      '${t.title} ($sym $formattedAmt)',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                    backgroundColor: isDark
                        ? const Color(0xFF1E293B)
                        : Colors.amber.shade50,
                    side: BorderSide(
                      color: t.isPinned
                          ? Colors.amber.shade400
                          : (isDark ? Colors.grey[700]! : Colors.grey[300]!),
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _applyTemplateToForm(t),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNominalPillsRow(
    BuildContext context,
    String activeCurrency,
    String symbol,
  ) {
    final pills = CurrencyAmountHelper.getNominalPills(activeCurrency);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).primaryColor;

    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          // Calculator Quick Pill Toggle
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              key: const ValueKey('calc_toolbar_pill'),
              avatar: const Icon(Icons.calculate_rounded, size: 14),
              label: const Text('🧮 Calc'),
              selected: _showCalculatorBar,
              onSelected: (val) {
                HapticFeedback.selectionClick();
                setState(() => _showCalculatorBar = val);
              },
              backgroundColor: isDark
                  ? const Color(0xFF1E2822)
                  : Colors.green.shade50,
              selectedColor: primary.withValues(alpha: 0.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.green.withValues(alpha: 0.3)),
              ),
              labelStyle: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.greenAccent : Colors.green.shade800,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              visualDensity: VisualDensity.compact,
            ),
          ),
          // Foreign Currency FX Scratchpad Quick Pill
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ActionChip(
              key: const ValueKey('fx_scratchpad_pill'),
              avatar: const Icon(Icons.currency_exchange_rounded, size: 14),
              label: const Text('💱 FX Scratchpad'),
              backgroundColor: isDark
                  ? const Color(0xFF1B2A32)
                  : Colors.teal.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: primary.withValues(alpha: 0.3)),
              ),
              labelStyle: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.tealAccent : Colors.teal.shade800,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              visualDensity: VisualDensity.compact,
              onPressed: () => _openCurrencyScratchpad(
                activeCurrency,
                initialForeignCurrency: _detectedReceiptCurrency,
                initialForeignAmount: _detectedReceiptForeignAmount,
              ),
            ),
          ),
          if (_detectedReceiptCurrency != null)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ActionChip(
                key: const ValueKey('detected_fx_receipt_pill'),
                avatar: const Icon(
                  Icons.travel_explore,
                  size: 14,
                  color: Colors.tealAccent,
                ),
                label: Text(
                  '💱 ${_detectedReceiptSymbol ?? _detectedReceiptCurrency} ${_detectedReceiptForeignAmount != null ? (CurrencyAmountHelper.isZeroDecimal(_detectedReceiptCurrency!) ? _detectedReceiptForeignAmount!.toStringAsFixed(0) : _detectedReceiptForeignAmount!.toStringAsFixed(2)) : ""} ➔ Convert',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                backgroundColor: isDark
                    ? Colors.teal.shade900
                    : Colors.teal.shade700,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Colors.tealAccent, width: 1.2),
                ),
                labelStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                visualDensity: VisualDensity.compact,
                onPressed: () => _openCurrencyScratchpad(
                  activeCurrency,
                  initialForeignCurrency: _detectedReceiptCurrency,
                  initialForeignAmount: _detectedReceiptForeignAmount,
                ),
              ),
            ),
          // Mode toggle: Set vs Add (+)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              key: const ValueKey('nominal_pill_mode_toggle'),
              label: Text(_isAddNominalMode ? '+ Add' : '= Set'),
              selected: _isAddNominalMode,
              onSelected: (val) {
                HapticFeedback.selectionClick();
                setState(() => _isAddNominalMode = val);
              },
              backgroundColor: isDark ? Colors.grey[850] : Colors.grey[200],
              selectedColor: primary.withValues(alpha: 0.2),
              labelStyle: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: _isAddNominalMode
                    ? primary
                    : (isDark ? Colors.grey[300] : Colors.black87),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              visualDensity: VisualDensity.compact,
            ),
          ),
          ...pills.map((amt) {
            final formatted = CurrencyAmountHelper.formatNominalPill(
              amt,
              activeCurrency,
            );
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ActionChip(
                key: ValueKey('nominal_pill_$formatted'),
                label: Text(
                  _isAddNominalMode
                      ? '+$symbol$formatted'
                      : '$symbol$formatted',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.grey[200] : Colors.grey[800],
                  ),
                ),
                backgroundColor: isDark ? Colors.grey[850] : Colors.grey[100],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                visualDensity: VisualDensity.compact,
                onPressed: () => _onNominalPillTapped(amt),
              ),
            );
          }),
        ],
      ),
    );
  }

  Future<void> _loadRecentPreferences() async {
    if (widget.transaction != null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final recentPocketId = prefs.getInt('recent_pocket_id');
      final recentCategory = prefs.getString('recent_category_id');
      final recentInstitution = prefs.getString('recent_institution');

      if (mounted) {
        setState(() {
          if (widget.initialPocketId == null &&
              recentPocketId != null &&
              _pockets.any((p) => int.tryParse(p.id) == recentPocketId)) {
            _selectedPocketId = recentPocketId;
          }
          if (recentCategory != null) {
            _selectedCategory = recentCategory;
          }
          if (recentInstitution != null) {
            _selectedInstitution = recentInstitution;
          }
        });
      }
    } catch (_) {}
  }

  List<Category> _getRecentCategories() {
    if (widget.transaction != null || _categories.isEmpty) return [];

    final categoryById = {
      for (final category in _categories) category.id: category,
    };
    final counts = <String, int>{};
    final latestUse = <String, DateTime>{};
    for (final transaction in _service.getAllTransactions()) {
      final categoryId = transaction.category;
      if (transaction.type != _selectedType ||
          transaction.isSplit ||
          !categoryById.containsKey(categoryId)) {
        continue;
      }
      counts.update(categoryId, (count) => count + 1, ifAbsent: () => 1);
      final previousUse = latestUse[categoryId];
      if (previousUse == null || transaction.date.isAfter(previousUse)) {
        latestUse[categoryId] = transaction.date;
      }
    }

    final categoryIds = counts.keys.toList()
      ..sort((left, right) {
        final byFrequency = counts[right]!.compareTo(counts[left]!);
        if (byFrequency != 0) return byFrequency;
        final byRecency = latestUse[right]!.compareTo(latestUse[left]!);
        return byRecency != 0 ? byRecency : left.compareTo(right);
      });
    return categoryIds.take(5).map((id) => categoryById[id]!).toList();
  }

  List<MerchantModel> _getRecentVerifiedMerchants() {
    if (widget.transaction != null) return [];

    final categoryIds = _categories.map((category) => category.id).toSet();
    final merchantsByName = {
      for (final merchant in _merchantService.getSuggestedMerchants(
        countryCode: _selectedRegion,
      ))
        if (merchant.isVerified && categoryIds.contains(merchant.categoryId))
          merchant.name.toLowerCase(): merchant,
    };
    final counts = <String, int>{};
    final latestUse = <String, DateTime>{};
    for (final transaction in _service.getAllTransactions()) {
      if (transaction.type != _selectedType) continue;
      final brand = _merchantService
          .analyzeMerchantText(transaction.title)
          .matchedBrand;
      final key = brand?.toLowerCase();
      if (key == null || !merchantsByName.containsKey(key)) continue;

      counts.update(key, (count) => count + 1, ifAbsent: () => 1);
      final previousUse = latestUse[key];
      if (previousUse == null || transaction.date.isAfter(previousUse)) {
        latestUse[key] = transaction.date;
      }
    }

    final merchantNames = counts.keys.toList()
      ..sort((left, right) {
        final byFrequency = counts[right]!.compareTo(counts[left]!);
        if (byFrequency != 0) return byFrequency;
        final byRecency = latestUse[right]!.compareTo(latestUse[left]!);
        return byRecency != 0 ? byRecency : left.compareTo(right);
      });
    return merchantNames.take(5).map((name) => merchantsByName[name]!).toList();
  }

  Widget _buildRecentCategoryPicks() {
    final categories = _getRecentCategories();
    if (categories.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent categories',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          SingleChildScrollView(
            key: const ValueKey('recent_category_picks'),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: categories.map((category) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    key: ValueKey('recent_category_${category.id}'),
                    avatar: CategoryIcon(
                      category: category,
                      size: 16,
                      color: category.color,
                    ),
                    label: Text(
                      category.getName(AppLocalizations.of(context)!),
                    ),
                    selected: category.id == _selectedCategory,
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = category.id;
                        _selectedSubcategoryId = null;
                        _categoryWasManuallySelected = true;
                        _markEntryExplicit(EntryField.category);
                        _categoryMemoryApplied = false;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentMerchantPicks() {
    final merchants = _getRecentVerifiedMerchants();
    if (merchants.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent verified merchants',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          SingleChildScrollView(
            key: const ValueKey('recent_merchant_picks'),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: merchants.map((merchant) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    key: ValueKey('recent_merchant_${merchant.id}'),
                    avatar: const Icon(Icons.verified, size: 14),
                    label: Text(merchant.name),
                    onPressed: () async {
                      setState(() {
                        _titleController.text = merchant.name;
                        _merchantCandidates = [];
                        _selectedCategory = merchant.categoryId;
                        _selectedSubcategoryId = null;
                        _categoryWasManuallySelected = false;
                        _categoryMemoryApplied = false;
                      });
                      final revision = ++_merchantQueryRevision;
                      await _applySavedMerchantCategory(
                        merchant.name,
                        revision: revision,
                      );
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _searchMerchants(String query) async {
    final trimmed = query.trim();
    final revision = ++_merchantQueryRevision;
    setState(() {
      _entrySuggestions = [];
      _shownEntrySuggestions.clear();
      _acceptedEntryValues.clear();
      _feedbackShownSuggestions.clear();
    });

    if (trimmed.length < 2) {
      if (mounted) {
        setState(() {
          _categoryWasManuallySelected = false;
          _categoryMemoryApplied = false;
          _merchantCandidates = [];
        });
      }
      return;
    }

    final parsedAmount = double.tryParse(
      _amountController.text.trim().replaceAll(',', ''),
    );
    final ruleMatch = _autoRuleService.match(trimmed, amount: parsedAmount);
    if (ruleMatch != null) {
      setState(() {
        _categoryWasManuallySelected = false;
        _categoryMemoryApplied = false;
        _activeMatchedRule = ruleMatch.rule;
        if (_categories
            .any((category) => category.id == ruleMatch.targetCategoryId)) {
          _selectedCategory = ruleMatch.targetCategoryId;
        }
        if (ruleMatch.targetSubcategoryId != null) {
          _selectedSubcategoryId = ruleMatch.targetSubcategoryId;
        }
        if (ruleMatch.targetTags.isNotEmpty) {
          for (final tag in ruleMatch.targetTags) {
            _descriptionController.text =
                TagUtils.append(_descriptionController.text, tag);
          }
        }
      });
    } else {
      _activeMatchedRule = null;
      final autoCategory = _merchantService.inferCategoryForMerchant(trimmed);
      setState(() {
        _categoryWasManuallySelected = false;
        _categoryMemoryApplied = false;
        if (autoCategory != null &&
            _categories.any((category) => category.id == autoCategory)) {
          _selectedCategory = autoCategory;
        }
      });

      await _applySavedMerchantCategory(trimmed, revision: revision);
    }

    if (!mounted || revision != _merchantQueryRevision) return;
    setState(() => _isSearchingMerchants = true);
    try {
      final results = await _merchantService.searchMerchants(
        trimmed,
        countryCode: _selectedRegion,
      );
      if (mounted && revision == _merchantQueryRevision) {
        setState(() {
          _merchantCandidates = results;
          _isSearchingMerchants = false;
        });
      }
    } catch (_) {
      if (mounted && revision == _merchantQueryRevision) {
        setState(() => _isSearchingMerchants = false);
      }
    }
  }

  Future<void> _applySavedMerchantCategory(
    String merchantName, {
    required int revision,
  }) async {
    if (!mounted || revision != _merchantQueryRevision) return;
    setState(() {
      _entrySuggestions = [];
      _shownEntrySuggestions.clear();
      _categoryMemoryApplied = false;
      if (_acceptedEntryMerchant !=
          EntryPreferenceMemory.merchantKey(merchantName)) {
        _acceptedEntryValues.clear();
      }
      if (_feedbackMerchant !=
          EntryPreferenceMemory.merchantKey(merchantName)) {
        _feedbackShownSuggestions.clear();
      }
    });
    if (_memoryUserScope != SupabaseAuthService().currentUserId) {
      _handleMemoryAccountChange();
      return;
    }
    final normalized = _merchantService.analyzeMerchantText(merchantName);
    final memoryMerchant = normalized.matchedBrand ?? normalized.cleanName;
    final memory = _entryMemory;
    try {
      final type = _selectedType;
      final currency = _getActiveCurrency();
      // "cold" means the first lookup within this form instance, not a
      // process-level cold start.
      final cold = !_metricsLookupDone;
      _metricsLookupDone = true;
      final lookupWatch = Stopwatch()..start();
      final suggestionsFuture = memory.suggest(
        merchant: memoryMerchant,
        type: type,
        currency: currency,
        categories: _categories.map((category) => category.id).toSet(),
        pockets: SupabaseAuthService().isAuthenticated && !_entryPocketsOffline
            ? _pockets
                  .where((p) => p.currency == currency)
                  .map((p) => p.id)
                  .toSet()
            : {},
        tags: _service.getAllTags().toSet(),
      );
      final List<EntrySuggestion> suggestions;
      try {
        suggestions = await suggestionsFuture;
      } finally {
        lookupWatch.stop();
        _recordMetrics(
          memory.userScope,
          (metrics) => metrics.recordLookup(lookupWatch.elapsed, cold: cold),
        );
      }
      final pocketSuggestion = suggestions.firstWhereOrNull(
        (item) => item.field == EntryField.pocket,
      );
      if (pocketSuggestion != null) {
        suggestions.remove(pocketSuggestion);
      }
      if (pocketSuggestion != null && !_entryPocketsOffline) {
        unawaited(
          _verifyPocketCandidate(
            pocketSuggestion,
            revision,
            memory.userScope,
            merchantName,
            type,
            currency,
          ),
        );
      }
      if (!mounted ||
          revision != _merchantQueryRevision ||
          memory.userScope != SupabaseAuthService().currentUserId ||
          _titleController.text.trim() != merchantName.trim() ||
          type != _selectedType ||
          currency != _getActiveCurrency()) {
        return;
      }
      setState(() {
        _entrySuggestions = suggestions;
        for (final item in suggestions) {
          if (item.field != EntryField.category) {
            _shownEntrySuggestions[item.field] = item.value;
          }
        }
      });
      if (_learningEnabled &&
          !_isSplitMode &&
          suggestions.any((item) => item.field != EntryField.category)) {
        _recordSuggestionShown(memory.userScope, revision);
      }
      final suggestion = suggestions
          .firstWhereOrNull((s) => s.field == EntryField.category)
          ?.evidence;
      final preferredCategory = suggestion?.isEligible == true
          ? suggestion!.valueId
          : null;
      if (mounted &&
          memory.userScope == SupabaseAuthService().currentUserId &&
          revision == _merchantQueryRevision &&
          widget.transaction == null &&
          !_categoryWasManuallySelected &&
          _titleController.text.trim() == merchantName.trim() &&
          preferredCategory != null &&
          _categories.any((category) => category.id == preferredCategory)) {
        setState(() {
          _selectedCategory = preferredCategory;
          _selectedSubcategoryId = null;
          _categoryMemoryApplied = true;
          _shownEntrySuggestions[EntryField.category] = preferredCategory;
          _categoryMemoryEvidence =
              '${(suggestion!.weightedShare * 100).round()}% weighted preference share '
              'from ${suggestion.effectiveEvidence.toStringAsFixed(1)} effective corrections. '
              'Not a probability.';
        });
        _recordSuggestionShown(memory.userScope, revision);
      }
    } catch (error) {
      if (mounted && revision == _merchantQueryRevision) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not read local merchant category memory: $error',
            ),
          ),
        );
      }
    }
  }

  Future<void> _verifyPocketCandidate(
    EntrySuggestion item,
    int revision,
    String? scope,
    String merchant,
    TransactionType type,
    String currency,
  ) async {
    bool current() =>
        mounted &&
        scope != null &&
        scope == SupabaseAuthService().currentUserId &&
        revision == _merchantQueryRevision &&
        merchant.trim() == _titleController.text.trim() &&
        type == _selectedType &&
        currency == _getActiveCurrency() &&
        _learningEnabled;
    try {
      final eligibility = PocketEntryEligibility.fromJson(
        await _apiDataService.getPocketEntryEligibility(
          item.value,
          transactionType: type.name,
        ),
      );
      if (!current()) return;
      if (!eligibility.permits(
            pocketId: item.value,
            transactionType: type.name,
            currency: currency,
          ) ||
          !_pockets.any((p) => p.id == item.value)) {
        throw StateError('Pocket is unavailable');
      }
      final verified = eligibility.pocket!;
      setState(() {
        _pockets = [
          for (final p in _pockets) p.id == verified.id ? verified : p,
        ];
        _entrySuggestions = [..._entrySuggestions, item];
        _shownEntrySuggestions[item.field] = item.value;
      });
      if (!_isSplitMode) _recordSuggestionShown(scope, revision);
    } catch (error) {
      if (mounted && current()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Pocket suggestion withheld; access could not be verified: $error',
            ),
          ),
        );
      }
    }
  }

  void _handleMemoryAccountChange() {
    final currentScope = SupabaseAuthService().currentUserId;
    if (!mounted || currentScope == _memoryUserScope) return;
    final dialog = _memoryDialogContext;
    if (dialog != null && dialog.mounted) Navigator.of(dialog).pop();
    _memoryDialogContext = null;
    setState(() {
      _memoryUserScope = currentScope;
      ++_merchantQueryRevision;
      _categoryMemoryApplied = false;
      _memoryDecayEnabled = false;
      _memoryDecaySaving = false;
      _entrySuggestions = [];
      _explicitEntryFields.clear();
      _acceptedEntryValues.clear();
      _shownEntrySuggestions.clear();
      _learningEnabled = true;
      _feedbackShownSuggestions.clear();
      _learningSaving = false;
      _pockets = [];
      _entryPocketsOffline = false;
      _selectedPocketId = null;
      _categoryWasManuallySelected = false;
      _selectedSubcategoryId = null;
      _merchantCandidates = [];
      _isSearchingMerchants = false;
      _selectedCategory = _categories.isNotEmpty
          ? _categories.first.id
          : 'food';
    });
    unawaited(_loadMemoryDecaySetting());
    unawaited(_refreshEntryPockets());
  }

  Future<void> _loadMemoryDecaySetting() async {
    final memory = _merchantCategoryMemory;
    final revision = ++_memorySettingsRevision;
    try {
      final enabled = await memory.isDecayEnabled();
      final learningEnabled = await _entryMemory.isEnabled();
      if (mounted &&
          revision == _memorySettingsRevision &&
          memory.userScope == SupabaseAuthService().currentUserId) {
        setState(() {
          _memoryDecayEnabled = enabled;
          _learningEnabled = learningEnabled;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not read local decay setting: $error')),
        );
      }
    }
  }

  Future<void> _setMemoryDecay(bool enabled) async {
    final memory = _merchantCategoryMemory;
    final revision = ++_memorySettingsRevision;
    ++_merchantQueryRevision;
    setState(() {
      _memoryDecaySaving = true;
      _isSearchingMerchants = false;
    });
    try {
      await memory.setDecayEnabled(enabled);
      if (!mounted ||
          revision != _memorySettingsRevision ||
          memory.userScope != SupabaseAuthService().currentUserId) {
        return;
      }
      setState(() {
        _memoryDecayEnabled = enabled;
        // Policy changes never rewrite a category already displayed in the form.
        _categoryMemoryApplied = false;
        _entrySuggestions = [];
        _shownEntrySuggestions.clear();
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save local decay setting: $error')),
        );
      }
    } finally {
      if (mounted && revision == _memorySettingsRevision) {
        setState(() => _memoryDecaySaving = false);
      }
    }
  }

  Future<void> _forgetMerchantPreference({bool resetAll = false}) async {
    final memory = _entryMemory;
    final normalized = _merchantService.analyzeMerchantText(
      _titleController.text,
    );
    final merchant = normalized.matchedBrand ?? normalized.cleanName;
    try {
      ++_merchantQueryRevision;
      if (resetAll) {
        await memory.reset();
      } else {
        await memory.forget(merchant);
      }
      if (!mounted || memory.userScope != SupabaseAuthService().currentUserId) {
        return;
      }
      setState(() {
        _categoryMemoryApplied = false;
        _categoryWasManuallySelected = false;
        _entrySuggestions = [];
        _explicitEntryFields.clear();
        _acceptedEntryValues.clear();
        _shownEntrySuggestions.clear();
        _feedbackShownSuggestions.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            resetAll
                ? 'Local entry memory cleared for this account.'
                : 'Merchant preference forgotten. Current category unchanged.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not clear local entry memory: $error')),
        );
      }
    }
  }

  Future<void> _setLearningEnabled(bool enabled) async {
    final memory = _entryMemory;
    final revision = ++_memorySettingsRevision;
    setState(() => _learningSaving = true);
    try {
      await memory.setEnabled(enabled);
      if (!mounted ||
          revision != _memorySettingsRevision ||
          memory.userScope != SupabaseAuthService().currentUserId) {
        return;
      }
      setState(() {
        ++_merchantQueryRevision;
        _learningEnabled = enabled;
        _feedbackShownSuggestions.clear();
        _categoryMemoryApplied = false;
        _entrySuggestions = [];
        _shownEntrySuggestions.clear();
        _feedbackShownSuggestions.clear();
        _acceptedEntryValues.clear();
        _explicitEntryFields.clear();
        _categoryWasManuallySelected = false;
        _isSearchingMerchants = false;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update local learning: $error')),
        );
      }
    } finally {
      if (mounted && revision == _memorySettingsRevision) {
        setState(() => _learningSaving = false);
      }
    }
  }

  Future<void> _inspectEntryMemory() async {
    final memory = _entryMemory;
    try {
      final merchants = await memory.inspectMerchants();
      final details = <String, List<String>>{};
      for (final merchant in merchants) {
        details[merchant] = await memory.inspectDetails(merchant);
      }
      if (!mounted || memory.userScope != SupabaseAuthService().currentUserId) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          _memoryDialogContext = dialogContext;
          return StatefulBuilder(
            builder: (context, update) => AlertDialog(
              title: const Text('Local entry memory'),
              content: SizedBox(
                width: 440,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Local evidence only. Clearing it never changes transactions or balances.',
                      ),
                      if (merchants.isEmpty)
                        const Text('No learned preferences yet.'),
                      for (final merchant in merchants)
                        ExpansionTile(
                          title: Text(merchant),
                          children: [
                            for (final detail in details[merchant]!)
                              Text(detail),
                            TextButton(
                              onPressed: () async {
                                if (memory.userScope !=
                                    SupabaseAuthService().currentUserId) {
                                  return;
                                }
                                try {
                                  await memory.forget(merchant);
                                  if (!mounted ||
                                      !dialogContext.mounted ||
                                      memory.userScope !=
                                          SupabaseAuthService().currentUserId) {
                                    return;
                                  }
                                  update(() => merchants.remove(merchant));
                                  setState(() {
                                    _entrySuggestions = [];
                                    _categoryMemoryApplied = false;
                                    _categoryWasManuallySelected = false;
                                    _explicitEntryFields.clear();
                                    _acceptedEntryValues.clear();
                                    _shownEntrySuggestions.clear();
                                    ++_merchantQueryRevision;
                                  });
                                } catch (error) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(
                                      this.context,
                                    ).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Could not forget local preference: $error',
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                              child: const Text('Forget merchant'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Close'),
                ),
              ],
            ),
          );
        },
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not inspect local memory: $error')),
        );
      }
    } finally {
      _memoryDialogContext = null;
    }
  }

  Future<void> _applyEntrySuggestion(EntrySuggestion item) async {
    final scope = SupabaseAuthService().currentUserId;
    final merchant = EntryPreferenceMemory.merchantKey(_titleController.text);
    final currency = _getActiveCurrency();
    final type = _selectedType;
    final revision = _merchantQueryRevision;
    bool stillCurrent() =>
        mounted &&
        scope == SupabaseAuthService().currentUserId &&
        merchant == EntryPreferenceMemory.merchantKey(_titleController.text) &&
        currency == _getActiveCurrency() &&
        type == _selectedType &&
        revision == _merchantQueryRevision &&
        _learningEnabled &&
        _entrySuggestions.contains(item);
    if (!stillCurrent()) return;
    try {
      if (item.field == EntryField.pocket) {
        if (scope == null) throw StateError('Sign in to verify pocket access');
        final eligibility = PocketEntryEligibility.fromJson(
          await _apiDataService.getPocketEntryEligibility(
            item.value,
            transactionType: type.name,
          ),
        );
        if (!stillCurrent()) return;
        if (!eligibility.permits(
              pocketId: item.value,
              transactionType: type.name,
              currency: currency,
            ) ||
            !_pockets.any((p) => p.id == item.value)) {
          throw StateError(
            'Suggested pocket is unavailable in this transaction context',
          );
        }
        final verified = eligibility.pocket!;
        setState(() {
          _pockets = [
            for (final p in _pockets) p.id == verified.id ? verified : p,
          ];
          _selectedPocketId = int.parse(verified.id);
        });
      } else if (item.field == EntryField.amount) {
        final amount = double.tryParse(item.value);
        if (amount == null || !amount.isFinite || amount <= 0) {
          throw StateError('Suggested amount is invalid');
        }
        setState(() => _amountController.text = item.value);
      } else if (item.field == EntryField.note) {
        if (_descriptionController.text.trim().isNotEmpty) {
          final replace = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Replace current note?'),
              content: const Text(
                'Use the suggested note instead of the current draft note.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Use note'),
                ),
              ],
            ),
          );
          if (replace != true || !stillCurrent()) return;
        }
        setState(() => _descriptionController.text = item.value);
      } else if (item.field == EntryField.tag) {
        if (!_service.getAllTags().contains(item.value)) {
          throw StateError('Suggested tag is no longer available');
        }
        setState(
          () => _descriptionController.text = TagUtils.append(
            _descriptionController.text,
            item.value,
          ),
        );
      }
      if (!stillCurrent()) return;
      if (item.field == EntryField.tag) {
        _acceptedEntryValues.putIfAbsent(item.field, () => {}).add(item.value);
      } else {
        _acceptedEntryValues[item.field] = {item.value};
      }
      _feedbackShownSuggestions.remove(item.field);
      _acceptedEntryMerchant = merchant;
      _explicitEntryFields.remove(item.field);
    } catch (error) {
      if (mounted && stillCurrent()) {
        if (item.field == EntryField.pocket) {
          setState(() {
            _entrySuggestions.remove(item);
            _shownEntrySuggestions.remove(item.field);
          });
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not apply local suggestion: $error')),
        );
      }
    }
  }

  Widget _buildEntrySuggestions() {
    final suggestions = _entrySuggestions
        .where((s) => s.field != EntryField.category)
        .toList();
    if (suggestions.isEmpty || !_learningEnabled || _isSplitMode) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('On-device suggestions · tap to apply'),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final item in suggestions)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300, minHeight: 48),
                child: TextButton(
                  key: ValueKey(
                    'entry_suggestion_${item.field.name}_${item.value}',
                  ),
                  onPressed: () => _applyEntrySuggestion(item),
                  child: Text(
                    switch (item.field) {
                      EntryField.pocket =>
                        'Use pocket: ${_pockets.firstWhereOrNull((p) => p.id == item.value)?.name ?? item.value} (verify access)',
                      EntryField.amount =>
                        'Use amount: ${_getActiveCurrency()} ${item.value}',
                      EntryField.note => 'Use note: ${item.value}',
                      EntryField.tag => 'Add tag: #${item.value}',
                      EntryField.category => item.value,
                    },
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  void _showRequestMerchantDialog(String initialName) {
    final nameCtrl = TextEditingController(text: initialName);
    bool submitting = false;

    showDialog(
      context: context,
      builder: (mCtx) => StatefulBuilder(
        builder: (mCtx, setMState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.storefront, size: 22, color: Color(0xFF9333EA)),
              SizedBox(width: 8),
              Text(
                'Request Merchant',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Submit this business to Peggy\'s verified master data. You can still save and use this merchant in your transaction right away.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Merchant Name *',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(mCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) return;
                      setMState(() => submitting = true);
                      try {
                        final res = await _apiDataService.createMerchantRequest(
                          name: name,
                          countryCode: 'ID',
                        );
                        final ticket =
                            (res['ticketCode'] ?? res['ticket_code'] ?? 'MRC')
                                as String;
                        if (!mounted) return;
                        if (mCtx.mounted) {
                          Navigator.pop(mCtx);
                        }
                        setState(() {
                          _titleController.text = name;
                          _merchantCandidates = [];
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Merchant request $ticket submitted!',
                            ),
                            action: SnackBarAction(
                              label: 'View',
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const MasterDataRequestsScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      } catch (e) {
                        setMState(() => submitting = false);
                        if (mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text('Failed: $e')));
                        }
                      }
                    },
              child: submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Submit Request'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _metricsScope = SupabaseAuthService().currentUserId;
    _entryWatch.start();
    _recordMetrics(
      _metricsScope,
      (metrics) => metrics.event(PersonalizationEvent.entryStarted),
    );
    unawaited(_loadMemoryDecaySetting());
    try {
      _memoryAuthSubscription = SupabaseAuthService().authStateChanges.listen(
        (_) => _handleMemoryAccountChange(),
      );
    } on AssertionError {
      debugPrint(
        'Local learning account stream unavailable before auth initialization',
      );
    }
    if (!_autoRuleService.isInitialized) {
      unawaited(_autoRuleService.initialize());
    }
    if (!_templateService.isInitialized) {
      unawaited(_templateService.initialize());
    }
    _pockets = SupabaseAuthService().isAuthenticated
        ? []
        : _pocketService.getAll();
    _correctionReasonController = TextEditingController(
      text: widget.transaction?.correctionReason ?? '',
    );
    if (widget.transaction != null) {
      _titleController = TextEditingController(text: widget.transaction!.title);
      _amountController = TextEditingController(
        text: widget.transaction!.amount.toString(),
      );
      _descriptionController = TextEditingController(
        text: widget.transaction!.description ?? '',
      );
      _selectedDate = widget.transaction!.date;
      _selectedType = widget.transaction!.type;
      _selectedCategory = widget.transaction!.category;
      _selectedPocketId = widget.transaction!.pocketId;
      _selectedInstitution = widget.transaction!.institution;
      _attachmentUrl = widget.transaction!.attachmentUrl;
      _isSplitMode = widget.transaction!.isSplit;
      _splits = widget.transaction!.splits != null
          ? List.from(widget.transaction!.splits!)
          : [];
    } else {
      _titleController = TextEditingController(text: widget.initialTitle ?? '');
      _amountController = TextEditingController(
        text: widget.initialAmount != null
            ? widget.initialAmount!.toStringAsFixed(0)
            : '',
      );
      _descriptionController = TextEditingController();
      _selectedDate = widget.initialDate ?? DateTime.now();
      _selectedType = widget.initialType ?? TransactionType.expense;
      _selectedPocketId =
          widget.initialPocketId ??
          (_pockets.isNotEmpty ? int.tryParse(_pockets.first.id) : null);
      _selectedCategory = 'food';
      _selectedInstitution = 'Cash';
      _loadRecentPreferences();
    }

    _amountFocusNode.addListener(_onAmountFocusChanged);
    _amountController.addListener(_onAmountChanged);

    // Load categories and institutions based on selected type
    // Defer loading until after first frame so `context` and localization are available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
      _loadInstitutions();
      _loadExistingAttestation();
      _refreshEntryPockets();
    });
  }

  Future<void> _refreshEntryPockets() async {
    final scope = SupabaseAuthService().currentUserId;
    if (scope == null) return;
    final type = _selectedType;
    try {
      final decisions = await _apiDataService.getEntryEligiblePockets(
        transactionType: type.name,
      );
      if (!mounted ||
          scope != SupabaseAuthService().currentUserId ||
          type != _selectedType)
        return;
      final permitted = decisions
          .map(PocketEntryEligibility.fromJson)
          .where(
            (decision) =>
                decision.pocket != null &&
                decision.permits(
                  pocketId: decision.pocket!.id,
                  transactionType: type.name,
                  currency: decision.pocket!.currency,
                ),
          )
          .toList();
      final eligible = permitted.map((decision) => decision.pocket!).toList();
      unawaited(
        _guardLocal(
          'Offline pocket cache',
          () => _offlineEntryPocketCache.replaceFromVerifiedList(
            scope,
            permitted,
          ),
        ),
      );
      setState(() {
        _pockets = eligible;
        _entryPocketsOffline = false;
        if (!_pockets.any((p) => int.tryParse(p.id) == _selectedPocketId)) {
          _selectedPocketId =
              widget.transaction == null && widget.initialPocketId == null
              ? int.tryParse(_pockets.firstOrNull?.id ?? '')
              : null;
        }
      });
    } catch (error) {
      if (!mounted ||
          scope != SupabaseAuthService().currentUserId ||
          type != _selectedType)
        return;
      if (error is EntryEligibilityFailure && error.serverUnreachable) {
        final offline = await _offlineEntryPocketCache.load(scope);
        if (!mounted ||
            scope != SupabaseAuthService().currentUserId ||
            type != _selectedType)
          return;
        setState(() {
          _pockets = offline;
          _entryPocketsOffline = true;
          _entrySuggestions = _entrySuggestions
              .where((item) => item.field != EntryField.pocket)
              .toList();
          _shownEntrySuggestions.remove(EntryField.pocket);
          if (!OfflineEntryPocketCache.permitsOffline(
            offline,
            pocketId: _selectedPocketId?.toString() ?? '',
            transactionType: type.name,
            currency: _getActiveCurrency(),
          )) {
            _selectedPocketId = null;
          }
        });
        debugPrint('Pocket entry server unreachable; owned pockets only');
        return;
      }
      if (error is EntryEligibilityFailure && error.explicitDenial) {
        unawaited(
          _guardLocal(
            'Offline pocket cache',
            () => _offlineEntryPocketCache.clear(scope),
          ),
        );
      }
      setState(() {
        _pockets = [];
        _entryPocketsOffline = false;
        _selectedPocketId = null;
      });
      debugPrint('Pocket entry eligibility unavailable: $error');
    }
  }

  /// Diagnostics are best-effort and must never affect entry or save.
  void _recordMetrics(
    String? scope,
    Future<void> Function(PersonalizationMetrics metrics) action,
  ) {
    unawaited(
      _guardLocal(
        'Local diagnostics',
        () => action(PersonalizationMetrics(userScope: scope)),
      ),
    );
  }

  /// Local-only side effects (diagnostics, offline pocket snapshot) must never
  /// block entry; failures log the error type only, never payloads.
  Future<void> _guardLocal(String label, Future<void> Function() action) async {
    try {
      await action();
    } on Exception catch (error) {
      debugPrint('$label update failed: ${error.runtimeType}');
    } on TypeError catch (error) {
      debugPrint('$label update failed: ${error.runtimeType}');
    }
  }

  /// Counts at most one suggestionShown per lookup revision; callers invoke it
  /// only after their revision/account guards pass and something is visible.
  void _recordSuggestionShown(String? scope, int revision) {
    if (_metricsShownRevision == revision) return;
    _metricsShownRevision = revision;
    _recordMetrics(
      scope,
      (metrics) => metrics.event(PersonalizationEvent.suggestionShown),
    );
  }

  /// Offline fallback is allowed only when the server could not be reached at
  /// all, and only for this profile's cached non-shared owner pockets. Any
  /// explicit server answer (denial or error) is final.
  Future<bool> _offlineEntryAllows(
    Object error,
    String scope,
    String pocketId,
    TransactionType type,
    String currency,
  ) async {
    if (error is! EntryEligibilityFailure || !error.serverUnreachable) {
      if (error is EntryEligibilityFailure && error.explicitDenial) {
        await _guardLocal(
          'Offline pocket cache',
          () => _offlineEntryPocketCache.forget(scope, pocketId),
        );
      }
      return false;
    }
    final offline = await _offlineEntryPocketCache.load(scope);
    if (!mounted || scope != SupabaseAuthService().currentUserId) return false;
    if (!OfflineEntryPocketCache.permitsOffline(
      offline,
      pocketId: pocketId,
      transactionType: type.name,
      currency: currency,
    ))
      return false;
    setState(() {
      _entryPocketsOffline = true;
      _entrySuggestions = _entrySuggestions
          .where((item) => item.field != EntryField.pocket)
          .toList();
      _shownEntrySuggestions.remove(EntryField.pocket);
    });
    return true;
  }

  Future<void> _selectEntryPocket(int? id) async {
    final scope = SupabaseAuthService().currentUserId;
    final type = _selectedType;
    final revision = _merchantQueryRevision;
    final currency = _getActiveCurrency();
    if (scope != null && id != null) {
      try {
        final decision = PocketEntryEligibility.fromJson(
          await _apiDataService.getPocketEntryEligibility(
            id.toString(),
            transactionType: type.name,
          ),
        );
        if (!mounted ||
            scope != SupabaseAuthService().currentUserId ||
            type != _selectedType ||
            revision != _merchantQueryRevision ||
            currency != _getActiveCurrency())
          return;
        if (!decision.permits(
          pocketId: id.toString(),
          transactionType: type.name,
          currency: currency,
        )) {
          unawaited(
            _guardLocal(
              'Offline pocket cache',
              () => _offlineEntryPocketCache.forget(scope, id.toString()),
            ),
          );
          throw StateError('Pocket is unavailable in this transaction context');
        }
        setState(() {
          _pockets = [
            for (final p in _pockets)
              p.id == id.toString() ? decision.pocket! : p,
          ];
        });
      } catch (error) {
        final offlineAllowed = await _offlineEntryAllows(
          error,
          scope,
          id.toString(),
          type,
          currency,
        );
        // Owner-only offline selection is allowed; the server re-checks on sync.
        final stillCurrent =
            mounted &&
            scope == SupabaseAuthService().currentUserId &&
            type == _selectedType &&
            revision == _merchantQueryRevision &&
            currency == _getActiveCurrency();
        if (!offlineAllowed || !stillCurrent) {
          if (!offlineAllowed &&
              mounted &&
              scope == SupabaseAuthService().currentUserId) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Could not verify pocket entry access: $error'),
              ),
            );
          }
          return;
        }
      }
    }
    if (!mounted || scope != SupabaseAuthService().currentUserId) return;
    setState(() {
      _selectedPocketId = id;
      _markEntryExplicit(EntryField.pocket);
      _entrySuggestions = [];
      _shownEntrySuggestions.clear();
      ++_merchantQueryRevision;
    });
    unawaited(
      _applySavedMerchantCategory(
        _titleController.text,
        revision: _merchantQueryRevision,
      ),
    );
  }

  Future<void> _loadExistingAttestation() async {
    if (widget.transaction?.attachmentUrl == null &&
        widget.transaction?.id == null)
      return;
    try {
      if (widget.transaction?.attachmentUrl != null) {
        final att = await _attestationService.getAttestation(
          widget.transaction!.attachmentUrl!,
        );
        if (att != null && mounted) {
          setState(() => _receiptAttestation = att);
          return;
        }
      }
      if (widget.transaction != null) {
        final list = await _attestationService.getAttestationsForTransaction(
          widget.transaction!.id,
        );
        if (list.isNotEmpty && mounted) {
          setState(() => _receiptAttestation = list.first);
        }
      }
    } catch (_) {}
  }

  Future<void> _attachReceiptSample({bool isInvoice = false}) async {
    final fileName = isInvoice
        ? 'invoice_${DateTime.now().millisecondsSinceEpoch}.pdf'
        : 'receipt_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final mimeType = isInvoice ? 'application/pdf' : 'image/jpeg';

    setState(() {
      _attachmentUrl = fileName;
    });

    final dummyBytes = Uint8List.fromList(
      utf8.encode(
        'PEGGY_PROVENANCE_RECEIPT_${DateTime.now().millisecondsSinceEpoch}_$fileName',
      ),
    );

    try {
      final res = await _attestationService.attestReceiptBytes(
        imageBytes: dummyBytes,
        fileName: fileName,
        mimeType: mimeType,
        transactionId: widget.transaction?.id,
        extraMetadata: {'source': 'camera_receipt_capture', 'isSample': true},
      );

      if (mounted) {
        setState(() {
          _receiptAttestation = res.attestation;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _memoryAuthSubscription?.cancel();
    _amountFocusNode.removeListener(_onAmountFocusChanged);
    _amountController.removeListener(_onAmountChanged);
    _amountFocusNode.dispose();
    _titleController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    _correctionReasonController.dispose();
    super.dispose();
  }

  void _onAmountFocusChanged() {
    if (!_amountFocusNode.hasFocus) {
      // Evaluate automatically when field loses focus (blur)
      _calculateAndApplyInlineAmount(silentIfInvalid: true);
    }
    setState(() {});
  }

  void _onAmountChanged() {
    final text = _amountController.text;
    // If user types '=', calculate immediately
    if (text.endsWith('=')) {
      _calculateAndApplyInlineAmount();
      return;
    }

    if (AmountExpressionParser.isMathExpression(text)) {
      final res = AmountExpressionParser.analyze(text);
      if (mounted) {
        setState(() {
          _inlineCalcResult = res;
        });
      }
    } else if (_inlineCalcResult != null) {
      if (mounted) {
        setState(() {
          _inlineCalcResult = null;
        });
      }
    }
  }

  void _calculateAndApplyInlineAmount({bool silentIfInvalid = false}) {
    final text = _amountController.text;
    if (text.trim().isEmpty) return;

    final result = AmountExpressionParser.analyze(text);
    if (result.isValid && result.value != null && result.value! > 0) {
      final currency = _getActiveCurrency();
      final isZeroDec = CurrencyAmountHelper.isZeroDecimal(currency);
      final formatted = AmountExpressionParser.formatAmount(
        result.value!,
        isZeroDecimal: isZeroDec,
      );
      HapticFeedback.selectionClick();
      if (mounted) {
        setState(() {
          _amountController.text = formatted;
          _amountController.selection = TextSelection.fromPosition(
            TextPosition(offset: formatted.length),
          );
          _inlineCalcResult = null;
        });
      }
    } else if (text.endsWith('=')) {
      final stripped = text.substring(0, text.length - 1).trim();
      if (mounted) {
        setState(() {
          _amountController.text = stripped;
          _amountController.selection = TextSelection.fromPosition(
            TextPosition(offset: stripped.length),
          );
        });
      }
    }
  }

  void _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _reloadEntryDraftMemory() {
    _explicitEntryFields.clear();
    _feedbackShownSuggestions.clear();
    _acceptedEntryValues.clear();
    _shownEntrySuggestions.clear();
    _categoryWasManuallySelected = false;
    final revision = ++_merchantQueryRevision;
    unawaited(
      _applySavedMerchantCategory(
        _titleController.text.trim(),
        revision: revision,
      ),
    );
  }

  Future<void> _scanQris() async {
    final qrisData = await Navigator.push<QrisData>(
      context,
      MaterialPageRoute(builder: (context) => const QrisScannerScreen()),
    );

    if (!mounted) return;

    if (qrisData != null && qrisData.isValid) {
      setState(() {
        _scannedQris = qrisData;
        _titleController.text = qrisData.merchantName ?? '';

        if (qrisData.amount != null) {
          _amountController.text = qrisData.amount!.toStringAsFixed(0);
        }

        if (qrisData.merchantCategory != null || qrisData.mcc != null) {
          final suggestedCategory = qrisData.getSuggestedCategory();
          final categoryId = _categories
              .firstWhere(
                (c) =>
                    c.getName(AppLocalizations.of(context)!) ==
                    suggestedCategory,
                orElse: () => _categories.first,
              )
              .id;
          _selectedCategory = categoryId;
        }

        final cityInfo = qrisData.merchantCity != null
            ? 'Location: ${qrisData.merchantCity}'
            : '';
        final acquirerInfo = qrisData.acquirerName != null
            ? 'Acquirer: ${qrisData.acquirerName}'
            : '';
        final details = [
          cityInfo,
          acquirerInfo,
        ].where((s) => s.isNotEmpty).join(' • ');
        if (details.isNotEmpty) {
          _descriptionController.text = details;
        }

        // Auto-match pocket if QRIS acquirer is identified
        if (qrisData.acquirerInstitutionId != null) {
          final matchedPocket = _pockets.firstWhereOrNull(
            (p) =>
                p.institutionId == qrisData.acquirerInstitutionId ||
                p.name.toLowerCase().contains(
                  qrisData.acquirerName?.toLowerCase() ?? '',
                ),
          );
          if (matchedPocket != null) {
            _selectedPocketId = int.tryParse(matchedPocket.id);
          }
        }
      });

      _reloadEntryDraftMemory();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            qrisData.acquirerName != null
                ? 'QRIS parsed (${qrisData.acquirerName}) • ${qrisData.isDynamic ? "Dynamic Rp " + (qrisData.amount?.toStringAsFixed(0) ?? "") : "Static QR"}'
                : 'QRIS scanned successfully! Review and save.',
          ),
          backgroundColor: Colors.blue.shade700,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _saveTransaction({BankAppInfo? launchBankApp}) async {
    _handleMemoryAccountChange();
    final learningScope = SupabaseAuthService().currentUserId;
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter a title')));
      return;
    }

    if (_amountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)?.enterAmount ??
                'Please enter an amount',
          ),
        ),
      );
      return;
    }

    // Auto-evaluate any inline mathematical expression before validation
    final rawAmountText = _amountController.text.trim();
    if (AmountExpressionParser.isMathExpression(rawAmountText)) {
      final evaluated = AmountExpressionParser.tryEvaluate(rawAmountText);
      if (evaluated != null && evaluated > 0) {
        final isZeroDec = CurrencyAmountHelper.isZeroDecimal(
          _getActiveCurrency(),
        );
        final formatted = AmountExpressionParser.formatAmount(
          evaluated,
          isZeroDecimal: isZeroDec,
        );
        _amountController.text = formatted;
        _inlineCalcResult = null;
      }
    }

    final amount = double.tryParse(
      _amountController.text.replaceAll(',', '').trim(),
    );
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    // Biometric Step-Up Authentication for High-Value Transactions
    if (StepUpAuthService().isStepUpRequiredForAmount(amount)) {
      final pocketName = _pockets
          .firstWhereOrNull((p) => int.tryParse(p.id) == _selectedPocketId)
          ?.name;
      final authorized = await StepUpAuthService().promptStepUpAuthentication(
        context: context,
        amount: amount,
        actionDescription: _titleController.text.trim().isNotEmpty
            ? _titleController.text.trim()
            : 'New Transaction',
        pocketName: pocketName,
      );
      if (!authorized) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'High-value transaction requires step-up authorization.',
              ),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        return;
      }
    }

    if (_isSplitMode) {
      if (_splits.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Please add at least 2 category splits or turn off Split Mode.',
              ),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        return;
      }

      final splitsSum = _splits.fold(0.0, (sum, s) => sum + s.amount);
      if ((splitsSum - amount).abs() > 1.0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Category splits total (${_getActiveCurrency()} ${PeepMask.fmt(NumberFormat('#,###'), splitsSum)}) must equal bill amount (${_getActiveCurrency()} ${PeepMask.fmt(NumberFormat('#,###'), amount)}).',
              ),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        return;
      }
    }

    if (!mounted || learningScope != SupabaseAuthService().currentUserId)
      return;
    if (learningScope != null) {
      final pocketId = _selectedPocketId;
      final type = _selectedType;
      final currency = _getActiveCurrency();
      final revision = _merchantQueryRevision;
      try {
        if (pocketId == null) throw StateError('Select an eligible pocket');
        final decision = PocketEntryEligibility.fromJson(
          await _apiDataService.getPocketEntryEligibility(
            pocketId.toString(),
            transactionType: type.name,
          ),
        );
        if (!mounted ||
            learningScope != SupabaseAuthService().currentUserId ||
            pocketId != _selectedPocketId ||
            type != _selectedType ||
            currency != _getActiveCurrency() ||
            revision != _merchantQueryRevision)
          return;
        if (!decision.permits(
          pocketId: pocketId.toString(),
          transactionType: type.name,
          currency: currency,
        )) {
          unawaited(
            _guardLocal(
              'Offline pocket cache',
              () => _offlineEntryPocketCache.forget(
                learningScope,
                pocketId.toString(),
              ),
            ),
          );
          throw StateError('Pocket entry access is no longer available');
        }
      } catch (error) {
        final offlineAllowed =
            pocketId != null &&
            await _offlineEntryAllows(
              error,
              learningScope,
              pocketId.toString(),
              type,
              currency,
            );
        if (!mounted ||
            learningScope != SupabaseAuthService().currentUserId ||
            pocketId != _selectedPocketId ||
            type != _selectedType ||
            currency != _getActiveCurrency() ||
            revision != _merchantQueryRevision)
          return;
        if (!offlineAllowed) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not verify pocket entry access: $error'),
            ),
          );
          return;
        }
      }
    }

    final transaction = Transaction(
      id: widget.transaction?.id ?? const Uuid().v4(),
      title: _titleController.text,
      amount: amount,
      type: _selectedType,
      category: _isSplitMode ? 'split' : _selectedCategory,
      date: _selectedDate,
      pocketId: _selectedPocketId,
      description: _descriptionController.text.isEmpty
          ? null
          : _descriptionController.text,
      institution: _selectedInstitution,
      attachmentUrl: _attachmentUrl,
      splits: _isSplitMode ? _splits : null,
    );
    final learningFields = {
      ..._explicitEntryFields,
      if (_categoryWasManuallySelected) EntryField.category,
    };
    final learningAcceptedValues = {
      for (final entry in _acceptedEntryValues.entries)
        entry.key: Set<String>.of(entry.value),
    };
    final learningShownSuggestions = Map<EntryField, String>.of(
      _feedbackShownSuggestions,
    );
    final learningCurrency = _getActiveCurrency();

    // Persist recent selections for rapid future entries
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_selectedPocketId != null)
        await prefs.setInt('recent_pocket_id', _selectedPocketId!);
      await prefs.setString('recent_category_id', _selectedCategory);
      if (_selectedInstitution != null)
        await prefs.setString('recent_institution', _selectedInstitution!);
    } catch (_) {}

    if (widget.transaction != null) {
      final reason = _correctionReasonController.text.trim().isNotEmpty
          ? _correctionReasonController.text.trim()
          : 'Transaction updated';
      final updatedTx = transaction.copyWith(
        status: widget.transaction!.status,
        version: widget.transaction!.version,
        correctionReason: reason,
      );
      await _service.updateTransaction(
        updatedTx,
        reason: reason,
        originalTx: widget.transaction,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)?.transactionUpdated ??
                  'Transaction updated',
            ),
          ),
        );
      }
    } else {
      await _service.addTransaction(transaction);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)?.transactionAdded ??
                  'Transaction added',
            ),
          ),
        );
      }
    }

    final completionScope = _metricsScope;
    if (!_metricsCompleted &&
        learningScope == completionScope &&
        completionScope == SupabaseAuthService().currentUserId) {
      _metricsCompleted = true;
      _entryWatch.stop();
      final elapsed = _entryWatch.elapsed;
      _recordMetrics(completionScope, (metrics) async {
        await metrics.recordCompletion(elapsed);
        await metrics.event(PersonalizationEvent.entryCompleted);
      });
    }

    if (!_isSplitMode && learningScope == SupabaseAuthService().currentUserId) {
      try {
        final preferences = EntryPreferenceMemory(userScope: learningScope);
        await preferences.recordSaved(
          savedTransaction: transaction,
          currency: learningCurrency,
          explicitFields: learningFields,
          shownSuggestions: learningShownSuggestions,
          acceptedValues: learningAcceptedValues,
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Transaction saved, but local entry preferences were not saved: $error',
              ),
            ),
          );
        }
      }
    }

    // Persist linked attestation if present
    if (_receiptAttestation != null) {
      try {
        await _attestationService.attestReceiptBytes(
          imageBytes: Uint8List.fromList(
            utf8.encode(
              'PEGGY_PROVENANCE_RECEIPT_${_receiptAttestation!.receiptId}',
            ),
          ),
          receiptId: _receiptAttestation!.receiptId,
          fileName: _receiptAttestation!.fileName,
          transactionId: transaction.id,
          userId: transaction.userId.isNotEmpty
              ? transaction.userId
              : 'default_user',
          mimeType: _receiptAttestation!.mimeType,
        );
      } catch (_) {}
    }

    // Launch Bank App Payment Handoff if requested
    if (launchBankApp != null && mounted) {
      await _bankLauncherService.showPaymentHandoffSheet(
        context: context,
        bankApp: launchBankApp,
        amount: amount,
        merchant: _titleController.text,
        billNumber: _scannedQris?.billNumber,
        isQris: _scannedQris != null,
      );
    }

    // Smart Rule Auto-Suggester: Check if repeated manual reclassifications reached threshold >= 3
    final isReclassified = _categoryWasManuallySelected ||
        (widget.transaction != null &&
            widget.transaction!.category != _selectedCategory);

    SmartRuleSuggestion? smartRuleSuggestion;
    if (isReclassified &&
        _titleController.text.trim().isNotEmpty &&
        !_isSplitMode) {
      try {
        final suggesterService = SmartRuleSuggesterService();
        smartRuleSuggestion =
            await suggesterService.recordManualReclassification(
          merchant: _titleController.text.trim(),
          targetCategoryId: _selectedCategory,
          ruleService: _autoRuleService,
        );
      } catch (e) {
        debugPrint('SmartRuleSuggester error: $e');
      }
    }

    if (mounted && smartRuleSuggestion != null) {
      await SmartRuleSuggestionSheet.show(
        context,
        suggestion: smartRuleSuggestion,
        ruleService: _autoRuleService,
        suggesterService: SmartRuleSuggesterService(),
        categories: _categories,
      );
    }

    if (mounted) {
      _isCommitted = true;
      Navigator.pop(context, transaction);
    }
  }

  Future<void> _loadCategories() async {
    try {
      // Map: expense -> 0, income -> 1
      final int typeInt = _selectedType == TransactionType.expense ? 0 : 1;
      final String lang = Localizations.localeOf(context).languageCode;
      await _categoryService.fetchCategories(typeInt, lang);
      final list = await _categoryService.loadAllCategories(
        type: _selectedType == TransactionType.expense ? 'expense' : 'income',
      );
      if (mounted) {
        setState(() {
          _categories = list;
          if (!_categories.any((c) => c.id == _selectedCategory)) {
            _selectedCategory = _categories.isNotEmpty
                ? _categories.first.id
                : _selectedCategory;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _categories = CategoryManager.getCategoriesByType(
            _selectedType == TransactionType.expense ? 'expense' : 'income',
          );
        });
      }
    }
    final merchantName = _titleController.text.trim();
    if (mounted && widget.transaction == null && merchantName.length >= 2) {
      final revision = ++_merchantQueryRevision;
      await _applySavedMerchantCategory(merchantName, revision: revision);
    }
  }

  Future<void> _loadInstitutions() async {
    try {
      final list = await _institutionService.fetchInstitutions(
        countryCode: _selectedRegion,
      );
      if (mounted) {
        setState(() {
          _institutions = list;
          if (_selectedInstitution == null ||
              !_institutions.any((i) => i.name == _selectedInstitution)) {
            _selectedInstitution = _institutions.isNotEmpty
                ? _institutions.first.name
                : 'Cash';
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _institutions = _institutionService.getPrioritizedInstitutions(
            countryCode: _selectedRegion,
          );
        });
      }
    }
  }

  void _scanReceiptOcr() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome, color: Colors.deepPurple),
                  SizedBox(width: 8),
                  Text(
                    '✨ Smart AI Receipt & Quick Input',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Type natural language (e.g. "Coffee 45k with BCA") or paste raw receipt text to auto-fill.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              const Text(
                'Quick Test Samples:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    avatar: const Icon(
                      Icons.auto_awesome,
                      size: 15,
                      color: Colors.deepPurple,
                    ),
                    label: const Text('Natural: 45k Kopi Kenangan BCA'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _applyReceiptText('45k Kopi Kenangan BCA');
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.local_cafe, size: 15),
                    label: const Text('Receipt: Starbucks Rp 65.000'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _applyReceiptText(
                        'STARBUCKS COFFEE INDONESIA\n17/10/2026\nCaramel Macchiato 65.000\nTOTAL Rp 65.000\nPayment: QRIS',
                      );
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.store, size: 15),
                    label: const Text('Receipt: Indomaret Rp 128.500'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _applyReceiptText(
                        'INDOMARET POINT\n17/10/2026 14:20\nSusu UHT 22.000\nRoti 15.000\nBeras 91.500\nTOTAL BAYAR: 128.500',
                      );
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.travel_explore,
                      size: 15,
                      color: Colors.teal,
                    ),
                    label: const Text(r'Singapore: Toast Box S$ 19.08'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _applyReceiptText(
                        'TOAST BOX MARINA BAY SANDS\nSINGAPORE\n18/10/2026\nKaya Toast Set S\$ 6.20\nLaksa Noodle S\$ 8.90\nSubtotal S\$ 17.50\nGST 9% S\$ 1.58\nTOTAL: S\$ 19.08',
                      );
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.flight_takeoff,
                      size: 15,
                      color: Colors.amber,
                    ),
                    label: const Text('Tokyo: 7-Eleven ¥ 1,280'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _applyReceiptText(
                        '7-ELEVEN SHIBUYA TOKYO\n2026-10-19\nOnigiri ¥ 320\nBento Box ¥ 680\nGreen Tea ¥ 280\n合計: ¥ 1,280',
                      );
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.euro,
                      size: 15,
                      color: Colors.blue,
                    ),
                    label: const Text('Paris: Café € 18.50'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _applyReceiptText(
                        'CAFÉ DE FLORE PARIS\n20/10/2026\nCroissant 3,50 €\nCafé Crème 6,50 €\nTarte Tatin 8,50 €\nTOTAL TTC: 18,50 €',
                      );
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.attach_money,
                      size: 15,
                      color: Colors.green,
                    ),
                    label: const Text(r'New York: Blue Bottle US$ 11.16'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _applyReceiptText(
                        'BLUE BOTTLE COFFEE NEW YORK\n10/21/2026\nDrip Coffee US\$ 4.75\nLiege Waffle US\$ 5.50\nTax US\$ 0.91\nGRAND TOTAL: US\$ 11.16',
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Natural text or raw receipt OCR',
                  hintText:
                      'e.g. 50k lunch at McD from BCA, or paste receipt...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                onSubmitted: (txt) {
                  Navigator.pop(ctx);
                  _applyReceiptText(txt);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _applyReceiptText(String text) {
    // 1. Check AI natural language parser if input is a short single-line prompt
    final isShortNaturalPrompt =
        !text.contains('\n') && text.trim().split(RegExp(r'\s+')).length <= 8;
    if (isShortNaturalPrompt) {
      final nlDraft = GeminiAiService().parseNaturalLanguageExpense(text);
      if (nlDraft != null && nlDraft.amount != null && nlDraft.amount! > 0) {
        setState(() {
          if (nlDraft.title != null && nlDraft.title!.isNotEmpty) {
            _titleController.text = nlDraft.title!;
          }
          final activeCurrency = _getActiveCurrency();
          final isZeroDec = CurrencyAmountHelper.isZeroDecimal(activeCurrency);
          _amountController.text = isZeroDec
              ? nlDraft.amount!.toStringAsFixed(0)
              : (nlDraft.amount! % 1 == 0
                    ? nlDraft.amount!.toInt().toString()
                    : nlDraft.amount!.toStringAsFixed(2));
          if (nlDraft.date != null) _selectedDate = nlDraft.date!;
          if (nlDraft.category != null &&
              _categories.any((c) => c.id == nlDraft.category)) {
            _selectedCategory = nlDraft.category!;
          }
          if (nlDraft.pocketName != null) {
            final matchedPocket = _pockets.cast<Pocket?>().firstWhere(
              (p) =>
                  p != null &&
                  p.name.toLowerCase().contains(
                    nlDraft.pocketName!.toLowerCase(),
                  ),
              orElse: () => null,
            );
            if (matchedPocket != null) {
              _selectedPocketId = int.tryParse(matchedPocket.id);
            }
          }
        });

        _reloadEntryDraftMemory();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✨ AI Parsed: ${nlDraft.title ?? "Expense"} • ${nlDraft.amount!.toStringAsFixed(0)}',
            ),
            backgroundColor: Colors.deepPurple,
          ),
        );
        return;
      }
    }

    final parsed = _receiptOcrService.parseReceiptText(text);
    final activeCurrency = _getActiveCurrency();

    setState(() {
      if (parsed.merchantName != null && parsed.merchantName!.isNotEmpty) {
        _titleController.text = parsed.merchantName!;
      }
      if (parsed.amount != null && parsed.amount! > 0) {
        final isZeroDec = CurrencyAmountHelper.isZeroDecimal(
          parsed.currency ?? activeCurrency,
        );
        _amountController.text = isZeroDec
            ? parsed.amount!.toStringAsFixed(0)
            : (parsed.amount! % 1 == 0
                  ? parsed.amount!.toInt().toString()
                  : parsed.amount!.toStringAsFixed(2));
      }
      if (parsed.date != null) {
        _selectedDate = parsed.date!;
      }
      if (parsed.category != null &&
          _categories.any((c) => c.id == parsed.category)) {
        _selectedCategory = parsed.category!;
      }
      if (parsed.isForeignCurrency) {
        _detectedReceiptCurrency = parsed.currency;
        _detectedReceiptForeignAmount = parsed.amount;
        _detectedReceiptSymbol =
            parsed.currencySymbol ??
            CurrencyAmountHelper.getSymbol(parsed.currency!);
      }
    });

    _reloadEntryDraftMemory();
    if (parsed.isForeignCurrency && parsed.currency != activeCurrency) {
      final sym =
          parsed.currencySymbol ??
          CurrencyAmountHelper.getSymbol(parsed.currency!);
      final amtStr = parsed.amount != null
          ? (CurrencyAmountHelper.isZeroDecimal(parsed.currency!)
                ? parsed.amount!.toStringAsFixed(0)
                : parsed.amount!.toStringAsFixed(2))
          : '';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '💱 Foreign receipt: $sym$amtStr (${parsed.currency}). Scratchpad preset!',
          ),
          backgroundColor: Colors.teal.shade700,
          action: SnackBarAction(
            label: 'Open FX',
            textColor: Colors.white,
            onPressed: () {
              _openCurrencyScratchpad(
                activeCurrency,
                initialForeignCurrency: parsed.currency,
                initialForeignAmount: parsed.amount,
              );
            },
          ),
          duration: const Duration(seconds: 4),
        ),
      );

      // Automatically preset and open the Foreign Currency Scratchpad
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openCurrencyScratchpad(
            activeCurrency,
            initialForeignCurrency: parsed.currency,
            initialForeignAmount: parsed.amount,
          );
        }
      });
    } else {
      final sym = CurrencyAmountHelper.getSymbol(activeCurrency);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Receipt parsed: ${parsed.merchantName ?? "Merchant"} • $sym ${parsed.amount?.toStringAsFixed(CurrencyAmountHelper.isZeroDecimal(activeCurrency) ? 0 : 2) ?? ""}',
          ),
          backgroundColor: Colors.deepPurple,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormDiscardScope(
      isDirty: _isFormDirty,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.primaryNavy,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: Text(
            widget.transaction != null
                ? AppLocalizations.of(context)?.editTransaction ??
                      'Edit Transaction'
                : AppLocalizations.of(context)?.addTransaction ??
                      'Add Transaction',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.bolt_rounded, color: Colors.amber),
              tooltip: 'Fast Presets',
              onPressed: () {
                ManageTransactionTemplatesSheet.show(
                  context,
                  service: _templateService,
                  onSelectTemplate: _applyTemplateToForm,
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.bookmark_add_outlined, color: Colors.white),
              tooltip: 'Save as Fast Preset',
              onPressed: _saveCurrentFormAsPreset,
            ),
          ],
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Smart Input Actions: QRIS & Receipt OCR Scanner
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _scanQris,
                        icon: const Icon(Icons.qr_code_2),
                        label: const Text('Scan QRIS'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: AppColors.primaryNavy,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _scanReceiptOcr,
                        icon: const Icon(Icons.document_scanner),
                        label: const Text('Receipt OCR'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Auto-fills merchant, amount, date, and category',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ),
              if (_scannedQris != null) ...[
                const SizedBox(height: 12),
                _buildQrisDestructuredCard(),
              ],
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),

              // Title / Merchant Field
              _buildRecentMerchantPicks(),
              TextField(
                key: const ValueKey('transaction_title_merchant_field'),
                controller: _titleController,
                onChanged: _searchMerchants,
                decoration: InputDecoration(
                  labelText: 'Title / Merchant',
                  hintText: 'e.g. Starbucks, Indomaret, Tokopedia',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  suffixIcon: _isSearchingMerchants
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                ),
              ),
              if (_activeMatchedRule != null) ...[
                const SizedBox(height: 6),
                Container(
                  key: const ValueKey('auto_rule_matched_badge'),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withOpacity(0.25)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_fix_high_rounded,
                          size: 15, color: Colors.blue),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Auto-Rule: "${_activeMatchedRule!.name}"' +
                              (_activeMatchedRule!.targetEssentiality ==
                                      RuleEssentiality.needs
                                  ? ' • Marked Needs'
                                  : _activeMatchedRule!.targetEssentiality ==
                                          RuleEssentiality.wants
                                      ? ' • Marked Wants'
                                      : ''),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(() => _activeMatchedRule = null),
                        child: const Icon(Icons.close_rounded,
                            size: 14, color: Colors.blue),
                      ),
                    ],
                  ),
                ),
              ],
              if (_merchantCandidates.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Plausible Existing Merchants:',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: _merchantCandidates.map((m) {
                          final name = m['name'] as String? ?? '';
                          final matchType =
                              m['matchType'] as String? ?? 'FUZZY';
                          return ActionChip(
                            avatar: Icon(
                              Icons.storefront,
                              size: 14,
                              color: Colors.amber.shade900,
                            ),
                            label: Text(
                              '$name ($matchType)',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.amber.shade900,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: Colors.white,
                            onPressed: () async {
                              setState(() {
                                _titleController.text = name;
                                _merchantCandidates = [];
                                _categoryWasManuallySelected = false;
                                _categoryMemoryApplied = false;
                                final inferredCategory = _merchantService
                                    .inferCategoryForMerchant(name);
                                if (inferredCategory != null &&
                                    _categories.any(
                                      (category) =>
                                          category.id == inferredCategory,
                                    )) {
                                  _selectedCategory = inferredCategory;
                                }
                              });
                              final revision = ++_merchantQueryRevision;
                              await _applySavedMerchantCategory(
                                name,
                                revision: revision,
                              );
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
              if (_titleController.text.trim().length >= 2) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.add_business_outlined, size: 15),
                    label: Text(
                      'Request "${_titleController.text.trim()}" as new merchant',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () => _showRequestMerchantDialog(
                      _titleController.text.trim(),
                    ),
                  ),
                ),
              ],

              // Auto-suggest merchant by category chips with Region toggle
              if (_titleController.text.isEmpty) ...[
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () {
                          setState(() {
                            _selectedRegion = _selectedRegion == 'ID'
                                ? 'GLOBAL'
                                : 'ID';
                            _loadInstitutions();
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade100,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.amber.shade400),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _selectedRegion == 'ID'
                                    ? '🇮🇩 ID'
                                    : '🌐 Global',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Icon(Icons.swap_horiz, size: 12),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Suggested:',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      ..._merchantService
                          .getSuggestedMerchants(
                            countryCode: _selectedRegion,
                            categoryId: _selectedCategory,
                          )
                          .take(6)
                          .map((m) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ActionChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  m.name,
                                  style: const TextStyle(fontSize: 11),
                                ),
                                onPressed: () async {
                                  setState(() {
                                    _titleController.text = m.name;
                                    _selectedCategory = m.categoryId;
                                    _selectedSubcategoryId = null;
                                    _categoryWasManuallySelected = false;
                                    _categoryMemoryApplied = false;
                                  });
                                  final revision = ++_merchantQueryRevision;
                                  await _applySavedMerchantCategory(
                                    m.name,
                                    revision: revision,
                                  );
                                },
                              ),
                            );
                          }),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Fast Presets Quick Launch Bar
              _buildFastPresetsBar(context),
              const SizedBox(height: 16),

              // Amount Field with Inline Calculator
              Builder(
                builder: (context) {
                  final activeCurrency = _getActiveCurrency();
                  final symbol = CurrencyAmountHelper.getSymbol(activeCurrency);
                  final isZeroDec = CurrencyAmountHelper.isZeroDecimal(
                    activeCurrency,
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        key: const ValueKey('transaction_amount_field'),
                        onChanged: (_) {
                          _markEntryExplicit(EntryField.amount);
                        },
                        focusNode: _amountFocusNode,
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        onSubmitted: (_) => _calculateAndApplyInlineAmount(),
                        decoration: InputDecoration(
                          labelText:
                              AppLocalizations.of(context)?.amount ?? 'Amount',
                          hintText: 'e.g. 50000 + 15000 * 2',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixText: '$symbol ',
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_inlineCalcResult?.isValid == true)
                                IconButton(
                                  key: const ValueKey('calc_suffix_equals'),
                                  icon: const Icon(
                                    Icons.check_circle_rounded,
                                    color: Colors.green,
                                  ),
                                  tooltip: 'Apply Calculation',
                                  onPressed: _calculateAndApplyInlineAmount,
                                ),
                              IconButton(
                                key: const ValueKey(
                                  'toggle_calculator_toolbar',
                                ),
                                icon: Icon(
                                  Icons.calculate_outlined,
                                  color: _showCalculatorBar
                                      ? Theme.of(context).primaryColor
                                      : null,
                                ),
                                tooltip: 'Inline Calculator',
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  setState(
                                    () => _showCalculatorBar =
                                        !_showCalculatorBar,
                                  );
                                },
                              ),
                              IconButton(
                                key: const ValueKey(
                                  'currency_scratchpad_button',
                                ),
                                icon: const Icon(
                                  Icons.currency_exchange_rounded,
                                ),
                                tooltip: 'Currency Conversion Scratchpad',
                                onPressed: () =>
                                    _openCurrencyScratchpad(activeCurrency),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Live Calculation Preview Badge
                      if (_inlineCalcResult != null)
                        InlineCalculatorPreviewBadge(
                          calculationResult: _inlineCalcResult!,
                          currencySymbol: symbol,
                          isZeroDecimal: isZeroDec,
                          onApply: (val, formatted) {
                            _markEntryExplicit(EntryField.amount);
                            setState(() {
                              _amountController.text = formatted;
                              _amountController.selection =
                                  TextSelection.fromPosition(
                                    TextPosition(offset: formatted.length),
                                  );
                              _inlineCalcResult = null;
                            });
                          },
                        ),

                      // Arithmetic Operator Toolbar (shown when toggled or field has focus)
                      if (_showCalculatorBar || _amountFocusNode.hasFocus)
                        InlineCalculatorOperatorBar(
                          controller: _amountController,
                          onCalculateEquals: _calculateAndApplyInlineAmount,
                          onClear: () {
                            _markEntryExplicit(EntryField.amount);
                            setState(() {
                              _amountController.clear();
                              _inlineCalcResult = null;
                            });
                          },
                          onChanged: () {
                            _markEntryExplicit(EntryField.amount);
                            _onAmountChanged();
                          },
                        ),

                      const SizedBox(height: 6),

                      // Nominal Amount Pills Row (Handles all currencies)
                      _buildNominalPillsRow(context, activeCurrency, symbol),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),

              // Type Selection
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<TransactionType>(
                      segments: <ButtonSegment<TransactionType>>[
                        ButtonSegment<TransactionType>(
                          value: TransactionType.income,
                          label: Text(
                            AppLocalizations.of(context)?.incomeType ??
                                'Income',
                          ),
                        ),
                        ButtonSegment<TransactionType>(
                          value: TransactionType.expense,
                          label: Text(
                            AppLocalizations.of(context)?.expenseType ??
                                'Expense',
                          ),
                        ),
                      ],
                      selected: <TransactionType>{_selectedType},
                      onSelectionChanged: (Set<TransactionType> newSelection) {
                        setState(() {
                          _selectedType = newSelection.first;
                          if (SupabaseAuthService().isAuthenticated) {
                            _pockets = [];
                            _selectedPocketId = null;
                          }
                          _categoryWasManuallySelected = false;
                          _categoryMemoryApplied = false;
                          _entrySuggestions = [];
                          _shownEntrySuggestions.clear();
                          _acceptedEntryValues.clear();
                          _feedbackShownSuggestions.clear();
                        });
                        // reload categories for the new type
                        _loadCategories();
                        unawaited(_refreshEntryPockets());
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Pocket Selector (if pockets exist)
              _buildEntrySuggestions(),
              if (_pockets.isNotEmpty) ...[
                DropdownButtonFormField<int?>(
                  key: const ValueKey('transaction_pocket_selector'),
                  value: _selectedPocketId,
                  decoration: InputDecoration(
                    labelText: 'Pocket / Account',
                    helperText: _entryPocketsOffline
                        ? 'Offline: only your own non-shared pockets. Shared pockets need a connection.'
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: const Icon(
                      Icons.account_balance_wallet_outlined,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Default (No Pocket)'),
                    ),
                    ..._pockets
                        .where(
                          (p) =>
                              !SupabaseAuthService().isAuthenticated ||
                              p.currency == _getActiveCurrency(),
                        )
                        .map(
                          (p) => DropdownMenuItem<int?>(
                            value: int.tryParse(p.id),
                            child: Text(
                              '${p.name} (${p.type.name.toUpperCase()})',
                            ),
                          ),
                        ),
                  ],
                  onChanged: _selectEntryPocket,
                ),
                const SizedBox(height: 16),
              ],

              // Category Selection
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.of(context)?.category ?? 'Category',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.tune, size: 14),
                    label: const Text(
                      'Manage Categories',
                      style: TextStyle(fontSize: 12),
                    ),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (c) => const CategoryManagementScreen(),
                        ),
                      );
                      _loadCategories();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (_categoryMemoryApplied)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      'Using your saved on-device category preference.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              _buildRecentCategoryPicks(),
              if (_categoryMemoryApplied && _categoryMemoryEvidence != null)
                Text(
                  _categoryMemoryEvidence!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              SwitchListTile(
                key: const ValueKey('entry_learning_enabled'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Local entry learning and suggestions'),
                subtitle: const Text(
                  'Disable to stop learning and recall on this account. Existing memory is retained.',
                ),
                value: _learningEnabled,
                onChanged: _learningSaving || _memoryDecaySaving
                    ? null
                    : _setLearningEnabled,
              ),
              TextButton(
                key: const ValueKey('inspect_entry_memory'),
                onPressed: _inspectEntryMemory,
                child: const Text('Inspect local entry memory'),
              ),
              SwitchListTile(
                key: const ValueKey('merchant_category_decay_switch'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Favor recent entry habits'),
                subtitle: const Text(
                  'Optional local learning decay: evidence halves every 90 days. '
                  'Single-value suggestions need 3 effective observations, '
                  '70% share and a 20-point lead. Tags need 3 effective observations each.',
                ),
                value: _memoryDecayEnabled,
                onChanged: _memoryDecaySaving || _learningSaving
                    ? null
                    : _setMemoryDecay,
              ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    key: const ValueKey('forget_merchant_category'),
                    onPressed: _titleController.text.trim().isEmpty
                        ? null
                        : () => _forgetMerchantPreference(),
                    child: const Text('Forget preference'),
                  ),
                  TextButton(
                    key: const ValueKey('reset_merchant_category_memory'),
                    onPressed: () async {
                      final scope = SupabaseAuthService().currentUserId;
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Reset local entry memory?'),
                          content: const Text(
                            'Clear learned categories, pockets, amounts, notes and tags for this account only. Transactions and balances will not change.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Reset memory'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true &&
                          mounted &&
                          scope == SupabaseAuthService().currentUserId) {
                        await _forgetMerchantPreference(resetAll: true);
                      }
                    },
                    child: const Text('Reset local entry memory'),
                  ),
                ],
              ),
              DropdownButtonFormField<String>(
                key: const ValueKey('transaction_category_selector'),
                value: _selectedCategory,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                items: _categories.map((category) {
                  return DropdownMenuItem<String>(
                    value: category.id,
                    child: Row(
                      children: [
                        CategoryIcon(category: category),
                        const SizedBox(width: 8),
                        Text(category.getName(AppLocalizations.of(context)!)),
                        if (category.isCustom) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.purple.shade50,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.purple.shade200),
                            ),
                            child: const Text(
                              'Custom',
                              style: TextStyle(
                                fontSize: 9,
                                color: Colors.purple,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedCategory = value;
                      _selectedSubcategoryId = null;
                      _categoryWasManuallySelected = true;
                      _markEntryExplicit(EntryField.category);
                      _categoryMemoryApplied = false;
                    });
                  }
                },
              ),
              const SizedBox(height: 8),

              // Subcategories selection chips (if available)
              Builder(
                builder: (context) {
                  final activeCat = _categories.firstWhere(
                    (c) => c.id == _selectedCategory,
                    orElse: () => _categories.isNotEmpty
                        ? _categories.first
                        : Category(
                            id: 'other',
                            icon: Icons.category,
                            color: Colors.grey,
                          ),
                  );
                  if (activeCat.subcategories.isEmpty)
                    return const SizedBox.shrink();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Subcategory (Optional):',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text(
                                'All / General',
                                style: TextStyle(fontSize: 12),
                              ),
                              selected: _selectedSubcategoryId == null,
                              onSelected: (selected) {
                                setState(() => _selectedSubcategoryId = null);
                              },
                            ),
                            const SizedBox(width: 6),
                            ...activeCat.subcategories.map((sub) {
                              final isSelected =
                                  _selectedSubcategoryId == sub.id;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        sub.name,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      if (sub.isEssential) ...[
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.star,
                                          size: 12,
                                          color: Colors.amber,
                                        ),
                                      ],
                                    ],
                                  ),
                                  selected: isSelected,
                                  onSelected: (selected) {
                                    setState(() {
                                      _selectedSubcategoryId = selected
                                          ? sub.id
                                          : null;
                                    });
                                  },
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),

              // Split Across Multiple Categories Toggle Card
              Material(
                color: _isSplitMode
                    ? Colors.deepPurple.withValues(alpha: 0.08)
                    : Theme.of(context).cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: _isSplitMode
                        ? Colors.deepPurpleAccent
                        : Colors.grey.withValues(alpha: 0.3),
                    width: _isSplitMode ? 1.5 : 1.0,
                  ),
                ),
                child: SwitchListTile(
                  title: const Row(
                    children: [
                      Icon(
                        Icons.call_split_rounded,
                        size: 20,
                        color: Colors.deepPurpleAccent,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Split Across Multiple Categories',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    _isSplitMode
                        ? 'Split enabled: ${_splits.length} categories allocated (Groceries, Toiletries, Snacks...)'
                        : 'Split a supermarket or store bill into multiple categories',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  value: _isSplitMode,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _isSplitMode = val;
                      if (_isSplitMode && _splits.isEmpty) {
                        final rawAmt =
                            double.tryParse(
                              _amountController.text
                                  .replaceAll(',', '')
                                  .replaceAll('.', ''),
                            ) ??
                            0.0;
                        final half = (rawAmt / 2.0).roundToDouble();
                        _splits = [
                          TransactionCategorySplit(
                            id: const Uuid().v4(),
                            transactionId: widget.transaction?.id ?? '',
                            category: _selectedCategory != 'split'
                                ? _selectedCategory
                                : 'food',
                            amount: half,
                            note: 'Primary items',
                          ),
                          TransactionCategorySplit(
                            id: const Uuid().v4(),
                            transactionId: widget.transaction?.id ?? '',
                            category: 'shopping',
                            amount: rawAmt - half,
                            note: 'Secondary items',
                          ),
                        ];
                      }
                    });
                  },
                ),
              ),

              if (_isSplitMode) ...[
                CategorySplitEditor(
                  totalAmount:
                      double.tryParse(
                        _amountController.text
                            .replaceAll(',', '')
                            .replaceAll('.', ''),
                      ) ??
                      0.0,
                  currencySymbol: _getActiveCurrency(),
                  initialSplits: _splits,
                  availableCategories: _categories,
                  onSplitsChanged: (splits) {
                    setState(() {
                      _splits = splits;
                    });
                  },
                ),
                const SizedBox(height: 8),
              ],

              // Date Picker
              InkWell(
                onTap: _selectDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)?.date ?? 'Date',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(DateFormat('MMM dd, yyyy').format(_selectedDate)),
                ),
              ),
              const SizedBox(height: 16),

              // Description Field
              TextField(
                key: const ValueKey('transaction_note_field'),
                controller: _descriptionController,
                onChanged: (_) {
                  _markEntryExplicit(EntryField.note);
                  _markEntryExplicit(EntryField.tag);
                },
                maxLines: 3,
                decoration: InputDecoration(
                  labelText:
                      AppLocalizations.of(context)?.description ??
                      'Description',
                  helperText:
                      'Tip: add #tags (e.g. #reimbursable) to group spending',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              TagAutocomplete(
                controller: _descriptionController,
                tags: _service.getAllTags(),
                onSelected: () => _markEntryExplicit(EntryField.tag),
              ),
              AnimatedBuilder(
                animation: _descriptionController,
                builder: (context, _) {
                  final used = TagUtils.extract(_descriptionController.text);
                  final suggestions = _service
                      .getAllTags()
                      .where((t) => !used.contains(t))
                      .take(8)
                      .toList();
                  if (suggestions.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 0,
                      children: [
                        for (final tag in suggestions)
                          ActionChip(
                            key: ValueKey('tag_suggestion_$tag'),
                            label: Text(
                              '#$tag',
                              style: const TextStyle(fontSize: 12),
                            ),
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              _markEntryExplicit(EntryField.tag);
                              final next = TagUtils.append(
                                _descriptionController.text,
                                tag,
                              );
                              _descriptionController.value = TextEditingValue(
                                text: next,
                                selection: TextSelection.collapsed(
                                  offset: next.length,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Institution Selector (Bank / E-Wallet / Cash) with country-based prioritization and visual badges
              DropdownButtonFormField<String>(
                value: _selectedInstitution,
                decoration: InputDecoration(
                  labelText: 'Institution (Bank / E-Wallet / Cash)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: _selectedInstitution != null
                      ? Padding(
                          padding: const EdgeInsets.all(10),
                          child: InstitutionBadge(
                            institutionName: _selectedInstitution!,
                            size: 24,
                          ),
                        )
                      : const Icon(Icons.account_balance),
                ),
                items: [
                  ..._institutions.map(
                    (inst) => DropdownMenuItem<String>(
                      value: inst.name,
                      child: Row(
                        children: [
                          InstitutionBadge(
                            institutionName: inst.name,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Text(inst.name),
                        ],
                      ),
                    ),
                  ),
                ],
                onChanged: (val) {
                  setState(() {
                    _selectedInstitution = val;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Receipt Attachment Card
              Card(
                elevation: 0,
                color: Colors.grey.shade50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.receipt_long,
                                size: 18,
                                color: Colors.blueGrey,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Receipt Attachment',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          if (_attachmentUrl != null)
                            InkWell(
                              onTap: () =>
                                  setState(() => _attachmentUrl = null),
                              child: const Text(
                                'Remove',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_attachmentUrl != null) ...[
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.attach_file,
                                color: Colors.blue,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _attachmentUrl!,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (_receiptAttestation != null) ...[
                                    const SizedBox(height: 6),
                                    ReceiptAttestationBadge(
                                      attestation: _receiptAttestation!,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.camera_alt, size: 16),
                                label: const Text(
                                  'Sample Photo',
                                  style: TextStyle(fontSize: 12),
                                ),
                                onPressed: () =>
                                    _attachReceiptSample(isInvoice: false),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.receipt, size: 16),
                                label: const Text(
                                  'Sample Invoice',
                                  style: TextStyle(fontSize: 12),
                                ),
                                onPressed: () =>
                                    _attachReceiptSample(isInvoice: true),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              if (widget.transaction != null) ...[
                _buildCorrectionCard(),
                const SizedBox(height: 20),
              ],

              // Bank App Launch Action (if Pocket is linked to a banking app)
              Builder(
                builder: (context) {
                  final currentPocket = _pockets.firstWhereOrNull(
                    (p) => int.tryParse(p.id) == _selectedPocketId,
                  );
                  final bankApp = _selectedType == TransactionType.expense
                      ? (_bankLauncherService.getAppForInstitution(
                              currentPocket?.institutionId,
                            ) ??
                            _bankLauncherService.findAppByKeyword(
                              currentPocket?.name,
                            ))
                      : null;

                  if (bankApp == null || widget.transaction != null) {
                    return const SizedBox.shrink();
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: bankApp.brandColor,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.launch, size: 18),
                        label: Text(
                          'Save & Pay with ${bankApp.displayName}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        onPressed: () =>
                            _saveTransaction(launchBankApp: bankApp),
                      ),
                    ),
                  );
                },
              ),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => Navigator.maybePop(context),
                      child: Text(
                        AppLocalizations.of(context)?.cancel ?? 'Cancel',
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: AppColors.primaryNavy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _saveTransaction,
                      child: Text(
                        AppLocalizations.of(context)?.save ?? 'Save',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  }

  Widget _buildQrisDestructuredCard() {
    if (_scannedQris == null) return const SizedBox.shrink();
    final q = _scannedQris!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.qr_code_2, color: Colors.blue, size: 18),
                  const SizedBox(width: 6),
                  const Text(
                    'QRIS Destructured Details',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: () => setState(() => _scannedQris = null),
                child: const Icon(Icons.close, size: 16, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  q.merchantName ?? 'Merchant',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: q.isDynamic
                      ? Colors.green.withOpacity(0.12)
                      : Colors.orange.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  q.isDynamic ? 'Dynamic QR (Fixed)' : 'Static QR',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: q.isDynamic
                        ? Colors.green.shade800
                        : Colors.orange.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (q.acquirerName != null)
                Chip(
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: Colors.white,
                  avatar: const Icon(
                    Icons.account_balance,
                    size: 12,
                    color: Colors.blue,
                  ),
                  label: Text(
                    'Acquirer: ${q.acquirerName!}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (q.merchantCity != null)
                Chip(
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: Colors.white,
                  avatar: const Icon(
                    Icons.location_on,
                    size: 12,
                    color: Colors.blueGrey,
                  ),
                  label: Text(
                    q.merchantCity!,
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
              if (q.billNumber != null)
                Chip(
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: Colors.white,
                  avatar: const Icon(
                    Icons.tag,
                    size: 12,
                    color: Colors.blueGrey,
                  ),
                  label: Text(
                    'Bill: ${q.billNumber!}',
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCorrectionCard() {
    if (widget.transaction == null) return const SizedBox.shrink();

    final original = widget.transaction!;
    final currentAmount =
        double.tryParse(_amountController.text) ?? original.amount;
    final oldSigned = original.isVoided
        ? 0.0
        : (original.isIncome ? original.amount : -original.amount);
    final newSigned = _selectedType == TransactionType.income
        ? currentAmount
        : -currentAmount;
    final oldPocket = _pockets.firstWhereOrNull(
      (p) => int.tryParse(p.id) == original.pocketId,
    );
    final newPocket = _pockets.firstWhereOrNull(
      (p) => int.tryParse(p.id) == _selectedPocketId,
    );

    String impactDescription = '';
    Color impactColor = Colors.grey;

    if (original.pocketId == _selectedPocketId) {
      final delta = newSigned - oldSigned;
      if (delta.abs() > 0.001) {
        final sign = delta > 0 ? '+' : '-';
        final pocketName = newPocket?.name ?? 'Selected Pocket';
        impactDescription =
            'Pocket balance impact: $sign${PeepMask.fmt(NumberFormat('#,###'), delta.abs())} to $pocketName';
        impactColor = delta > 0 ? Colors.green : Colors.red;
      } else {
        impactDescription = 'No net change to pocket balance.';
      }
    } else {
      final oldName = oldPocket?.name ?? 'Previous Pocket';
      final newName = newPocket?.name ?? 'New Pocket';
      impactDescription =
          'Pocket change: Reverses ${PeepMask.fmt(NumberFormat('#,###'), oldSigned.abs())} on $oldName and applies ${PeepMask.fmt(NumberFormat('#,###'), newSigned.abs())} to $newName';
      impactColor = Colors.orange;
    }

    final reasonChips = [
      'Typo in amount',
      'Receipt discrepancy',
      'Wrong pocket chosen',
      'Date adjusted',
      'Tax / fee adjusted',
      'Refund / partial return',
    ];

    return Card(
      elevation: 0,
      color: Colors.amber.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.amber.shade400, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.history_edu, color: Colors.amber.shade800),
                const SizedBox(width: 8),
                const Text(
                  'Correction & Audit Trail',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: impactColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: impactColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet,
                    size: 18,
                    color: impactColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      impactDescription,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: impactColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Reason for correction (recorded in audit history):',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: reasonChips.map((chip) {
                final isSelected = _correctionReasonController.text == chip;
                return ChoiceChip(
                  label: Text(chip, style: const TextStyle(fontSize: 11)),
                  selected: isSelected,
                  onSelected: (val) {
                    setState(() {
                      _correctionReasonController.text = val ? chip : '';
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _correctionReasonController,
              decoration: const InputDecoration(
                hintText: 'e.g., Receipt amount adjusted after checking bill',
                labelText: 'Correction Reason',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}