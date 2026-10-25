import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/bank_notification_captured.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

/// Service responsible for intercepting, deduplicating, and 1-tap auto-logging
/// incoming m-banking and e-wallet push notifications into the Peggy financial ledger.
class BankNotificationListenerService {
  static final BankNotificationListenerService _instance =
      BankNotificationListenerService._internal();
  factory BankNotificationListenerService() => _instance;

  BankNotificationListenerService._internal({
    PocketService? pocketService,
    TransactionService? transactionService,
    MethodChannel? channel,
  })  : _pocketService = pocketService ?? PocketService(),
        _transactionService = transactionService ?? TransactionService(),
        _channel = channel ?? const MethodChannel('com.example.peggy/bank_listener');

  @visibleForTesting
  BankNotificationListenerService.withDependencies({
    required PocketService pocketService,
    required TransactionService transactionService,
    required MethodChannel channel,
  })  : _pocketService = pocketService,
        _transactionService = transactionService,
        _channel = channel;

  final PocketService _pocketService;
  final TransactionService _transactionService;
  final MethodChannel _channel;

  static const String keyPrefs = 'bank_listener_preferences_v1';
  static const String keyCapturedList = 'captured_bank_notifications_v1';

  final ValueNotifier<BankListenerPreferences> preferencesNotifier =
      ValueNotifier<BankListenerPreferences>(const BankListenerPreferences());

  final ValueNotifier<List<CapturedBankNotification>> notificationsNotifier =
      ValueNotifier<List<CapturedBankNotification>>([]);

  final StreamController<CapturedBankNotification> _onNotificationCapturedController =
      StreamController<CapturedBankNotification>.broadcast();
  Stream<CapturedBankNotification> get onNotificationCaptured =>
      _onNotificationCapturedController.stream;

  bool _isInitialized = false;

  /// Initialize service, load stored settings and restore pending items
  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load preferences
      final rawPrefs = prefs.getString(keyPrefs);
      if (rawPrefs != null && rawPrefs.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawPrefs) as Map<String, dynamic>;
          preferencesNotifier.value = BankListenerPreferences.fromJson(decoded);
        } catch (_) {}
      }

      // Load cached captured notifications
      final rawList = prefs.getString(keyCapturedList);
      if (rawList != null && rawList.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawList) as List<dynamic>;
          notificationsNotifier.value = decoded
              .map((e) => CapturedBankNotification.fromJson(e as Map<String, dynamic>))
              .toList();
        } catch (_) {}
      }

      // Read buffer from native Android service if any arrived while app was closed
      await _pullNativeBuffer();

      _isInitialized = true;
    } catch (e) {
      debugPrint('BankNotificationListenerService init error: $e');
    }
  }

  /// Check if Android Notification Access permission is currently granted
  Future<bool> isListenerPermissionGranted() async {
    try {
      final isGranted = await _channel.invokeMethod<bool>('isNotificationListenerEnabled');
      return isGranted ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Direct user to Android OS Settings -> Notification Access
  Future<void> requestListenerPermission() async {
    try {
      await _channel.invokeMethod('openNotificationListenerSettings');
    } catch (e) {
      debugPrint('Failed to open notification settings: $e');
    }
  }

  /// Save preferences update
  Future<void> updatePreferences(BankListenerPreferences newPreferences) async {
    preferencesNotifier.value = newPreferences;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(keyPrefs, jsonEncode(newPreferences.toJson()));
    } catch (_) {}
  }

  /// Process incoming notification from Android service or interactive test simulator
  Future<CapturedBankNotification?> processIncomingNotification({
    required String packageName,
    required String title,
    required String body,
    DateTime? timestamp,
  }) async {
    final prefs = preferencesNotifier.value;
    if (!prefs.isEnabled) return null;

    // Check package filter
    final isMonitored = prefs.monitoredPackages[packageName] ?? true;
    if (!isMonitored) return null;

    final parsed = BankNotificationParser.parse(
      packageName: packageName,
      title: title,
      body: body,
      timestamp: timestamp,
    );
    if (parsed == null) return null;

    if (parsed.amount < prefs.minAmountThreshold) return null;

    final notifTime = timestamp ?? DateTime.now();

    // 1. Deduplication check: verify if an identical transaction was recently logged
    final isDuplicate = _checkForDuplicate(parsed.amount, parsed.type, notifTime, prefs.deduplicationWindowMinutes);

    // 2. Intelligent Pocket matching based on institution code or name
    final matchedPocketId = _findMatchingPocketId(parsed.institutionCode, parsed.appName);

    final notification = parsed.copyWith(
      targetPocketId: matchedPocketId,
      status: isDuplicate ? CapturedNotificationStatus.duplicate : CapturedNotificationStatus.pending,
    );

    // 3. Add to notifications state
    final currentList = List<CapturedBankNotification>.from(notificationsNotifier.value);
    currentList.insert(0, notification);
    notificationsNotifier.value = currentList;
    await _persistNotifications();

    _onNotificationCapturedController.add(notification);

    // 4. If instant auto-log mode is enabled and not a duplicate, automatically log to ledger
    if (prefs.autoLogMode == AutoLogMode.instantSilentAutoLog && !isDuplicate) {
      await logTransaction(notification);
    }

    return notification;
  }

  /// Checks if a transaction with the same amount and direction was already logged within window
  bool _checkForDuplicate(double amount, TransactionType type, DateTime notifTime, int windowMinutes) {
    final existingTransactions = _transactionService.getAllTransactions();
    final windowDuration = Duration(minutes: windowMinutes);

    for (final tx in existingTransactions) {
      if (tx.type == type && (tx.amount - amount).abs() < 0.01) {
        final diff = notifTime.difference(tx.date).abs();
        if (diff <= windowDuration) {
          return true; // Duplicate detected
        }
      }
    }
    return false;
  }

  /// Automatically matches notification's institution with user's configured Pockets
  int? _findMatchingPocketId(String institutionCode, String appName) {
    final pockets = _pocketService.getAll();
    if (pockets.isEmpty) return null;

    final codeLower = institutionCode.toLowerCase();
    final nameLower = appName.toLowerCase();

    for (final pocket in pockets) {
      final pocketName = pocket.name.toLowerCase();
      final instId = (pocket.institutionId ?? '').toLowerCase();

      if (instId.contains(codeLower) || pocketName.contains(codeLower)) {
        return int.tryParse(pocket.id);
      }
      if (pocketName.contains(nameLower)) {
        return int.tryParse(pocket.id);
      }
    }

    // Default to first active pocket if no exact match found
    return int.tryParse(pockets.first.id);
  }

  /// 1-Tap Auto-Log: Converts captured push notification into a verified Transaction in the ledger
  Future<String> logTransaction(
    CapturedBankNotification notification, {
    int? pocketId,
    String? category,
  }) async {
    final effectivePocketId = pocketId ?? notification.targetPocketId;
    final effectiveCategory = category ?? notification.category;

    final transaction = Transaction(
      id: '', // Generated by TransactionService
      title: notification.merchantOrBeneficiary,
      amount: notification.amount,
      type: notification.type,
      category: effectiveCategory,
      date: notification.timestamp,
      pocketId: effectivePocketId,
      description: 'Auto-logged from ${notification.appName} notification',
    );

    final txId = await _transactionService.addTransaction(
      transaction,
      reason: '1-Tap Auto-Logged from ${notification.appName} push notification',
    );

    // Update captured notification status to logged
    final currentList = List<CapturedBankNotification>.from(notificationsNotifier.value);
    final idx = currentList.indexWhere((n) => n.id == notification.id);
    if (idx >= 0) {
      currentList[idx] = currentList[idx].copyWith(
        status: CapturedNotificationStatus.logged,
        loggedTransactionId: txId,
        targetPocketId: effectivePocketId,
        category: effectiveCategory,
      );
      notificationsNotifier.value = currentList;
      await _persistNotifications();
    }

    return txId;
  }

  /// Dismiss notification from pending review queue
  Future<void> dismissNotification(String id) async {
    final currentList = List<CapturedBankNotification>.from(notificationsNotifier.value);
    final idx = currentList.indexWhere((n) => n.id == id);
    if (idx >= 0) {
      currentList[idx] = currentList[idx].copyWith(
        status: CapturedNotificationStatus.dismissed,
      );
      notificationsNotifier.value = currentList;
      await _persistNotifications();
    }
  }

  /// Delete notification entirely from history
  Future<void> deleteNotification(String id) async {
    final currentList = List<CapturedBankNotification>.from(notificationsNotifier.value);
    currentList.removeWhere((n) => n.id == id);
    notificationsNotifier.value = currentList;
    await _persistNotifications();
  }

  /// Clear all notifications history
  Future<void> clearHistory() async {
    notificationsNotifier.value = [];
    await _persistNotifications();
  }

  /// Pull any notifications captured while Flutter engine was detached
  Future<void> _pullNativeBuffer() async {
    try {
      final rawJson = await _channel.invokeMethod<String>('getBufferedNotifications');
      if (rawJson != null && rawJson.isNotEmpty) {
        final decoded = jsonDecode(rawJson) as List<dynamic>;
        for (final item in decoded) {
          final map = item as Map<String, dynamic>;
          await processIncomingNotification(
            packageName: map['package'] as String? ?? '',
            title: map['title'] as String? ?? '',
            body: map['body'] as String? ?? '',
            timestamp: map['timestamp'] != null
                ? DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int)
                : null,
          );
        }
        await _channel.invokeMethod('clearNotificationBuffer');
      }
    } catch (_) {}
  }

  Future<void> _persistNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = notificationsNotifier.value.map((e) => e.toJson()).toList();
      await prefs.setString(keyCapturedList, jsonEncode(jsonList));
    } catch (_) {}
  }

  /// Count of notifications awaiting user 1-tap confirmation
  int get pendingCount => notificationsNotifier.value
      .where((n) => n.status == CapturedNotificationStatus.pending)
      .length;
}
