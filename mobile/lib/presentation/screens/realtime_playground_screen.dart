import 'package:flutter/material.dart';
import 'package:peggy/data/models/realtime_models.dart';
import 'package:peggy/domain/services/realtime_service.dart';
import 'package:peggy/presentation/widgets/collaborator_presence_bar.dart';
import 'package:peggy/presentation/widgets/realtime_toast_overlay.dart';

/// Interactive Real-Time & WebSocket Playground for live verification of Point 14.
class RealtimePlaygroundScreen extends StatefulWidget {
  final RealtimeService? service;

  const RealtimePlaygroundScreen({super.key, this.service});

  @override
  State<RealtimePlaygroundScreen> createState() => _RealtimePlaygroundScreenState();
}

class _RealtimePlaygroundScreenState extends State<RealtimePlaygroundScreen> {
  late final RealtimeService _service;
  final String _activePocketId = '101';
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? RealtimeService();

    // Auto-seed user in playground pocket room
    _service.joinPocketRoom(
      _activePocketId,
      userId: '1',
      userName: 'You (Owner)',
      avatarUrl: null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RealtimeToastOverlay(
      service: _service,
      child: Scaffold(
        appBar: AppBar(
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('WebSocket Real-Time',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(
                'Live push notifications, toast alerts & presence',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            ValueListenableBuilder<RealtimeConnectionStatus>(
              valueListenable: _service.connectionStatus,
              builder: (context, status, _) {
                Color color;
                String label;
                switch (status) {
                  case RealtimeConnectionStatus.connected:
                    color = const Color(0xFF10B981);
                    label = 'Online';
                    break;
                  case RealtimeConnectionStatus.connecting:
                  case RealtimeConnectionStatus.reconnecting:
                    color = const Color(0xFFF59E0B);
                    label = 'Connecting';
                    break;
                  case RealtimeConnectionStatus.error:
                  case RealtimeConnectionStatus.disconnected:
                    color = Colors.grey;
                    label = 'Local / Ready';
                    break;
                }

                return Center(
                  child: Container(
                    margin: const EdgeInsets.only(right: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: color.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(radius: 4, backgroundColor: color),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: TextStyle(
                            color: color,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Hero Status Card
            _buildHeroStatusCard(isDark),
            const SizedBox(height: 16),

            // Live Presence Preview
            Text(
              'LIVE COLLABORATOR PRESENCE IN POCKET #$_activePocketId',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            CollaboratorPresenceBar(
              pocketId: _activePocketId,
              service: _service,
            ),
            const SizedBox(height: 20),

            // Section 1: Real-Time Push Toast Alerts
            Text(
              'PUSH NOTIFICATION & TOAST ALERT GENERATORS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            _buildToastSection(isDark),

            const SizedBox(height: 24),

            // Section 2: Collaborator Presence Controls
            Text(
              'COLLABORATOR PRESENCE & TYPING SIMULATOR',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            _buildPresenceControls(isDark),

            const SizedBox(height: 24),

            // Section 3: Connection & Telemetry
            Text(
              'WEBSOCKET CONNECTION & TELEMETRY',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            _buildConnectionSettings(isDark),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroStatusCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
              : [const Color(0xFFEFF6FF), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF2563EB).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.hub_rounded, color: Color(0xFF2563EB), size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Peggy Real-Time Gateway',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Sub-second push notifications, toasts, and multi-user presence',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMetricItem('Latency', '< 15 ms', Icons.speed_rounded),
              _buildMetricItem('Protocol', 'WebSocket / JSON', Icons.cable_rounded),
              _buildMetricItem('Channels', 'User & Pocket', Icons.tag_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF2563EB)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10)),
      ],
    );
  }

  Widget _buildToastSection(bool isDark) {
    return Column(
      children: [
        _buildActionTile(
          icon: Icons.account_balance_wallet_rounded,
          iconColor: const Color(0xFF10B981),
          title: 'Transaction Recorded Alert',
          subtitle: 'Simulate instant expense push e.g. "Rp 45,000 at Indomaret"',
          buttonLabel: 'Send Toast',
          onTap: () {
            _service.simulateIncomingToast(
              title: 'New Expense Recorded',
              content: 'Rp 45,000 paid at Indomaret Point via Pocket Cash',
              category: 'TRANSACTION',
              priority: 'NORMAL',
            );
          },
        ),
        const SizedBox(height: 8),
        _buildActionTile(
          icon: Icons.pie_chart_outline_rounded,
          iconColor: const Color(0xFFF59E0B),
          title: 'Budget Threshold Warning',
          subtitle: 'Simulate 85% category limit breach alert',
          buttonLabel: 'Send Toast',
          onTap: () {
            _service.simulateIncomingToast(
              title: 'Budget Alert (85% Reached)',
              content: 'Food & Dining has spent Rp 850,000 of Rp 1,000,000 limit',
              category: 'BUDGET',
              priority: 'HIGH',
            );
          },
        ),
        const SizedBox(height: 8),
        _buildActionTile(
          icon: Icons.flag_circle_rounded,
          iconColor: const Color(0xFF3B82F6),
          title: 'Savings Goal Milestone Toast',
          subtitle: 'Celebrate milestone unlocks (e.g. 50% Silver reached)',
          buttonLabel: 'Send Toast',
          onTap: () {
            _service.simulateIncomingToast(
              title: '🎉 Goal Milestone Unlocked!',
              content: 'Tokyo Summer Trip reached 50% Silver Milestone!',
              category: 'GOAL',
              priority: 'NORMAL',
            );
          },
        ),
        const SizedBox(height: 8),
        _buildActionTile(
          icon: Icons.shield_rounded,
          iconColor: const Color(0xFFEF4444),
          title: 'Security Alert Push',
          subtitle: 'Simulate high-risk anomalous activity alert',
          buttonLabel: 'Send Toast',
          onTap: () {
            _service.simulateIncomingToast(
              title: 'Security Notice: New Session',
              content: 'New sign-in detected on device Pixel 8 Pro in Jakarta',
              category: 'SECURITY',
              priority: 'HIGH',
            );
          },
        ),
      ],
    );
  }

  Widget _buildPresenceControls(bool isDark) {
    return Column(
      children: [
        _buildActionTile(
          icon: Icons.person_add_alt_1_rounded,
          iconColor: const Color(0xFF8B5CF6),
          title: 'Simulate Collaborator Join',
          subtitle: 'Add partner "Sarah" to current pocket room',
          buttonLabel: 'Join Sarah',
          onTap: () {
            _service.simulateCollaboratorJoin(
              userId: '2',
              userName: 'Sarah',
              pocketId: _activePocketId,
            );
          },
        ),
        const SizedBox(height: 8),
        _buildActionTile(
          icon: Icons.edit_note_rounded,
          iconColor: const Color(0xFF8B5CF6),
          title: 'Toggle Typing / Action State',
          subtitle: 'Simulate "Sarah is allocating Rp 250,000..."',
          buttonLabel: _isTyping ? 'Stop Typing' : 'Start Typing',
          onTap: () {
            setState(() => _isTyping = !_isTyping);
            _service.simulateCollaboratorTyping(
              userId: '2',
              isTyping: _isTyping,
              action: _isTyping ? 'is allocating funds...' : null,
            );
          },
        ),
        const SizedBox(height: 8),
        _buildActionTile(
          icon: Icons.person_remove_rounded,
          iconColor: Colors.grey,
          title: 'Simulate Collaborator Leave',
          subtitle: 'Remove partner "Sarah" from pocket room',
          buttonLabel: 'Remove',
          onTap: () {
            _service.simulateCollaboratorLeave('2');
            setState(() => _isTyping = false);
          },
        ),
      ],
    );
  }

  Widget _buildConnectionSettings(bool isDark) {
    return Card(
      elevation: 0,
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.settings_input_antenna_rounded, size: 20),
                const SizedBox(width: 10),
                const Text('Gateway Endpoint', style: TextStyle(fontWeight: FontWeight.bold)),
                const Spacer(),
                Text(
                  'ws://localhost:8080/ws',
                  style: TextStyle(
                    fontSize: 12,
                    fontFamily: 'monospace',
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.sync, size: 16),
                    label: const Text('Connect / Reconnect'),
                    onPressed: () => _service.connect(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.power_settings_new_rounded, size: 16),
                    label: const Text('Disconnect'),
                    onPressed: () => _service.disconnect(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(60, 32),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: onTap,
            child: Text(buttonLabel, style: const TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }
}
