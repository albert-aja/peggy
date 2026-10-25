import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:peggy/core/services/offline_sync_service.dart';

/// Callback signatures for background connectivity & sync events
typedef OnReconnectedCallback = void Function();
typedef OnSyncCompletedCallback = void Function(int syncedCount, int conflictCount);
typedef OnConnectivityStateChangedCallback = void Function(bool isOnline, ConnectivityResult primary);

/// Background Connectivity Listener for Peggy Money Management App
///
/// Automatically monitors network connection changes using `connectivity_plus`.
/// When network reconnection is detected after an offline period, it triggers
/// a non-blocking background synchronization of local outbox mutations to the backend.
class BackgroundConnectivityListener with WidgetsBindingObserver {
  static final BackgroundConnectivityListener _instance =
      BackgroundConnectivityListener._internal();

  /// Default singleton instance
  factory BackgroundConnectivityListener() => _instance;

  final Connectivity _connectivity;
  final OfflineSyncService _syncService;
  final Duration _debounceDuration;
  final bool _registerLifecycleObserver;

  final Stream<List<ConnectivityResult>>? _customStream;
  final Future<List<ConnectivityResult>> Function()? _customChecker;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _debounceTimer;

  bool _initialized = false;
  bool _wasOffline = false;

  /// Observable connection and sync state
  final ValueNotifier<bool> isConnected = ValueNotifier<bool>(true);
  final ValueNotifier<ConnectivityResult> primaryInterface =
      ValueNotifier<ConnectivityResult>(ConnectivityResult.none);
  final ValueNotifier<bool> isSyncing = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isAutoSyncing = ValueNotifier<bool>(false);
  final ValueNotifier<DateTime?> lastReconnectedAt = ValueNotifier<DateTime?>(null);
  final ValueNotifier<DateTime?> lastSyncCompletedAt = ValueNotifier<DateTime?>(null);
  final ValueNotifier<int> totalAutoSyncCount = ValueNotifier<int>(0);

  final List<OnReconnectedCallback> _onReconnectedCallbacks = [];
  final List<OnSyncCompletedCallback> _onSyncCompletedCallbacks = [];
  final List<OnConnectivityStateChangedCallback> _stateChangedCallbacks = [];

  BackgroundConnectivityListener._internal()
      : _connectivity = Connectivity(),
        _syncService = OfflineSyncService(),
        _debounceDuration = const Duration(milliseconds: 600),
        _registerLifecycleObserver = true,
        _customStream = null,
        _customChecker = null;

  /// Constructor for dependency injection and automated testing
  BackgroundConnectivityListener.createCustom({
    Connectivity? connectivity,
    OfflineSyncService? syncService,
    Duration debounceDuration = const Duration(milliseconds: 150),
    bool registerLifecycleObserver = false,
    Stream<List<ConnectivityResult>>? customStream,
    Future<List<ConnectivityResult>> Function()? customChecker,
  })  : _connectivity = connectivity ?? Connectivity(),
        _syncService = syncService ?? OfflineSyncService(),
        _debounceDuration = debounceDuration,
        _registerLifecycleObserver = registerLifecycleObserver,
        _customStream = customStream,
        _customChecker = customChecker;

  /// Static helper to check whether a list of results indicates internet connectivity
  static bool hasActiveConnection(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Static helper to get the primary active interface
  static ConnectivityResult resolvePrimaryInterface(List<ConnectivityResult> results) {
    if (results.isEmpty) return ConnectivityResult.none;
    for (final r in results) {
      if (r != ConnectivityResult.none) return r;
    }
    return ConnectivityResult.none;
  }

  /// Initialize listener, inspect initial network state, and begin background observation
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (_registerLifecycleObserver) {
      WidgetsBinding.instance.addObserver(this);
    }

    // Check initial connectivity
    try {
      final initialResults = _customChecker != null
          ? await _customChecker()
          : await _connectivity.checkConnectivity();

      _processConnectivityResults(initialResults, isInitialCheck: true);
    } catch (e) {
      debugPrint('BackgroundConnectivityListener: initial check failed: $e');
      _wasOffline = true;
      isConnected.value = false;
      _syncService.isOnline.value = false;
    }

    // Subscribe to connectivity stream
    final stream = _customStream ?? _connectivity.onConnectivityChanged;
    _subscription = stream.listen(
      (results) => _processConnectivityResults(results),
      onError: (err) {
        debugPrint('BackgroundConnectivityListener: stream error: $err');
      },
    );
  }

  void _processConnectivityResults(
    List<ConnectivityResult> results, {
    bool isInitialCheck = false,
  }) {
    final online = hasActiveConnection(results);
    final primary = resolvePrimaryInterface(results);

    primaryInterface.value = primary;
    isConnected.value = online;
    _syncService.isOnline.value = online;

    // Notify state changed listeners
    for (final cb in List.of(_stateChangedCallbacks)) {
      try {
        cb(online, primary);
      } catch (e) {
        debugPrint('Error in state changed callback: $e');
      }
    }

    if (!online) {
      // Transitioned to offline
      _wasOffline = true;
      _debounceTimer?.cancel();
      _debounceTimer = null;
      return;
    }

    // Currently online
    if (isInitialCheck) {
      // If initialized while online, check if there are pending outbox items that need sync
      _triggerNonBlockingSync(source: 'initial_startup');
      return;
    }

    if (_wasOffline) {
      // Reconnected after offline state!
      _wasOffline = false;
      lastReconnectedAt.value = DateTime.now();

      // Debounce to absorb connection flapping
      _debounceTimer?.cancel();
      _debounceTimer = Timer(_debounceDuration, () {
        _triggerNonBlockingSync(source: 'reconnection');
      });
    }
  }

  /// Executes non-blocking background sync without hanging the UI
  Future<int> _triggerNonBlockingSync({required String source}) async {
    if (isSyncing.value) return 0;
    isSyncing.value = true;
    isAutoSyncing.value = true;

    int synced = 0;
    try {
      // Cancel active retry timer backoff since connection has returned
      _syncService.cancelRetries();
      _syncService.isOnline.value = true;

      // Refresh pending count from local repository
      await _syncService.refreshPendingCount();

      // Notify reconnection listeners
      for (final cb in List.of(_onReconnectedCallbacks)) {
        try {
          cb();
        } catch (e) {
          debugPrint('Error in onReconnected callback: $e');
        }
      }

      if (_syncService.pendingCount.value > 0) {
        synced = await _syncService.syncPendingOperations();
        final conflictCount = _syncService.conflictCount.value;

        lastSyncCompletedAt.value = DateTime.now();
        totalAutoSyncCount.value++;

        for (final cb in List.of(_onSyncCompletedCallbacks)) {
          try {
            cb(synced, conflictCount);
          } catch (e) {
            debugPrint('Error in onSyncCompleted callback: $e');
          }
        }
      }
    } catch (e) {
      debugPrint('BackgroundConnectivityListener sync error ($source): $e');
    } finally {
      isSyncing.value = false;
      isAutoSyncing.value = false;
    }
    return synced;
  }

  /// Manually trigger a background sync check
  Future<int> triggerSyncNow({bool force = false}) async {
    if (!isConnected.value && !force) return 0;
    return _triggerNonBlockingSync(source: 'manual_trigger');
  }

  /// Register callback fired whenever network reconnects
  void addOnReconnectedCallback(OnReconnectedCallback callback) {
    if (!_onReconnectedCallbacks.contains(callback)) {
      _onReconnectedCallbacks.add(callback);
    }
  }

  /// Remove callback
  void removeOnReconnectedCallback(OnReconnectedCallback callback) {
    _onReconnectedCallbacks.remove(callback);
  }

  /// Register callback fired after background sync completes
  void addOnSyncCompletedCallback(OnSyncCompletedCallback callback) {
    if (!_onSyncCompletedCallbacks.contains(callback)) {
      _onSyncCompletedCallbacks.add(callback);
    }
  }

  /// Remove callback
  void removeOnSyncCompletedCallback(OnSyncCompletedCallback callback) {
    _onSyncCompletedCallbacks.remove(callback);
  }

  /// Register callback for online/offline connectivity status changes
  void addOnConnectivityStateChangedCallback(OnConnectivityStateChangedCallback callback) {
    if (!_stateChangedCallbacks.contains(callback)) {
      _stateChangedCallbacks.add(callback);
    }
  }

  /// Remove callback
  void removeOnConnectivityStateChangedCallback(OnConnectivityStateChangedCallback callback) {
    _stateChangedCallbacks.remove(callback);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // App foregrounded: inspect network state and trigger sync if online with pending outbox
      checkConnectivityAndSync();
    }
  }

  /// Inspect current connectivity and trigger sync if connected
  Future<void> checkConnectivityAndSync() async {
    try {
      final results = _customChecker != null
          ? await _customChecker()
          : await _connectivity.checkConnectivity();
      final online = hasActiveConnection(results);
      if (online) {
        _processConnectivityResults(results);
        await _triggerNonBlockingSync(source: 'app_resumed');
      }
    } catch (_) {}
  }

  /// Dispose listeners and timers
  void dispose() {
    if (_registerLifecycleObserver) {
      WidgetsBinding.instance.removeObserver(this);
    }
    _subscription?.cancel();
    _subscription = null;
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _onReconnectedCallbacks.clear();
    _onSyncCompletedCallbacks.clear();
    _stateChangedCallbacks.clear();
    _initialized = false;
  }
}
