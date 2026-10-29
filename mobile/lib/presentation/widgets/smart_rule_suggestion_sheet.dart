import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:peggy/data/models/auto_categorization_rule.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/smart_rule_suggestion.dart';
import 'package:peggy/domain/services/auto_categorization_rule_service.dart';
import 'package:peggy/domain/services/smart_rule_suggester_service.dart';
import 'package:uuid/uuid.dart';

/// Modal bottom sheet prompting the user to create a custom auto-categorization
/// rule detected by the lightweight on-device pattern miner.
class SmartRuleSuggestionSheet extends StatefulWidget {
  final SmartRuleSuggestion suggestion;
  final AutoCategorizationRuleService ruleService;
  final SmartRuleSuggesterService suggesterService;
  final List<Category>? categories;

  const SmartRuleSuggestionSheet({
    super.key,
    required this.suggestion,
    required this.ruleService,
    required this.suggesterService,
    this.categories,
  });

  /// Displays the modal sheet and returns `true` if a rule was created.
  static Future<bool?> show(
    BuildContext context, {
    required SmartRuleSuggestion suggestion,
    required AutoCategorizationRuleService ruleService,
    required SmartRuleSuggesterService suggesterService,
    List<Category>? categories,
  }) async {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SmartRuleSuggestionSheet(
        suggestion: suggestion,
        ruleService: ruleService,
        suggesterService: suggesterService,
        categories: categories,
      ),
    );
  }

  @override
  State<SmartRuleSuggestionSheet> createState() =>
      _SmartRuleSuggestionSheetState();
}

class _SmartRuleSuggestionSheetState extends State<SmartRuleSuggestionSheet> {
  late TextEditingController _nameController;
  late TextEditingController _patternController;
  late RulePatternType _patternType;
  late String _targetCategoryId;
  late RuleEssentiality _targetEssentiality;
  bool _isCaseSensitive = false;

  bool _isCreating = false;
  String? _validationError;
  bool _matchesSample = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.suggestion.suggestedName,
    );
    _patternController = TextEditingController(
      text: widget.suggestion.suggestedPattern,
    );
    _patternType = widget.suggestion.suggestedPatternType;
    _targetCategoryId = widget.suggestion.targetCategoryId;
    _targetEssentiality = widget.suggestion.suggestedEssentiality;

    _revalidatePattern();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _patternController.dispose();
    super.dispose();
  }

  void _revalidatePattern() {
    final pattern = _patternController.text.trim();
    if (pattern.isEmpty) {
      setState(() {
        _validationError = 'Pattern cannot be empty';
        _matchesSample = false;
      });
      return;
    }

    final result = widget.ruleService.testPattern(
      pattern: pattern,
      patternType: _patternType,
      sampleText: widget.suggestion.merchant,
      caseSensitive: _isCaseSensitive,
    );

    setState(() {
      _validationError = result.error;
      _matchesSample = result.isMatch;
    });
  }

  void _onPatternTypeChanged(RulePatternType type) {
    if (_patternType == type) return;

    HapticFeedback.selectionClick();
    setState(() {
      _patternType = type;
      // Pre-fill corresponding pattern string based on heuristic suggestions
      switch (type) {
        case RulePatternType.contains:
          _patternController.text = widget.suggestion.suggestedPattern;
          break;
        case RulePatternType.regex:
          _patternController.text = widget.suggestion.suggestedRegexPattern;
          break;
        case RulePatternType.exact:
          _patternController.text = widget.suggestion.suggestedExactPattern;
          break;
        case RulePatternType.startsWith:
          _patternController.text =
              widget.suggestion.suggestedStartsWithPattern;
          break;
        case RulePatternType.endsWith:
          _patternController.text = widget.suggestion.suggestedPattern;
          break;
      }
    });

    _revalidatePattern();
  }

  Future<void> _createRule() async {
    final name = _nameController.text.trim();
    final pattern = _patternController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a rule name')),
      );
      return;
    }

    if (pattern.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a match pattern')),
      );
      return;
    }

    if (_validationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invalid pattern: $_validationError'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      final newRule = AutoCategorizationRule(
        id: const Uuid().v4(),
        name: name,
        patternType: _patternType,
        pattern: pattern,
        caseSensitive: _isCaseSensitive,
        targetCategoryId: _targetCategoryId,
        targetEssentiality: _targetEssentiality,
        priority: 25, // Promoted priority above generic presets
        isEnabled: true,
      );

      // Persist rule in AutoCategorizationRuleService
      await widget.ruleService.addRule(newRule);

      // Mark suggestion converted in miner
      await widget.suggesterService.markConverted(
        widget.suggestion.merchant,
        newRule.id,
        targetCategoryId: _targetCategoryId,
      );

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Auto-rule "${newRule.name}" created! Future transactions from "${widget.suggestion.merchant}" will auto-categorize.',
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCreating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating rule: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _dismissPermanently() async {
    HapticFeedback.lightImpact();
    await widget.suggesterService.dismissSuggestion(
      widget.suggestion.merchant,
      targetCategoryId: _targetCategoryId,
    );
    if (mounted) {
      Navigator.pop(context, false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Smart suggestions turned off for "${widget.suggestion.merchant}".',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  String _getCategoryDisplayName(String id) {
    if (widget.categories != null) {
      for (final cat in widget.categories!) {
        if (cat.id == id) {
          return cat.label ?? id.toUpperCase();
        }
      }
    }

    switch (id) {
      case 'food':
        return 'Food & Drinks';
      case 'transport':
        return 'Transportation';
      case 'utilities':
        return 'Utilities & Bills';
      case 'entertainment':
        return 'Entertainment';
      case 'health':
        return 'Healthcare';
      case 'shopping':
        return 'Shopping';
      case 'education':
        return 'Education';
      case 'investment':
        return 'Investment';
      case 'gift':
      case 'gifts':
        return 'Gifts';
      case 'travel':
        return 'Travel';
      default:
        return id.toUpperCase();
    }
  }

  Color _getCategoryColor(String id) {
    switch (id) {
      case 'food':
        return Colors.orange;
      case 'transport':
        return Colors.blue;
      case 'utilities':
        return Colors.amber[700]!;
      case 'entertainment':
        return Colors.purple;
      case 'health':
        return Colors.red;
      case 'shopping':
        return Colors.teal;
      case 'education':
        return Colors.indigo;
      case 'investment':
        return Colors.green;
      default:
        return Colors.blueGrey;
    }
  }

  IconData _getCategoryIcon(String id) {
    switch (id) {
      case 'food':
        return Icons.restaurant_rounded;
      case 'transport':
        return Icons.directions_car_rounded;
      case 'utilities':
        return Icons.power_rounded;
      case 'entertainment':
        return Icons.movie_rounded;
      case 'health':
        return Icons.medical_services_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'education':
        return Icons.school_rounded;
      case 'investment':
        return Icons.trending_up_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final catColor = _getCategoryColor(_targetCategoryId);
    final catIcon = _getCategoryIcon(_targetCategoryId);
    final catName = _getCategoryDisplayName(_targetCategoryId);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Sparkler AI & Habit Header
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF59E0B), Color(0xFF8B5CF6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'HABIT MINER · ${widget.suggestion.reclassificationCount}x REPEAT',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFD97706),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Automate Categorization?',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Explanatory card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF0F172A)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                        height: 1.4,
                      ),
                      children: [
                        const TextSpan(text: "You've manually classified "),
                        TextSpan(
                          text: '"${widget.suggestion.merchant}"',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const TextSpan(text: ' into '),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: catColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(catIcon, size: 12, color: catColor),
                                const SizedBox(width: 4),
                                Text(
                                  catName,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: catColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        TextSpan(
                          text:
                              ' ${widget.suggestion.reclassificationCount} times. Create an auto-rule to apply this category automatically?',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Rule Name Field
                Text(
                  'RULE NAME',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: Colors.grey[500],
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.label_outline_rounded, size: 20),
                    hintText: 'e.g. Auto-Rule: Starbucks',
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF0F172A)
                        : const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),

                // Pattern Type Selector
                Text(
                  'PATTERN EVALUATION STRATEGY',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: Colors.grey[500],
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildPatternTypeChip(
                        RulePatternType.contains,
                        'Contains Keyword',
                        Icons.search_rounded,
                      ),
                      const SizedBox(width: 8),
                      _buildPatternTypeChip(
                        RulePatternType.regex,
                        'Regex Pattern',
                        Icons.code_rounded,
                      ),
                      const SizedBox(width: 8),
                      _buildPatternTypeChip(
                        RulePatternType.exact,
                        'Exact Match',
                        Icons.check_circle_outline_rounded,
                      ),
                      const SizedBox(width: 8),
                      _buildPatternTypeChip(
                        RulePatternType.startsWith,
                        'Starts With',
                        Icons.start_rounded,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Match Pattern Input
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'MATCH PATTERN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                        color: Colors.grey[500],
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          'Case-sensitive',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        ),
                        Transform.scale(
                          scale: 0.75,
                          child: Switch(
                            value: _isCaseSensitive,
                            onChanged: (val) {
                              setState(() => _isCaseSensitive = val);
                              _revalidatePattern();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _patternController,
                  onChanged: (_) => _revalidatePattern(),
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      _patternType == RulePatternType.regex
                          ? Icons.code_rounded
                          : Icons.filter_alt_outlined,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF0F172A)
                        : const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 14,
                    fontFamily: _patternType == RulePatternType.regex
                        ? 'monospace'
                        : null,
                  ),
                ),
                const SizedBox(height: 6),

                // Pattern Live Validation Indicator
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _validationError != null
                        ? Colors.red.withOpacity(0.12)
                        : (_matchesSample
                            ? const Color(0xFF10B981).withOpacity(0.12)
                            : Colors.amber.withOpacity(0.12)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _validationError != null
                            ? Icons.error_outline_rounded
                            : (_matchesSample
                                ? Icons.check_circle_rounded
                                : Icons.warning_amber_rounded),
                        size: 14,
                        color: _validationError != null
                            ? Colors.redAccent
                            : (_matchesSample
                                ? const Color(0xFF10B981)
                                : Colors.amber[700]),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _validationError != null
                              ? 'Pattern error: $_validationError'
                              : (_matchesSample
                                  ? '✓ Matches sample: "${widget.suggestion.merchant}"'
                                  : '⚠️ Pattern does not match sample "${widget.suggestion.merchant}"'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _validationError != null
                                ? Colors.redAccent
                                : (_matchesSample
                                    ? const Color(0xFF059669)
                                    : Colors.amber[800]),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Essentiality Selection Chips
                Text(
                  'BUDGET ESSENTIALITY (50/30/20)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: Colors.grey[500],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _buildEssentialityChip(
                      RuleEssentiality.unspecified,
                      'Default / Inherit',
                    ),
                    const SizedBox(width: 8),
                    _buildEssentialityChip(
                      RuleEssentiality.needs,
                      'Needs (Essential)',
                    ),
                    const SizedBox(width: 8),
                    _buildEssentialityChip(
                      RuleEssentiality.wants,
                      'Wants (Discretionary)',
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Primary Action: Create Rule
                ElevatedButton.icon(
                  onPressed: _isCreating ? null : _createRule,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 1,
                  ),
                  icon: _isCreating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.flash_on_rounded, size: 20),
                  label: Text(
                    _isCreating ? 'Creating Rule...' : 'Create Auto-Rule',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Secondary Actions: Don't Ask Again / Not Now
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _dismissPermanently,
                        icon: const Icon(
                          Icons.do_not_disturb_on_outlined,
                          size: 16,
                          color: Colors.grey,
                        ),
                        label: const Text(
                          "Don't Suggest Again",
                          style: TextStyle(color: Colors.grey, fontSize: 12.5),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text(
                          'Not Now',
                          style: TextStyle(fontSize: 13),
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

  Widget _buildPatternTypeChip(
    RulePatternType type,
    String label,
    IconData icon,
  ) {
    final isSelected = _patternType == type;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: () => _onPatternTypeChanged(type),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.primaryColor.withOpacity(0.15)
              : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? theme.primaryColor
                : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? theme.primaryColor : Colors.grey,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? theme.primaryColor
                    : (isDark ? Colors.grey[300] : Colors.grey[700]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEssentialityChip(RuleEssentiality essentiality, String label) {
    final isSelected = _targetEssentiality == essentiality;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color activeColor;
    switch (essentiality) {
      case RuleEssentiality.needs:
        activeColor = const Color(0xFF10B981);
        break;
      case RuleEssentiality.wants:
        activeColor = Colors.amber;
        break;
      case RuleEssentiality.unspecified:
        activeColor = theme.primaryColor;
        break;
    }

    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _targetEssentiality = essentiality);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected
                ? activeColor.withOpacity(0.15)
                : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? activeColor
                  : (isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0)),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected
                  ? activeColor
                  : (isDark ? Colors.grey[400] : Colors.grey[700]),
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
