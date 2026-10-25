import 'package:flutter/material.dart';
import 'package:peggy/domain/services/device_session_service.dart';

/// Multi-device session manager: lists every signed-in device and allows
/// revoking one or all other sessions remotely.
class ActiveDevicesScreen extends StatefulWidget {
  const ActiveDevicesScreen({super.key});

  @override
  State<ActiveDevicesScreen> createState() => _ActiveDevicesScreenState();
}

class _ActiveDevicesScreenState extends State<ActiveDevicesScreen> {
  final DeviceSessionService _service = DeviceSessionService();
  List<DeviceSession> _sessions = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _service.registerCurrentDevice();
      final sessions = await _service.listSessions();
      if (mounted) setState(() => _sessions = sessions);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load devices. Pull to retry.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _revoke(DeviceSession s) async {
    final ok = await _confirm(
      'Sign out ${s.deviceName}?',
      'This device will be signed out immediately and must log in again.',
    );
    if (ok != true) return;
    try {
      await _service.revokeSession(s.deviceId);
      _snack('${s.deviceName} signed out');
      await _load();
    } catch (_) {
      _snack('Failed to sign out device');
    }
  }

  Future<void> _revokeOthers() async {
    final ok = await _confirm(
      'Sign out all other devices?',
      'Every device except this one will be signed out immediately.',
    );
    if (ok != true) return;
    try {
      final n = await _service.revokeOtherSessions();
      _snack('Signed out $n other device${n == 1 ? '' : 's'}');
      await _load();
    } catch (_) {
      _snack('Failed to sign out other devices');
    }
  }

  Future<bool?> _confirm(String title, String body) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  IconData _icon(String platform) {
    switch (platform) {
      case 'ANDROID':
      case 'IOS':
        return Icons.smartphone;
      case 'WEB':
        return Icons.language;
      default:
        return Icons.computer;
    }
  }

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Active now';
    if (d.inHours < 1) return '${d.inMinutes} min ago';
    if (d.inDays < 1) return '${d.inHours} h ago';
    return '${d.inDays} d ago';
  }

  @override
  Widget build(BuildContext context) {
    final others = _sessions.where((s) => !s.isCurrent).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Active Devices')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text(_error!)),
                    ),
                  for (final s in _sessions)
                    Card(
                      child: ListTile(
                        leading: Icon(_icon(s.platform),
                            color: s.isCurrent ? Theme.of(context).primaryColor : null),
                        title: Text(s.deviceName + (s.isCurrent ? '  (This device)' : '')),
                        subtitle: Text(
                          [_ago(s.lastActiveAt), if (s.ip.isNotEmpty) s.ip].join(' · '),
                        ),
                        trailing: s.isCurrent
                            ? null
                            : IconButton(
                                tooltip: 'Sign out this device',
                                icon: const Icon(Icons.logout, color: Colors.red),
                                onPressed: () => _revoke(s),
                              ),
                      ),
                    ),
                  if (_sessions.isEmpty && _error == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('No active devices')),
                    ),
                  if (others > 0) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      onPressed: _revokeOthers,
                      icon: const Icon(Icons.devices_other),
                      label: const Text('Sign out all other devices'),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}
