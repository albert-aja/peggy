import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/home_widget_snapshot.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

/// Service responsible for managing, calculating, and syncing glanceable
/// financial snapshots to native Android AppWidgets and iOS WidgetKit extensions.
class HomeWidgetService {
  static final HomeWidgetService _instance = HomeWidgetService._internal();
  factory HomeWidgetService() => _instance;

  HomeWidgetService._internal({
    PocketService? pocketService,
    TransactionService? transactionService,
    MethodChannel? channel,
  })  : _pocketService = pocketService ?? PocketService(),
        _transactionService = transactionService ?? TransactionService(),
        _channel = channel ?? const MethodChannel('com.example.peggy/home_widget');

  @visibleForTesting
  HomeWidgetService.withDependencies({
    required PocketService pocketService,
    required TransactionService transactionService,
    required MethodChannel channel,
  })  : _pocketService = pocketService,
        _transactionService = transactionService,
        _channel = channel;

  final PocketService _pocketService;
  final TransactionService _transactionService;
  final MethodChannel _channel;

  // SharedPreferences keys aligned with Android/iOS native widget bridge
  static const String keyTotalBalance = 'flutter.widget_total_balance';
  static const String keyRawBalance = 'flutter.widget_raw_balance';
  static const String keyCurrency = 'flutter.widget_currency';
  static const String keyPrivacyMasked = 'flutter.widget_privacy_masked';
  static const String keyTodayExpense = 'flutter.widget_today_expense';
  static const String keySafeToSpend = 'flutter.widget_safe_to_spend';
  static const String keyMonthlyExpense = 'flutter.widget_monthly_expense';
  static const String keyPrimaryPocket = 'flutter.widget_primary_pocket';
  static const String keyLastUpdated = 'flutter.widget_last_updated';
  static const String keySnapshotJson = 'flutter.widget_snapshot_json';
  static const String keyConfigJson = 'flutter.widget_config_json';

  final ValueNotifier<HomeWidgetSnapshot?> snapshotNotifier =
      ValueNotifier<HomeWidgetSnapshot?>(null);

  final ValueNotifier<HomeWidgetConfiguration> configNotifier =
      ValueNotifier<HomeWidgetConfiguration>(const HomeWidgetConfiguration());

  final StreamController<HomeWidgetSnapshot> _streamController =
      StreamController<HomeWidgetSnapshot>.broadcast();
  Stream<HomeWidgetSnapshot> get onSnapshotSynced => _streamController.stream;

  bool _isInitialized = false;

  /// Initialize and load cached widget state & preferences
  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load config if available
      final rawConfig = prefs.getString(keyConfigJson);
      if (rawConfig != null && rawConfig.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawConfig) as Map<String, dynamic>;
          configNotifier.value = HomeWidgetConfiguration.fromJson(decoded);
        } catch (_) {}
      }

      // Load cached snapshot if available
      final rawSnapshot = prefs.getString(keySnapshotJson);
      if (rawSnapshot != null && rawSnapshot.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawSnapshot) as Map<String, dynamic>;
          snapshotNotifier.value = HomeWidgetSnapshot.fromJson(decoded);
        } catch (_) {}
      }

      _isInitialized = true;
      // Auto-compute fresh snapshot on startup
      await syncWidget();
    } catch (e) {
      debugPrint('HomeWidgetService init error: $e');
    }
  }

  /// Format currency values for Indonesian Rupiah (or generic ISO currency)
  String formatCurrency(double amount, {String currency = 'IDR'}) {
    if (currency.toUpperCase() == 'IDR') {
      final formatter = NumberFormat.currency(
        locale: 'id_ID',
        symbol: 'Rp ',
        decimalDigits: 0,
      );
      return formatter.format(amount).replaceAll(',00', '');
    } else {
      final formatter = NumberFormat.simpleCurrency(name: currency);
      return formatter.format(amount);
    }
  }

  /// Calculates a fresh [HomeWidgetSnapshot] based on current local pockets and transactions
  Future<HomeWidgetSnapshot> computeSnapshot({bool? forcePrivacyMask}) async {
    final config = configNotifier.value;
    final allPockets = _pocketService.getAll();

    double totalBalance = 0.0;
    String currencyCode = 'IDR';
    String pocketDisplayName = 'All Pockets';

    if (config.pocketFilterId != null && config.pocketFilterId!.isNotEmpty) {
      final filteredPocket = _pocketService.getPocketById(config.pocketFilterId!);
      if (filteredPocket != null) {
        totalBalance = filteredPocket.balance;
        currencyCode = filteredPocket.currency;
        pocketDisplayName = filteredPocket.name;
      } else {
        totalBalance = _pocketService.getTotalBalance();
      }
    } else {
      totalBalance = _pocketService.getTotalBalance();
      if (allPockets.isNotEmpty) {
        currencyCode = allPockets.first.currency;
      }
    }

    // Transactions calculation
    final now = DateTime.now();
    final allTransactions = _transactionService.getAllTransactions();

    double todayExpense = 0.0;
    double monthlyExpense = 0.0;

    for (final tx in allTransactions) {
      if (tx.type == TransactionType.expense) {
        final txDate = tx.date;
        if (txDate.year == now.year && txDate.month == now.month) {
          monthlyExpense += tx.amount;
          if (txDate.day == now.day) {
            todayExpense += tx.amount;
          }
        }
      }
    }

    // Estimate safe-to-spend: Remaining balance after today's expense buffer
    // or standard 60% of total liquid balance
    final double safeToSpend = (totalBalance * 0.60).clamp(0.0, totalBalance);

    final bool isMasked = forcePrivacyMask ??
        (snapshotNotifier.value?.isPrivacyMasked ?? config.isPrivacyMaskDefault);

    final snapshot = HomeWidgetSnapshot(
      totalBalance: totalBalance,
      formattedBalance: formatCurrency(totalBalance, currency: currencyCode),
      currencyCode: currencyCode,
      safeToSpend: safeToSpend,
      formattedSafeToSpend: formatCurrency(safeToSpend, currency: currencyCode),
      todayExpense: todayExpense,
      formattedTodayExpense: formatCurrency(todayExpense, currency: currencyCode),
      monthlyExpense: monthlyExpense,
      formattedMonthlyExpense: formatCurrency(monthlyExpense, currency: currencyCode),
      pocketCount: allPockets.isEmpty ? 1 : allPockets.length,
      primaryPocketName: pocketDisplayName,
      isPrivacyMasked: isMasked,
      lastUpdated: DateTime.now(),
      actions: WidgetQuickAction.defaultActions,
    );

    return snapshot;
  }

  /// Computes snapshot, saves to SharedPreferences, and triggers OS widget redraw
  Future<HomeWidgetSnapshot> syncWidget({bool? forcePrivacyMask}) async {
    final snapshot = await computeSnapshot(forcePrivacyMask: forcePrivacyMask);

    try {
      final prefs = await SharedPreferences.getInstance();

      // Write atomic native bridge keys
      await prefs.setString(keyTotalBalance, snapshot.formattedBalance);
      await prefs.setDouble(keyRawBalance, snapshot.totalBalance);
      await prefs.setString(keyCurrency, snapshot.currencyCode);
      await prefs.setBool(keyPrivacyMasked, snapshot.isPrivacyMasked);
      await prefs.setString(keyTodayExpense, snapshot.formattedTodayExpense);
      await prefs.setString(keySafeToSpend, snapshot.formattedSafeToSpend);
      await prefs.setString(keyMonthlyExpense, snapshot.formattedMonthlyExpense);
      await prefs.setString(keyPrimaryPocket, snapshot.primaryPocketName);
      await prefs.setString(keyLastUpdated, DateFormat('HH:mm').format(snapshot.lastUpdated));
      await prefs.setString(keySnapshotJson, jsonEncode(snapshot.toJson()));

      // Notify native OS widget host
      await _notifyNativeWidgetUpdated();
    } catch (e) {
      debugPrint('Failed to sync widget storage: $e');
    }

    snapshotNotifier.value = snapshot;
    _streamController.add(snapshot);
    return snapshot;
  }

  /// Toggle privacy mode on the home screen widget (mask vs reveal balance)
  Future<bool> togglePrivacyMask() async {
    final current = snapshotNotifier.value;
    final newMaskState = !(current?.isPrivacyMasked ?? false);
    await syncWidget(forcePrivacyMask: newMaskState);
    return newMaskState;
  }

  /// Update widget configuration preferences
  Future<void> saveConfiguration(HomeWidgetConfiguration config) async {
    configNotifier.value = config;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(keyConfigJson, jsonEncode(config.toJson()));
    } catch (_) {}
    await syncWidget();
  }

  /// Check if the host operating system supports pinning widgets directly to the launcher
  Future<bool> isWidgetPinningSupported() async {
    try {
      final supported = await _channel.invokeMethod<bool>('isWidgetPinned');
      return supported ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Request the OS launcher to pin the glanceable widget to the user's home screen
  Future<bool> requestPinWidget() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestPinWidget');
      return result ?? false;
    } catch (e) {
      debugPrint('Pin widget call failed: $e');
      return false;
    }
  }

  /// Inform native Android AppWidgetManager and iOS WidgetCenter to refresh RemoteViews
  Future<void> _notifyNativeWidgetUpdated() async {
    try {
      await _channel.invokeMethod('updateWidget');
    } on MissingPluginException {
      // In test or non-mobile environments, gracefully no-op
    } catch (e) {
      debugPrint('Native updateWidget invocation failed: $e');
    }
  }

  /// Provide a live preview snapshot for UI layout configuration
  HomeWidgetSnapshot getPreviewSnapshot({
    WidgetLayoutSize? size,
    WidgetThemeStyle? theme,
  }) {
    if (snapshotNotifier.value != null) {
      return snapshotNotifier.value!;
    }
    return HomeWidgetSnapshot.mock(
      isMasked: configNotifier.value.isPrivacyMaskDefault,
    );
  }
}
