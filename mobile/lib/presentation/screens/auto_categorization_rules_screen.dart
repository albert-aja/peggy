import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:collection/collection.dart';
import 'package:peggy/data/models/auto_categorization_rule.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/rule_diagnostic_issue.dart';
import 'package:peggy/data/models/smart_rule_suggestion.dart';
import 'package:peggy/data/models/subcategory.dart';
import 'package:peggy/domain/services/auto_categorization_rule_service.dart';
import 'package:peggy/domain/services/smart_rule_suggester_service.dart';
import 'package:peggy/presentation/widgets/rule_diagnostics_sheet.dart';
import 'package:peggy/presentation/widgets/smart_rule_suggestion_sheet.dart';
import 'package:uuid/uuid.dart';

/// Interactive Rule Builder & Management Hub for User-Defined Auto-Categorization.
class AutoCategorizationRulesScreen extends StatefulWidget {
  const AutoCategorizationRulesScreen({super.key});

  @override
  State<AutoCategorizationRulesScreen> createState() =>
      _AutoCategorizationRulesScreenState();
}

class _AutoCategorizationRulesScreenState
    extends State<AutoCategorizationRulesScreen> {
  final AutoCategorizationRuleService _ruleService =
      AutoCategorizationRuleService();
  final SmartRuleSuggesterService _suggesterService =
      SmartRuleSuggesterService();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    if (!_ruleService.isInitialized) {
      await _ruleService.initialize();
    }
    if (!_suggesterService.isInitialized) {
      await _suggesterService.initialize();
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Auto-Categorization Rules'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.playlist_add_rounded),
            tooltip: 'Load Presets',
            onPressed: _showPresetsDialog,
          ),
          AnimatedBuilder(
            animation: _ruleService,
            builder: (context, _) {
              final issues = _ruleService.runDiagnosticLint();
              return IconButton(
                icon: Badge(
                  isLabelVisible: issues.isNotEmpty,
                  label: Text('${issues.length}'),
                  backgroundColor: Colors.redAccent,
                  child: const Icon(Icons.troubleshoot_rounded),
                ),
                tooltip: 'Rule Shadowing Diagnostics',
                onPressed: () => RuleDiagnosticsSheet.show(
                  context,
                  ruleService: _ruleService,
                ),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (val) {
              if (val == 'reset') {
                _confirmResetDefaults();
              } else if (val == 'export') {
                _exportRulesJson();
              } else if (val == 'import') {
                _importRulesDialog();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.file_upload_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Export Rules JSON'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'import',
                child: Row(
                  children: [
                    Icon(Icons.file_download_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Import Rules JSON'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'reset',
                child: Row(
                  children: [
                    Icon(Icons.restore_rounded, size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Reset to Defaults', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : AnimatedBuilder(
              animation: _ruleService,
              builder: (context, _) {
                final rules = _ruleService.rules;
                final activeCount = rules.where((r) => r.isEnabled).length;
                final totalHits = rules.fold<int>(0, (acc, r) => acc + r.matchCount);
                final lintIssues = _ruleService.runDiagnosticLint();

                return Column(
                  children: [
                    // Summary KPI Header
                    _buildKpiSummary(context, rules.length, activeCount, totalHits),

                    // Diagnostic Conflict Alert Banner
                    _buildDiagnosticConflictBanner(context, lintIssues),

                    // Mined Habit Suggestions Banner
                    _buildHabitSuggestionsBanner(context),

                    // Rules List
                    Expanded(
                      child: rules.isEmpty
                          ? _buildEmptyState(context)
                          : Theme(
                              data: theme.copyWith(
                                canvasColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                              ),
                              child: ReorderableListView.builder(
                                padding: const EdgeInsets.only(
                                  left: 16,
                                  right: 16,
                                  top: 8,
                                  bottom: 88,
                                ),
                                itemCount: rules.length,
                                onReorder: (oldIndex, newIndex) {
                                  HapticFeedback.lightImpact();
                                  _ruleService.reorderRules(oldIndex, newIndex);
                                },
                                itemBuilder: (context, index) {
                                  final rule = rules[index];
                                  final conflict = lintIssues.firstWhereOrNull(
                                    (iss) => iss.shadowedRule.id == rule.id,
                                  );
                                  return _RuleItemCard(
                                    key: ValueKey(rule.id),
                                    rule: rule,
                                    priorityIndex: index + 1,
                                    shadowedByRuleName:
                                        conflict?.higherPriorityRule.name,
                                    onToggle: (enabled) {
                                      HapticFeedback.selectionClick();
                                      _ruleService.toggleRule(rule.id, enabled);
                                    },
                                    onTap: () => _openRuleEditor(rule: rule),
                                    onDelete: () => _confirmDeleteRule(rule),
                                    onDuplicate: () => _duplicateRule(rule),
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openRuleEditor(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Rule'),
      ),
    );
  }

  Widget _buildKpiSummary(
    BuildContext context,
    int totalCount,
    int activeCount,
    int totalHits,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildMetricTile(
              label: 'Total Rules',
              value: '$totalCount',
              icon: Icons.rule_rounded,
              color: Colors.blue,
            ),
          ),
          Container(
            height: 32,
            width: 1,
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
          Expanded(
            child: _buildMetricTile(
              label: 'Active',
              value: '$activeCount',
              icon: Icons.check_circle_outline_rounded,
              color: const Color(0xFF10B981),
            ),
          ),
          Container(
            height: 32,
            width: 1,
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
          Expanded(
            child: _buildMetricTile(
              label: 'Auto Matches',
              value: '$totalHits',
              icon: Icons.auto_awesome_rounded,
              color: Colors.amber,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildDiagnosticConflictBanner(
    BuildContext context,
    List<RuleLintIssue> issues,
  ) {
    if (issues.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final first = issues.first;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF451A1A) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFEF4444).withOpacity(0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(isDark ? 0.15 : 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: Color(0xFFDC2626),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Text(
                      'Rule Shadowing Detected',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF991B1B),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${issues.length}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Rule "${first.higherPriorityRule.name}" (P${first.higherPriorityRule.priority}) completely shadows "${first.shadowedRule.name}" (P${first.shadowedRule.priority}). Any matching transaction is intercepted.',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.grey[300] : Colors.grey[800],
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  side: const BorderSide(color: Color(0xFFEF4444)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                ),
                icon: const Icon(
                  Icons.auto_fix_high_rounded,
                  size: 14,
                  color: Color(0xFFDC2626),
                ),
                label: const Text(
                  'Review & 1-Tap Fix',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFDC2626),
                  ),
                ),
                onPressed: () {
                  RuleDiagnosticsSheet.show(
                    context,
                    ruleService: _ruleService,
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHabitSuggestionsBanner(BuildContext context) {
    return AnimatedBuilder(
      animation: _suggesterService,
      builder: (context, _) {
        final pending = _suggesterService.getPendingSuggestions(
          ruleService: _ruleService,
        );
        if (pending.isEmpty) return const SizedBox.shrink();

        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final first = pending.first;

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      const Color(0xFF1E293B),
                      const Color(0xFF2E1065).withOpacity(0.5),
                    ]
                  : [
                      const Color(0xFFFFFBEB),
                      const Color(0xFFF3E8FF),
                    ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFF59E0B).withOpacity(0.5),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.amber.withOpacity(isDark ? 0.15 : 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: Color(0xFFD97706),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          'Mined Habits',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${pending.length}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 16),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Dismiss suggestion',
                    onPressed: () {
                      _suggesterService.dismissSuggestion(
                        first.merchant,
                        targetCategoryId: first.targetCategoryId,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[300] : Colors.grey[700],
                    height: 1.3,
                  ),
                  children: [
                    const TextSpan(text: 'Categorized '),
                    TextSpan(
                      text: '"${first.merchant}"',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    TextSpan(
                      text: ' as ${first.targetCategoryId.toUpperCase()} ',
                    ),
                    TextSpan(
                      text: '${first.reclassificationCount} times',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFD97706),
                      ),
                    ),
                    const TextSpan(text: '. Create rule to automate?'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      side: const BorderSide(color: Color(0xFFF59E0B)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                    ),
                    icon: const Icon(
                      Icons.flash_on_rounded,
                      size: 14,
                      color: Color(0xFFD97706),
                    ),
                    label: const Text(
                      'Review & Create Rule',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFD97706),
                      ),
                    ),
                    onPressed: () async {
                      await SmartRuleSuggestionSheet.show(
                        context,
                        suggestion: first,
                        ruleService: _ruleService,
                        suggesterService: _suggesterService,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.rule_folder_outlined,
            size: 64,
            color: Colors.grey.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Custom Rules Yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Define regex keyword triggers to automatically categorize incoming transactions and mark them as Needs or Wants.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => _openRuleEditor(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create First Rule'),
          ),
        ],
      ),
    );
  }

  void _openRuleEditor({AutoCategorizationRule? rule}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _RuleEditorSheet(
        rule: rule,
        onSave: (savedRule) async {
          if (rule == null) {
            await _ruleService.addRule(savedRule);
          } else {
            await _ruleService.updateRule(savedRule);
          }
        },
      ),
    );
  }

  void _confirmDeleteRule(AutoCategorizationRule rule) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Rule?'),
        content: Text('Are you sure you want to delete "${rule.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _ruleService.deleteRule(rule.id);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _duplicateRule(AutoCategorizationRule rule) {
    final copy = rule.copyWith(
      id: const Uuid().v4(),
      name: '${rule.name} (Copy)',
      matchCount: 0,
      lastMatchedAt: null,
      priority: rule.priority + 1,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _ruleService.addRule(copy);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Duplicated "${rule.name}"')),
    );
  }

  void _confirmResetDefaults() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset to Defaults?'),
        content: const Text(
          'This will replace all custom rules with the standard starter templates (PLN utilities, Indomaret food, Grab transport, etc.).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _ruleService.resetToDefaults();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _showPresetsDialog() {
    final presets = [
      (
        name: 'PLN Electricity & Token',
        pattern: r'PLN|Token|Listrik',
        patternType: RulePatternType.regex,
        category: 'utilities',
        subcategory: 'util_elec',
        essentiality: RuleEssentiality.needs,
        tags: ['bills'],
      ),
      (
        name: 'Indomaret & Alfamart Groceries',
        pattern: r'indomaret|alfamart|superindo',
        patternType: RulePatternType.regex,
        category: 'food',
        subcategory: 'food_groceries',
        essentiality: RuleEssentiality.needs,
        tags: <String>[],
      ),
      (
        name: 'Grab & Gojek Transport',
        pattern: r'grab|gojek|maxim|indriver',
        patternType: RulePatternType.regex,
        category: 'transport',
        subcategory: 'trans_taxi',
        essentiality: RuleEssentiality.needs,
        tags: <String>[],
      ),
      (
        name: 'Netflix & Spotify Subscriptions',
        pattern: r'netflix|spotify|disney|youtube premium',
        patternType: RulePatternType.regex,
        category: 'entertainment',
        subcategory: 'ent_stream',
        essentiality: RuleEssentiality.wants,
        tags: ['subscription'],
      ),
      (
        name: 'Coffee & Cafes',
        pattern: r'kopi|starbucks|fore|kenangan|tomoro',
        patternType: RulePatternType.regex,
        category: 'food',
        subcategory: 'food_coffee',
        essentiality: RuleEssentiality.wants,
        tags: <String>[],
      ),
      (
        name: 'Apotek & Medicine',
        pattern: r'apotek|kimia farma|halodoc|k24',
        patternType: RulePatternType.regex,
        category: 'health',
        subcategory: 'hlth_meds',
        essentiality: RuleEssentiality.needs,
        tags: <String>[],
      ),
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Starter Rule Templates',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tap to add curated rules to your active rule engine.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: presets.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final p = presets[i];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text(
                      '${p.category.toUpperCase()} • ${p.essentiality.label} • ${p.pattern}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    trailing: const Icon(Icons.add_circle_outline_rounded, color: Colors.blue),
                    onTap: () {
                      Navigator.pop(ctx);
                      final newRule = AutoCategorizationRule(
                        id: const Uuid().v4(),
                        name: p.name,
                        patternType: p.patternType,
                        pattern: p.pattern,
                        targetCategoryId: p.category,
                        targetSubcategoryId: p.subcategory,
                        targetEssentiality: p.essentiality,
                        targetTags: p.tags,
                        priority: (_ruleService.rules.length + 1) * 10,
                      );
                      _ruleService.addRule(newRule);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Added "${p.name}" rule')),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _exportRulesJson() {
    final jsonStr = _ruleService.exportRulesJson();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export Rules JSON'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Copy rule definitions to clipboard:'),
              const SizedBox(height: 12),
              Container(
                height: 180,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    jsonStr,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonStr));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Copied rules JSON to clipboard!')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Copy to Clipboard'),
          ),
        ],
      ),
    );
  }

  void _importRulesDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Rules JSON'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Paste exported JSON rules list below:'),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 6,
                decoration: InputDecoration(
                  hintText: '[\n  {\n    "id": "...",\n    "name": "..."\n  }\n]',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final count = await _ruleService.importRulesJson(controller.text);
              if (mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      count > 0
                          ? 'Successfully imported $count rules!'
                          : 'Failed to import rules: invalid JSON format',
                    ),
                  ),
                );
              }
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }
}

/// Rule list item card with priority indicator and interactive actions.
class _RuleItemCard extends StatelessWidget {
  final AutoCategorizationRule rule;
  final int priorityIndex;
  final String? shadowedByRuleName;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onDuplicate;

  const _RuleItemCard({
    super.key,
    required this.rule,
    required this.priorityIndex,
    this.shadowedByRuleName,
    required this.onToggle,
    required this.onTap,
    required this.onDelete,
    required this.onDuplicate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final categoryColor = _getCategoryColor(rule.targetCategoryId);
    final categoryIcon = _getCategoryIcon(rule.targetCategoryId);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: rule.isEnabled
              ? (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
              : (isDark ? const Color(0xFF262626) : const Color(0xFFF1F5F9)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag handle & priority index badge
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$priorityIndex',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Icon(
                      Icons.drag_indicator_rounded,
                      size: 18,
                      color: Colors.grey.withOpacity(0.5),
                    ),
                  ],
                ),
                const SizedBox(width: 10),

                // Category Avatar
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: categoryColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(categoryIcon, size: 20, color: categoryColor),
                ),
                const SizedBox(width: 12),

                // Rule content details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              rule.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: rule.isEnabled
                                    ? (isDark ? Colors.white : Colors.black87)
                                    : Colors.grey,
                              ),
                            ),
                          ),
                          // Enabled toggle switch
                          Switch(
                            value: rule.isEnabled,
                            onChanged: onToggle,
                            activeColor: Colors.blue,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Pattern syntax badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${rule.patternType.shortLabel}: ',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.blue[300] : Colors.blue[700],
                              ),
                            ),
                            Flexible(
                              child: Text(
                                rule.pattern,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Badges Row: Category, Subcategory, Essentiality, Tags
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          // Category & subcategory badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: categoryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              rule.targetSubcategoryId != null
                                  ? '${rule.targetCategoryId} • ${rule.targetSubcategoryId}'
                                  : rule.targetCategoryId,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: categoryColor,
                              ),
                            ),
                          ),

                          // Essentiality badge
                          if (rule.targetEssentiality == RuleEssentiality.needs)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withOpacity(0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.star, size: 10, color: Color(0xFF10B981)),
                                  SizedBox(width: 3),
                                  Text(
                                    'Needs',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (rule.targetEssentiality == RuleEssentiality.wants)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Wants',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.amber,
                                ),
                              ),
                            ),

                          // Match count badge
                          if (rule.matchCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${rule.matchCount} hits',
                                style: const TextStyle(fontSize: 10, color: Colors.grey),
                              ),
                            ),

                          // Shadowed conflict badge
                          if (shadowedByRuleName != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.warning_amber_rounded, size: 10, color: Colors.redAccent),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Shadowed by "$shadowedByRuleName"',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getCategoryColor(String categoryId) {
    switch (categoryId) {
      case 'food':
        return Colors.orange;
      case 'transport':
        return Colors.blue;
      case 'utilities':
        return Colors.amber[700]!;
      case 'entertainment':
        return Colors.purple;
      case 'health':
        return const Color(0xFF10B981);
      case 'shopping':
        return Colors.pink;
      case 'investment':
        return Colors.teal;
      case 'salary':
        return Colors.green;
      default:
        return Colors.indigo;
    }
  }

  IconData _getCategoryIcon(String categoryId) {
    switch (categoryId) {
      case 'food':
        return Icons.restaurant_rounded;
      case 'transport':
        return Icons.directions_car_rounded;
      case 'utilities':
        return Icons.power_rounded;
      case 'entertainment':
        return Icons.movie_filter_rounded;
      case 'health':
        return Icons.medical_services_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'investment':
        return Icons.trending_up_rounded;
      case 'salary':
        return Icons.payments_rounded;
      default:
        return Icons.category_rounded;
    }
  }
}

/// Interactive Rule Builder & Live Test Sandbox Modal Sheet
class _RuleEditorSheet extends StatefulWidget {
  final AutoCategorizationRule? rule;
  final ValueChanged<AutoCategorizationRule> onSave;

  const _RuleEditorSheet({this.rule, required this.onSave});

  @override
  State<_RuleEditorSheet> createState() => _RuleEditorSheetState();
}

class _RuleEditorSheetState extends State<_RuleEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _patternController;
  late TextEditingController _tagsController;
  late TextEditingController _sandboxController;

  late RulePatternType _patternType;
  late bool _caseSensitive;
  late String _selectedCategoryId;
  String? _selectedSubcategoryId;
  late RuleEssentiality _selectedEssentiality;

  // Sandbox Live Test Evaluation State
  bool? _sandboxIsMatch;
  String? _sandboxError;
  String? _sandboxMatchedSubstring;

  final List<String> _categories = [
    'food',
    'transport',
    'utilities',
    'entertainment',
    'health',
    'shopping',
    'salary',
    'investment',
    'education',
    'gift',
    'travel',
  ];

  @override
  void initState() {
    super.initState();
    final r = widget.rule;
    _nameController = TextEditingController(text: r?.name ?? '');
    _patternController = TextEditingController(text: r?.pattern ?? '');
    _tagsController = TextEditingController(text: r?.targetTags.join(', ') ?? '');
    _sandboxController = TextEditingController();

    _patternType = r?.patternType ?? RulePatternType.contains;
    _caseSensitive = r?.caseSensitive ?? false;
    _selectedCategoryId = r?.targetCategoryId ?? 'utilities';
    _selectedSubcategoryId = r?.targetSubcategoryId;
    _selectedEssentiality = r?.targetEssentiality ?? RuleEssentiality.unspecified;

    _patternController.addListener(_runSandboxTest);
    _sandboxController.addListener(_runSandboxTest);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _patternController.dispose();
    _tagsController.dispose();
    _sandboxController.dispose();
    super.dispose();
  }

  void _runSandboxTest() {
    final pattern = _patternController.text;
    final sample = _sandboxController.text;

    if (sample.trim().isEmpty) {
      setState(() {
        _sandboxIsMatch = null;
        _sandboxError = null;
        _sandboxMatchedSubstring = null;
      });
      return;
    }

    final result = AutoCategorizationRuleService().testPattern(
      pattern: pattern,
      patternType: _patternType,
      sampleText: sample,
      caseSensitive: _caseSensitive,
    );

    setState(() {
      _sandboxIsMatch = result.isMatch;
      _sandboxError = result.error;
      _sandboxMatchedSubstring = result.matchedSubstring;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEditing = widget.rule != null;

    return Material(
      color: isDark ? const Color(0xFF0F172A) : Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Sheet Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_fix_high_rounded,
                          color: isDark ? Colors.blue[300] : Colors.blue[700],
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isEditing ? 'Edit Rule' : 'New Categorization Rule',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Form Body
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Rule Name
                        TextFormField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            labelText: 'Rule Name *',
                            hintText: 'e.g. PLN Electricity & Token',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Please enter rule name' : null,
                        ),
                        const SizedBox(height: 16),

                        // Pattern Type Dropdown
                        DropdownButtonFormField<RulePatternType>(
                          value: _patternType,
                          decoration: InputDecoration(
                            labelText: 'Pattern Type',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          items: RulePatternType.values.map((type) {
                            return DropdownMenuItem(
                              value: type,
                              child: Text(type.label),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _patternType = val);
                              _runSandboxTest();
                            }
                          },
                        ),
                        const SizedBox(height: 16),

                        // Trigger Pattern Input
                        TextFormField(
                          controller: _patternController,
                          decoration: InputDecoration(
                            labelText: 'Trigger Keyword(s) / Regex *',
                            hintText: _patternType == RulePatternType.regex
                                ? 'e.g. PLN|Token|Listrik'
                                : 'e.g. PLN, Token',
                            helperText: _patternType == RulePatternType.regex
                                ? 'Standard RegExp syntax (e.g. "PLN|Token", "^indomaret.*point")'
                                : 'Separate multiple keywords with commas or vertical bars (|)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Please enter trigger keyword or regex';
                            }
                            if (_patternType == RulePatternType.regex) {
                              try {
                                RegExp(v.trim(), caseSensitive: _caseSensitive);
                              } catch (_) {
                                return 'Invalid regular expression';
                              }
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),

                        // Case Sensitive Switch
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Case Sensitive Matching'),
                          value: _caseSensitive,
                          onChanged: (v) {
                            setState(() => _caseSensitive = v);
                            _runSandboxTest();
                          },
                        ),
                        const Divider(height: 24),

                        // Target Category & Essentiality
                        const Text(
                          'Action & Categorization',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),

                        DropdownButtonFormField<String>(
                          value: _selectedCategoryId,
                          decoration: InputDecoration(
                            labelText: 'Target Category *',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          items: _categories.map((catId) {
                            return DropdownMenuItem(
                              value: catId,
                              child: Text(catId.toUpperCase()),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedCategoryId = val;
                                _selectedSubcategoryId = null;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 14),

                        // Essentiality (Needs vs Wants) ChoiceChips
                        const Text(
                          'Essentiality (Needs / Wants)',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ChoiceChip(
                              label: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.star, size: 14, color: Color(0xFF10B981)),
                                  SizedBox(width: 4),
                                  Text('Needs (Essential)'),
                                ],
                              ),
                              selected: _selectedEssentiality == RuleEssentiality.needs,
                              onSelected: (sel) {
                                setState(() {
                                  _selectedEssentiality =
                                      sel ? RuleEssentiality.needs : RuleEssentiality.unspecified;
                                });
                              },
                            ),
                            ChoiceChip(
                              label: const Text('Wants (Discretionary)'),
                              selected: _selectedEssentiality == RuleEssentiality.wants,
                              onSelected: (sel) {
                                setState(() {
                                  _selectedEssentiality =
                                      sel ? RuleEssentiality.wants : RuleEssentiality.unspecified;
                                });
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Target Tags field
                        TextFormField(
                          controller: _tagsController,
                          decoration: InputDecoration(
                            labelText: 'Auto-Attach Tags (Optional)',
                            hintText: 'e.g. bills, subscription, travel',
                            helperText: 'Tags will be automatically added to the note',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const Divider(height: 32),

                        // Live Interactive Test Sandbox
                        _buildLiveTestSandbox(isDark),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom Save Action
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _saveRule,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      isEditing ? 'Save Changes' : 'Create Rule',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveTestSandbox(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.science_outlined, size: 18, color: Colors.blue),
              SizedBox(width: 6),
              Text(
                'Interactive Test Sandbox',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Type sample merchant text below to test your pattern in real time:',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _sandboxController,
            decoration: InputDecoration(
              hintText: 'e.g. PLN PRABAYAR 100K or INDOMARET POINT',
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              filled: true,
              fillColor: isDark ? const Color(0xFF0F172A) : Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 10),

          // Live Result Indicator
          if (_sandboxError != null)
            Row(
              children: [
                const Icon(Icons.warning_rounded, size: 16, color: Colors.amber),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _sandboxError!,
                    style: const TextStyle(fontSize: 11, color: Colors.amber, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            )
          else if (_sandboxIsMatch == true)
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, size: 16, color: Color(0xFF10B981)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Matches! Categorizes as "${_selectedCategoryId.toUpperCase()}" (${_selectedEssentiality.label})',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF10B981), fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            )
          else if (_sandboxIsMatch == false)
            const Row(
              children: [
                Icon(Icons.cancel_rounded, size: 16, color: Colors.red),
                SizedBox(width: 6),
                Text(
                  'No match for this sample text',
                  style: TextStyle(fontSize: 11, color: Colors.red, fontWeight: FontWeight.w500),
                ),
              ],
            ),
        ],
      ),
    );
  }

  void _saveRule() {
    if (!_formKey.currentState!.validate()) return;

    final tags = _tagsController.text
        .split(',')
        .map((t) => t.trim().replaceAll('#', ''))
        .where((t) => t.isNotEmpty)
        .toList();

    final rule = AutoCategorizationRule(
      id: widget.rule?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      patternType: _patternType,
      pattern: _patternController.text.trim(),
      caseSensitive: _caseSensitive,
      targetCategoryId: _selectedCategoryId,
      targetSubcategoryId: _selectedSubcategoryId,
      targetEssentiality: _selectedEssentiality,
      targetTags: tags,
      priority: widget.rule?.priority ?? 0,
      isEnabled: widget.rule?.isEnabled ?? true,
      matchCount: widget.rule?.matchCount ?? 0,
      lastMatchedAt: widget.rule?.lastMatchedAt,
      createdAt: widget.rule?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    widget.onSave(rule);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved "${rule.name}"')),
    );
  }
}
