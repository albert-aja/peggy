import 'package:flutter/material.dart';
import 'package:peggy/data/models/bank_notification_captured.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/bank_notification_listener_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/step_up_auth_service.dart';

class BankNotificationListenerScreen extends StatefulWidget {
  const BankNotificationListenerScreen({super.key});

  @override
  State<BankNotificationListenerScreen> createState() =>
      _BankNotificationListenerScreenState();
}

class _BankNotificationListenerScreenState
    extends State<BankNotificationListenerScreen> {
  final BankNotificationListenerService _service = BankNotificationListenerService();
  final PocketService _pocketService = PocketService();

  bool _isOsPermissionGranted = false;
  bool _isCheckingPermission = false;
  String _selectedPresetApp = 'com.bca';
  final TextEditingController _customTitleController = TextEditingController();
  final TextEditingController _customBodyController = TextEditingController();

  static const Map<String, Map<String, String>> _samplePresets = {
    'com.bca': {
      'title': 'BCA Mobile: Transaksi Berhasil',
      'body': 'Transaksi Rp 75.000 ke KOPI KENANGAN berhasil. Sisa saldo rekening Anda Rp 8.425.000.',
    },
    'com.bankmandiri.livin': {
      'title': 'Livin\' by Mandiri',
      'body': 'Debit Rekening Rp 120.000 untuk Pembayaran QRIS di STARBUCKS Berhasil.',
    },
    'id.co.bri.brimo': {
      'title': 'BRImo Notification',
      'body': 'Transaksi QRIS BRImo Rp 35.000 di ALFAMART Berhasil pada 23/10/2026.',
    },
    'com.gojek.app': {
      'title': 'GoPay: Pembayaran Sukses',
      'body': 'Kamu berhasil bayar Rp 28.000 ke Gofood Mart via GoPay.',
    },
    'ovo.id': {
      'title': 'OVO Payment',
      'body': 'Pembayaran Rp 42.000 di HOKBEN berhasil. OVO Points kamu bertambah 420.',
    },
    'id.dana': {
      'title': 'DANA Indonesia',
      'body': 'Pembayaran sebesar Rp 60.000 di KELONTONG MAJU berhasil menggunakan Saldo DANA.',
    },
  };

  @override
  void initState() {
    super.initState();
    _checkOsPermission();
    _loadPreset('com.bca');
  }

  @override
  void dispose() {
    _customTitleController.dispose();
    _customBodyController.dispose();
    super.dispose();
  }

  Future<void> _checkOsPermission() async {
    setState(() => _isCheckingPermission = true);
    final granted = await _service.isListenerPermissionGranted();
    if (mounted) {
      setState(() {
        _isOsPermissionGranted = granted;
        _isCheckingPermission = false;
      });
    }
  }

  void _loadPreset(String pkg) {
    _selectedPresetApp = pkg;
    final preset = _samplePresets[pkg];
    if (preset != null) {
      _customTitleController.text = preset['title'] ?? '';
      _customBodyController.text = preset['body'] ?? '';
    }
  }

  Future<void> _handleToggleOptIn(bool value) async {
    final current = _service.preferencesNotifier.value;
    final updated = current.copyWith(isEnabled: value);
    await _service.updatePreferences(updated);

    if (value && !_isOsPermissionGranted) {
      _showPermissionGuidanceDialog();
    }
  }

  void _showPermissionGuidanceDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.security, color: Color(0xFF10B981)),
            SizedBox(width: 8),
            Text('Android Notification Access'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Peggy strictly reads incoming notifications from banking & e-wallet apps on your phone to give you 1-tap auto-logging.',
              style: TextStyle(fontSize: 13),
            ),
            SizedBox(height: 12),
            Text('🔒 Privacy Guarantee:'),
            Text('• Stored 100% on-device (no cloud notification sync).'),
            Text('• Ignores personal chats, SMS, and other apps.'),
            Text('• Opt-in can be disabled anytime.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Later'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF047857),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _service.requestListenerPermission();
            },
            icon: const Icon(Icons.settings, size: 16),
            label: const Text('Open Android Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _simulatePushNotification() async {
    final title = _customTitleController.text.trim();
    final body = _customBodyController.text.trim();

    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide notification title and body')),
      );
      return;
    }

    final captured = await _service.processIncomingNotification(
      packageName: _selectedPresetApp,
      title: title,
      body: body,
      timestamp: DateTime.now(),
    );

    if (!mounted) return;

    if (captured == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification ignored: Service disabled or no amount found.'),
          backgroundColor: Colors.orange,
        ),
      );
    } else if (captured.status == CapturedNotificationStatus.duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Caught duplicate: ${captured.formattedAmount} was already logged.'),
          backgroundColor: Colors.amber[800],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.bolt, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Captured ${captured.formattedAmount} from ${captured.appName}!'),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _logCapturedItem(CapturedBankNotification notification) async {
    // Biometric Step-Up check for high-value bank notifications
    if (StepUpAuthService().isStepUpRequiredForAmount(notification.amount)) {
      final authorized = await StepUpAuthService().promptStepUpAuthentication(
        context: context,
        amount: notification.amount,
        actionDescription: 'Log Bank Alert: ${notification.merchantOrParty}',
      );
      if (!authorized) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Logging high-value bank transaction requires step-up authorization.'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        return;
      }
    }

    try {
      await _service.logTransaction(notification);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text('Logged ${notification.formattedAmount} to Peggy ledger!'),
              ],
            ),
            backgroundColor: const Color(0xFF047857),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to log: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bank Notification Listener'),
        actions: [
          IconButton(
            tooltip: 'Refresh Permission Status',
            icon: _isCheckingPermission
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.refresh),
            onPressed: _checkOsPermission,
          ),
        ],
      ),
      body: ValueListenableBuilder<BankListenerPreferences>(
        valueListenable: _service.preferencesNotifier,
        builder: (context, prefs, _) {
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: [
              // Hero Banner with Master Switch
              _buildHeroCard(prefs),
              const SizedBox(height: 16),

              // OS Permission Status Banner
              _buildPermissionBanner(),
              const SizedBox(height: 20),

              // Mode of Operation (1-Tap Review vs Instant Auto-Log)
              _buildModeSelectionCard(prefs),
              const SizedBox(height: 20),

              // Interactive Notification Simulator / Test Bench
              _buildSimulatorCard(),
              const SizedBox(height: 24),

              // Pending Captured Notifications Feed
              _buildCapturedFeedHeader(),
              const SizedBox(height: 8),
              _buildCapturedFeed(),
              const SizedBox(height: 24),

              // Monitored Apps Toggles
              _buildMonitoredAppsCard(prefs),
              const SizedBox(height: 24),

              // Smart Deduplication & Category Preferences
              _buildSmartRulesCard(prefs),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroCard(BankListenerPreferences prefs) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF38BDF8).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.notifications_active, color: Color(0xFF38BDF8), size: 24),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'P4 — Bank Push Listener',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Opt-in listener for Indonesian m-banking & e-wallets',
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                    ),
                  ],
                ),
              ),
              Switch(
                value: prefs.isEnabled,
                activeColor: const Color(0xFF10B981),
                onChanged: _handleToggleOptIn,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.25),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  prefs.isEnabled ? Icons.check_circle : Icons.pause_circle_outline,
                  color: prefs.isEnabled ? const Color(0xFF10B981) : Colors.grey,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  prefs.isEnabled
                      ? 'Listening for incoming bank transactions'
                      : 'Listener paused • Toggle switch to enable',
                  style: TextStyle(
                    color: prefs.isEnabled ? const Color(0xFFA7F3D0) : Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _isOsPermissionGranted
            ? const Color(0xFF064E3B).withOpacity(0.5)
            : const Color(0xFF7F1D1D).withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isOsPermissionGranted ? const Color(0xFF10B981) : const Color(0xFFEF4444),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            _isOsPermissionGranted ? Icons.verified_user : Icons.warning_amber_rounded,
            color: _isOsPermissionGranted ? const Color(0xFF10B981) : const Color(0xFFF87171),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isOsPermissionGranted
                      ? 'Android Notification Access: Active'
                      : 'Notification Access Disabled',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  _isOsPermissionGranted
                      ? 'Peggy has OS permission to catch bank alerts'
                      : 'Grant permission in Android Settings to intercept push alerts',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          if (!_isOsPermissionGranted)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => _service.requestListenerPermission(),
              child: const Text('Enable', style: TextStyle(fontSize: 11)),
            ),
        ],
      ),
    );
  }

  Widget _buildModeSelectionCard(BankListenerPreferences prefs) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Auto-Logging Behavior',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 10),
            RadioListTile<AutoLogMode>(
              contentPadding: EdgeInsets.zero,
              title: const Text('1-Tap Review Queue (Recommended)'),
              subtitle: const Text(
                'Catches transactions into a pending list with a 1-tap "Auto-Log" confirmation button to avoid mislogs.',
                style: TextStyle(fontSize: 12),
              ),
              value: AutoLogMode.oneTapReview,
              groupValue: prefs.autoLogMode,
              activeColor: const Color(0xFF10B981),
              onChanged: (val) {
                if (val != null) {
                  _service.updatePreferences(prefs.copyWith(autoLogMode: val));
                }
              },
            ),
            const Divider(height: 16),
            RadioListTile<AutoLogMode>(
              contentPadding: EdgeInsets.zero,
              title: const Text('Instant Silent Auto-Log'),
              subtitle: const Text(
                'Automatically posts detected expenses straight into your Peggy ledger in real time without waiting for a tap.',
                style: TextStyle(fontSize: 12),
              ),
              value: AutoLogMode.instantSilentAutoLog,
              groupValue: prefs.autoLogMode,
              activeColor: const Color(0xFF10B981),
              onChanged: (val) {
                if (val != null) {
                  _service.updatePreferences(prefs.copyWith(autoLogMode: val));
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimulatorCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.science_outlined, color: Color(0xFF38BDF8)),
                SizedBox(width: 8),
                Text(
                  'Bank Notification Test Bench & Simulator',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Test how Peggy parses Indonesian bank push notifications without waiting for real transactions:',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),

            // Preset App selector chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _samplePresets.keys.map((pkg) {
                  final app = MonitoredBankApp.findByPackage(pkg);
                  final isSelected = _selectedPresetApp == pkg;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(app?.displayName ?? pkg, style: const TextStyle(fontSize: 12)),
                      selected: isSelected,
                      selectedColor: const Color(0xFF047857),
                      onSelected: (_) => _loadPreset(pkg),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            // Notification Title input
            TextField(
              controller: _customTitleController,
              decoration: InputDecoration(
                labelText: 'Simulated Notification Title',
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 10),

            // Notification Body input
            TextField(
              controller: _customBodyController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Simulated Notification Body Text',
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF047857),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _simulatePushNotification,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Simulate Incoming Push Alert'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCapturedFeedHeader() {
    return Row(
      children: [
        const Icon(Icons.inbox, color: Color(0xFF10B981), size: 20),
        const SizedBox(width: 8),
        const Text(
          'Captured Notifications Feed',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const Spacer(),
        TextButton(
          onPressed: () => _service.clearHistory(),
          child: const Text('Clear All', style: TextStyle(fontSize: 12, color: Colors.grey)),
        ),
      ],
    );
  }

  Widget _buildCapturedFeed() {
    return ValueListenableBuilder<List<CapturedBankNotification>>(
      valueListenable: _service.notificationsNotifier,
      builder: (context, list, _) {
        if (list.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                Icon(Icons.mark_chat_read_outlined, size: 36, color: Colors.grey),
                SizedBox(height: 8),
                Text(
                  'No bank notifications captured yet',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                ),
                SizedBox(height: 4),
                Text(
                  'Use the simulator above to test 1-tap auto-logging!',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (ctx, idx) => _buildNotificationCard(list[idx]),
        );
      },
    );
  }

  Widget _buildNotificationCard(CapturedBankNotification item) {
    final app = MonitoredBankApp.findByPackage(item.packageName);
    final pocket = item.targetPocketId != null
        ? _pocketService.getPocketById(item.targetPocketId.toString())
        : null;

    final isExpense = item.type == TransactionType.expense;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: App Badge, relative time & status
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Color(app?.primaryColorHex ?? 0xFF10B981).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    item.appName,
                    style: TextStyle(
                      color: Color(app?.primaryColorHex ?? 0xFF10B981),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  item.relativeTime,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const Spacer(),
                _buildStatusPill(item.status),
              ],
            ),
            const SizedBox(height: 10),

            // Main Info: Amount & Counterparty
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.formattedAmount,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isExpense ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.merchantOrBeneficiary,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item.category,
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ),
                    if (pocket != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Pocket: ${pocket.name}',
                        style: const TextStyle(fontSize: 10, color: Color(0xFF38BDF8)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Raw notification body snippet
            Text(
              item.rawBody,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 12),

            // Action Buttons
            if (item.status == CapturedNotificationStatus.pending) ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _logCapturedItem(item),
                      icon: const Icon(Icons.flash_on, size: 16),
                      label: const Text('1-Tap Auto-Log', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _service.dismissNotification(item.id),
                    child: const Text('Dismiss', style: TextStyle(color: Colors.grey)),
                  ),
                ],
              ),
            ] else if (item.status == CapturedNotificationStatus.logged) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF064E3B).withOpacity(0.3),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Color(0xFF10B981), size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'Logged to ledger (${item.loggedTransactionId?.substring(0, 8) ?? ""})',
                      style: const TextStyle(color: Color(0xFFA7F3D0), fontSize: 11),
                    ),
                  ],
                ),
              ),
            ] else if (item.status == CapturedNotificationStatus.duplicate) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.copy, color: Colors.amber, size: 14),
                    SizedBox(width: 6),
                    Text(
                      'Ignored: Duplicate transaction already in ledger',
                      style: TextStyle(color: Colors.amber, fontSize: 11),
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

  Widget _buildStatusPill(CapturedNotificationStatus status) {
    Color bg;
    Color fg;
    String text;

    switch (status) {
      case CapturedNotificationStatus.pending:
        bg = Colors.blue.withOpacity(0.15);
        fg = Colors.blue;
        text = 'Pending';
        break;
      case CapturedNotificationStatus.logged:
        bg = Colors.green.withOpacity(0.15);
        fg = Colors.green;
        text = 'Logged';
        break;
      case CapturedNotificationStatus.dismissed:
        bg = Colors.grey.withOpacity(0.15);
        fg = Colors.grey;
        text = 'Dismissed';
        break;
      case CapturedNotificationStatus.duplicate:
        bg = Colors.amber.withOpacity(0.15);
        fg = Colors.amber;
        text = 'Duplicate';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildMonitoredAppsCard(BankListenerPreferences prefs) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Monitored Banking & E-Wallet Applications',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 6),
            const Text(
              'Select which applications Peggy is permitted to listen to for push alerts:',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            ...MonitoredBankApp.supportedApps.map((app) {
              final isChecked = prefs.monitoredPackages[app.packageName] ?? true;
              return SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                secondary: CircleAvatar(
                  radius: 12,
                  backgroundColor: Color(app.primaryColorHex).withOpacity(0.2),
                  child: Text(
                    app.institutionCode.substring(0, 1),
                    style: TextStyle(
                      color: Color(app.primaryColorHex),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(app.displayName, style: const TextStyle(fontSize: 13)),
                value: isChecked,
                activeColor: const Color(0xFF10B981),
                onChanged: (val) {
                  final updated = Map<String, bool>.from(prefs.monitoredPackages);
                  updated[app.packageName] = val;
                  _service.updatePreferences(prefs.copyWith(monitoredPackages: updated));
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSmartRulesCard(BankListenerPreferences prefs) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Smart Deduplication & Heuristics',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 14),

            // Deduplication Window
            Text(
              'Deduplication Window: ${prefs.deduplicationWindowMinutes} minutes',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const Text(
              'Prevents duplicate logging if a transaction with matching amount was recorded within this timeframe (e.g. from QRIS scan)',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            Slider(
              value: prefs.deduplicationWindowMinutes.toDouble(),
              min: 1,
              max: 30,
              divisions: 29,
              activeColor: const Color(0xFF10B981),
              onChanged: (val) {
                _service.updatePreferences(
                  prefs.copyWith(deduplicationWindowMinutes: val.toInt()),
                );
              },
            ),
            const Divider(height: 20),

            // Category Auto-tagging
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Heuristic Category Auto-Tagging'),
              subtitle: const Text(
                'Automatically tags categories based on merchant name keywords (e.g. "Starbucks" -> Food & Drink, "PLN" -> Bills)',
                style: TextStyle(fontSize: 12),
              ),
              value: prefs.autoTagCategory,
              activeColor: const Color(0xFF10B981),
              onChanged: (val) {
                _service.updatePreferences(prefs.copyWith(autoTagCategory: val));
              },
            ),
          ],
        ),
      ),
    );
  }
}
