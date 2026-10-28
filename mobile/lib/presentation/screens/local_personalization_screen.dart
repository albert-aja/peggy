import 'dart:async';
import 'package:flutter/material.dart';
import 'package:peggy/domain/services/local_pattern_analyzer.dart';
import 'package:peggy/domain/services/local_workflow_memory.dart';
import 'package:peggy/domain/services/scheduler_service.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/presentation/screens/budgets_goals_screen.dart';
import 'package:peggy/presentation/screens/recurring_screen.dart';

class LocalPersonalizationScreen extends StatefulWidget {
  const LocalPersonalizationScreen({super.key});
  @override
  State<LocalPersonalizationScreen> createState() =>
      _LocalPersonalizationScreenState();
}

class _LocalPersonalizationScreenState
    extends State<LocalPersonalizationScreen> {
  late LocalWorkflowMemory _memory;
  StreamSubscription<dynamic>? _auth;
  List<PatternObservation> _observations = [];
  Map<String, String> _aliases = {};
  List<String> _recent = [];
  List<RecurringCandidate> _recurring = [];
  List<LocalPatternInsight> _anomalies = [];
  List<LocalPatternInsight> _insights = [];
  bool _enabled = true;
  bool _loading = true;
  String? _error;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _memory = LocalWorkflowMemory(
      userScope: SupabaseAuthService().currentUserId,
    );
    try {
      _auth = SupabaseAuthService().authStateChanges.listen((_) {
        if (SupabaseAuthService().currentUserId != _memory.userScope &&
            mounted) {
          _revision++;
          setState(() {
            _loading = true;
            _observations = [];
            _aliases = {};
            _recent = [];
            _recurring = [];
            _anomalies = [];
            _insights = [];
          });
          final route = ModalRoute.of(context);
          if (route != null) {
            Navigator.of(context).popUntil((candidate) => candidate == route);
            Navigator.of(context).pop();
          }
        }
      });
    } on AssertionError {
      debugPrint('Local patterns account stream unavailable before auth init');
    }
    _load();
  }

  @override
  void dispose() {
    _revision++;
    _auth?.cancel();
    super.dispose();
  }

  bool _current(int revision) =>
      mounted &&
      revision == _revision &&
      SupabaseAuthService().currentUserId == _memory.userScope;

  Future<void> _load() async {
    final revision = ++_revision;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final enabled = await _memory.enabled;
      final observations = await _memory.observations();
      final aliases = await _memory.aliases();
      final recent = await _memory.recentSearches();
      await SchedulerService().loadRules();
      final now = DateTime.now();
      final recurring = LocalPatternAnalyzer.recurring(
        observations,
        now: now,
        existingRules: SchedulerService().rules,
      );
      if (!_current(revision)) return;
      setState(() {
        _enabled = enabled;
        _observations = observations;
        _aliases = aliases;
        _recent = recent;
        _recurring = recurring;
        _anomalies = LocalPatternAnalyzer.anomalies(observations, now: now);
        _insights = LocalPatternAnalyzer.spendingInsights(
          observations,
          now: now,
        );
      });
    } on Exception catch (error) {
      debugPrint('Local pattern load failed: ${error.runtimeType}');
      if (_current(revision)) {
        setState(
          () => _error =
              'Local patterns unavailable. Retry or reset local memory; financial records are unchanged.',
        );
      }
    } finally {
      if (_current(revision)) setState(() => _loading = false);
    }
  }

  Future<void> _change(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) await _load();
    } on Exception catch (error) {
      debugPrint('Local memory update failed: ${error.runtimeType}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update local memory. Please retry.'),
          ),
        );
      }
    }
  }

  Future<void> _addAlias() async {
    final titles =
        _observations.map((e) => e.transaction.title).toSet().toList()..sort();
    if (titles.isEmpty) return;
    var alias = '';
    var title = titles.first;
    final revision = _revision;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: const Text('Local search alias'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Only expands an exact search alias. Never renames, '
                  'merges, or rewrites merchant identities or transactions.',
                ),
                TextField(
                  onChanged: (value) => alias = value,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'Alias'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: title,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Existing merchant',
                  ),
                  items: titles
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(
                            value,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) update(() => title = value);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save alias'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && _current(revision)) {
      await _change(() => _memory.setAlias(alias.trim(), title));
    }
  }

  Widget _section(String title, List<Widget> children) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Local patterns and memory'),
      actions: [
        IconButton(
          tooltip: 'Refresh local patterns',
          onPressed: _load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Device-local, advisory only. Based on up to 2,000 locally '
                'available records from the last year with known pocket currency. '
                'Split, voided, pending and deleted entries are excluded. '
                'Missing history means abstention, not a financial conclusion.',
              ),
              if (_error != null)
                _section('Unavailable', [
                  Text(_error!),
                  TextButton(onPressed: _load, child: const Text('Retry')),
                  TextButton(
                    onPressed: () => _change(_memory.reset),
                    child: const Text('Reset workflow memory'),
                  ),
                ]),
              SwitchListTile(
                title: const Text('Local learning and suggestions'),
                subtitle: const Text(
                  'Shared with entry memory. Disabling retains '
                  'memory but hides patterns and stops learning.',
                ),
                value: _enabled,
                onChanged: (value) =>
                    _change(() => _memory.entry.setEnabled(value)),
              ),
              if (_enabled && _error == null) ...[
                _section('Possible recurring entries', [
                  const Text(
                    'At least four matching exact amounts and consistent '
                    'calendar intervals. Suggestions open a reviewable draft; '
                    'nothing is scheduled or executed automatically.',
                  ),
                  if (_recurring.isEmpty)
                    const Text('No sufficiently stable pattern.'),
                  for (final item in _recurring)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.source.title),
                      subtitle: Text(
                        '${item.currency} ${item.source.amount} · '
                        '${item.frequency.name} · ${item.observations} observations',
                      ),
                      trailing: TextButton(
                        child: const Text('Review draft'),
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  RecurringScreen(suggestedDraft: item),
                            ),
                          );
                          if (mounted) _load();
                        },
                      ),
                    ),
                ]),
                _section('Allocation choices', [
                  const Text(
                    'Budget category and goal-source suggestions use repeated '
                    'explicit saved choices. Available targets only; no suggested '
                    'amounts and no automatic allocations.',
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const BudgetGoalScreen(),
                      ),
                    ),
                    child: const Text('Review budgets and goals'),
                  ),
                ]),
                _section('Unusual spending amounts', [
                  if (_anomalies.isEmpty)
                    const Text(
                      'No outlier supported by at least eight earlier comparable entries.',
                    ),
                  for (final item in _anomalies)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.title),
                      subtitle: Text(item.explanation),
                    ),
                ]),
                _section('Contextual spending observations', [
                  if (_insights.isEmpty)
                    const Text(
                      'Need at least five comparable entries in each period.',
                    ),
                  for (final item in _insights)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.title),
                      subtitle: Text(item.explanation),
                    ),
                ]),
                _section('Explicit search aliases', [
                  for (final alias in _aliases.entries)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(alias.key),
                      subtitle: Text(alias.value),
                      trailing: IconButton(
                        tooltip: 'Forget alias',
                        onPressed: () =>
                            _change(() => _memory.forgetAlias(alias.key)),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                  TextButton(
                    onPressed: _observations.isEmpty ? null : _addAlias,
                    child: const Text('Add alias'),
                  ),
                ]),
                _section('Recent submitted searches', [
                  for (final query in _recent) Text(query),
                  TextButton(
                    onPressed: () => _change(_memory.forgetSearches),
                    child: const Text('Forget search history'),
                  ),
                ]),
              ],
            ],
          ),
  );
}
