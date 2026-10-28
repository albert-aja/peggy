import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/entry_preference_memory.dart';
import 'package:peggy/domain/services/local_personalization_lifecycle.dart';
import 'package:peggy/domain/services/personalization_metrics.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';

class PersonalizationPrivacyScreen extends StatefulWidget {
  const PersonalizationPrivacyScreen({
    super.key,
    this.userScope,
    this.metrics,
    this.lifecycle,
  });

  final String? userScope;
  final PersonalizationMetrics? metrics;
  final LocalPersonalizationLifecycle? lifecycle;

  @override
  State<PersonalizationPrivacyScreen> createState() =>
      _PersonalizationPrivacyScreenState();
}

class _PersonalizationPrivacyScreenState
    extends State<PersonalizationPrivacyScreen> {
  late final _metrics =
      widget.metrics ?? PersonalizationMetrics(userScope: widget.userScope);
  late final _lifecycle =
      widget.lifecycle ??
      LocalPersonalizationLifecycle(userScope: widget.userScope);
  bool _enabled = false;
  bool _forget = false;
  bool _busy = true;
  String? _error;
  String? _probeStatus;
  Map<String, dynamic> _data = {};
  Map<String, int> _counts = {};
  StreamSubscription<dynamic>? _auth;
  bool get _current =>
      mounted &&
      (widget.metrics != null ||
          widget.userScope == SupabaseAuthService().currentUserId);

  @override
  void initState() {
    super.initState();
    if (widget.metrics == null) {
      try {
        _auth = SupabaseAuthService().authStateChanges.listen((_) {
          if (mounted && !_current) {
            setState(() {
              _busy = true;
              _data = {};
              _counts = {};
            });
            final route = ModalRoute.of(context);
            if (route != null) {
              Navigator.of(context).popUntil((candidate) => candidate == route);
              Navigator.of(context).pop();
            }
          }
        });
      } on AssertionError {
        debugPrint('Privacy account stream unavailable before auth init');
      }
    }
    _refresh();
  }

  @override
  void dispose() {
    _auth?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final enabled = await _metrics.isEnabled();
      final forget = await _lifecycle.forgetOnSignOut();
      final data = await _metrics.inspect();
      final counts = await _lifecycle.storageCounts();
      if (!_current) return;
      setState(() {
        _enabled = enabled;
        _forget = forget;
        _data = data;
        _counts = counts;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Local diagnostics could not be loaded. No data was shared.';
        _busy = false;
      });
    }
  }

  Future<void> _act(Future<void> Function() action) async {
    if (!_current) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Operation failed. Please retry; no data was shared.',
        );
      }
    }
    await _refresh();
  }

  Future<void> _purge() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Forget this profile’s personalization?'),
        content: const Text(
          'Erase learned evidence, legacy memory and decay preferences, aliases, '
          'workflow hints, diagnostic samples and opt-in settings on this device. '
          'Learning will be disabled; only its opt-out marker remains. '
          'Transactions, explicit schedules and other profiles are untouched. '
          'This does NOT delete your server account. Erasure is logical, not '
          'forensic secure deletion of SQLite pages or existing device backups.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Forget personalization'),
          ),
        ],
      ),
    );
    if (confirmed == true && _current) await _act(_lifecycle.purge);
  }

  Future<void> _probe() async {
    final memory = EntryPreferenceMemory(userScope: widget.userScope);
    if (!await memory.isEnabled()) {
      if (mounted) {
        setState(
          () => _probeStatus =
              'Probe not run: learning is disabled. Re-enable learning in '
              'Local Personalization before measuring the lookup path.',
        );
      }
      return;
    }
    // Synthetic input only; no merchant, query, amount or note is retained.
    for (var index = 0; index < 21; index++) {
      await _metrics.measureLookup(
        () => memory.suggest(
          merchant: '__diagnostic_no_match__',
          type: TransactionType.expense,
          currency: 'USD',
          categories: {},
          pockets: {},
          tags: {},
        ),
        cold: index == 0,
      );
    }
    if (mounted) {
      setState(
        () => _probeStatus =
            'Completed 1 first-call + 20 warm synthetic no-match lookups on '
            '${defaultTargetPlatform.name}, '
            '${kProfileMode
                ? 'profile'
                : kReleaseMode
                ? 'release'
                : 'debug'} build. '
            'First-call is NOT a process-cold or populated-merchant benchmark.',
      );
    }
  }

  String _timing(String key) {
    final samples = List<num>.from(_data[key] as List? ?? [])..sort();
    if (samples.isEmpty) return 'Not measured';
    final p50 = samples[((samples.length - 1) * .5).ceil()] / 1000;
    final p95 = samples[((samples.length - 1) * .95).ceil()] / 1000;
    return 'n=${samples.length}, p50 ${p50.toStringAsFixed(2)} ms, '
        'p95 ${p95.toStringAsFixed(2)} ms';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Local privacy & diagnostics')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          widget.userScope == null
              ? 'Applies to the guest/local profile only.'
              : 'Applies to the current signed-in profile on this device only.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Storage protection: learned merchant/category/pocket/amount/note/tag '
          'evidence and workflow hints are in plain SQLite (peggy_local.db); '
          'legacy memory is in SharedPreferences. App sandbox and device locking '
          'help against other ordinary apps, not rooted/jailbroken devices, '
          'debuggers, malware with device access, or an unlocked shared device. '
          'There is no application-level encryption at rest for this data.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Backups: Peggy encrypted exports exclude personalization tables and '
          'legacy keys. Android backup rules exclude databases and preferences '
          'from cloud backup and device transfer. iOS excludes Documents, '
          'Library/Application Support and Library/Preferences from backup '
          'because financial and learned data share those stores. These are '
          'configured safeguards, not verified guarantees on every OS/vendor. '
          'Existing backups, screenshots and manual device copies are not erased.',
        ),
        SwitchListTile(
          title: const Text('Forget personalization on sign out'),
          subtitle: const Text(
            'Erase this profile’s local learning before sign out. '
            'Not server account deletion.',
          ),
          value: _forget,
          onChanged: _busy
              ? null
              : (value) => _act(() => _lifecycle.setForgetOnSignOut(value)),
        ),
        OutlinedButton(
          onPressed: _busy ? null : _purge,
          child: const Text('Forget this profile’s personalization'),
        ),
        const Divider(),
        SwitchListTile(
          title: const Text('Opt in to local diagnostic measurements'),
          subtitle: const Text(
            'Off by default. Counters and durations only, no merchant, note, '
            'amount, query or account identifier in measurements. No upload. '
            'Stored under this local profile; not anonymous against device access. '
            'Disabling also erases measurements.',
          ),
          value: _enabled,
          onChanged: _busy
              ? null
              : (value) => _act(() => _metrics.setEnabled(value)),
        ),
        const Text(
          'At most 128 samples per timing; counters saturate at 1 billion.',
        ),
        for (final event in PersonalizationEvent.values)
          ListTile(
            title: Text(event.name),
            trailing: Text('${_data[event.name] ?? 0}'),
          ),
        Text('Lookup opportunities: ${_data['lookupCount'] ?? 0}'),
        Text('Lookup first-call/cold: ${_timing('lookupColdMicros')}'),
        Text('Lookup warm: ${_timing('lookupWarmMicros')}'),
        Text('Entry completion: ${_timing('completionMicros')}'),
        const Text(
          'Coverage = suggestionShown / lookup opportunities, where hooked. '
          'Acceptance/rejection are explicit actions, not inferred correctness. '
          'Entry completion is elapsed foreground draft time, not controlled '
          'task completion. Missing measurements are not zero latency.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Profile rows and payload bytes (not allocated database size; '
          'evidence bytes count merchant/value/rejection text only):',
        ),
        for (final count in _counts.entries)
          Text('${count.key}: ${count.value}'),
        Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: _busy ? null : () => _act(_metrics.reset),
              child: const Text('Reset measurements'),
            ),
            TextButton(
              onPressed: _busy ? null : () => _act(() async {}),
              child: const Text('Refresh measurements'),
            ),
            TextButton(
              onPressed: _busy || !_enabled ? null : () => _act(_probe),
              child: const Text('Run synthetic lookup probe'),
            ),
          ],
        ),
        if (_probeStatus != null) Text(_probeStatus!),
        const Text(
          'Device evaluation: run a profile build on physical Android and iOS; '
          'restart the app for process-cold runs, then repeat representative '
          'merchant lookups and entry tasks with small/large histories. Inspect '
          'first-call/warm p50/p95, coverage, accept/reject and completion samples. '
          'Compare learning on/off with identical tasks. No hardware results '
          'are bundled or claimed; debug/desktop probes are not release evidence. '
          'Share only these aggregate measurements, never financial logs.',
        ),
        if (_busy) const LinearProgressIndicator(),
        if (_error != null) Text(_error!),
      ],
    ),
  );
}
