import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:peggy/domain/gamification/services/achievement_service.dart';
import 'package:peggy/domain/services/currency_exchange_service.dart';
import 'package:peggy/domain/services/economy_news_service.dart';

/// Pre-warming status and execution metrics
class PreWarmStatus {
  final bool isCompleted;
  final bool fxSynced;
  final bool rssNewsSynced;
  final bool achievementsEvaluated;
  final Duration? elapsed;

  const PreWarmStatus({
    required this.isCompleted,
    this.fxSynced = false,
    this.rssNewsSynced = false,
    this.achievementsEvaluated = false,
    this.elapsed,
  });
}

/// Cold-Start Acceleration & Lazy Service Pre-Warming.
///
/// Defers non-critical background service initializations (FX rate sync,
/// RSS news pull, achievement badge evaluation) until 1,500ms after the first
/// interactive frame is rendered to guarantee fast cold start and 0 dropped frames.
class ColdStartService {
  static const Duration defaultDeferDelay = Duration(milliseconds: 1500);

  static final ColdStartService _instance = ColdStartService._internal();
  factory ColdStartService() => _instance;
  ColdStartService._internal();

  bool _isScheduled = false;
  bool _isPrewarmed = false;
  Timer? _deferTimer;
  Completer<PreWarmStatus>? _prewarmCompleter;

  bool get isScheduled => _isScheduled;
  bool get isPrewarmed => _isPrewarmed;

  final ValueNotifier<PreWarmStatus> statusNotifier = ValueNotifier(
    const PreWarmStatus(isCompleted: false),
  );

  /// Schedule lazy pre-warming 1,500ms after the first interactive frame renders.
  void schedulePreWarm({Duration delay = defaultDeferDelay}) {
    if (_isScheduled || _isPrewarmed) return;
    _isScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _deferTimer?.cancel();
      _deferTimer = Timer(delay, () {
        executePreWarm();
      });
    });
  }

  /// Immediately execute or await lazy background service pre-warming.
  Future<PreWarmStatus> executePreWarm() async {
    if (_isPrewarmed) return statusNotifier.value;
    if (_prewarmCompleter != null) return _prewarmCompleter!.future;

    _prewarmCompleter = Completer<PreWarmStatus>();
    final stopwatch = Stopwatch()..start();

    bool fxDone = false;
    bool newsDone = false;
    bool achDone = false;

    // 1. FX rate sync
    try {
      await CurrencyExchangeService().getRates();
      fxDone = true;
    } catch (_) {}

    // 2. RSS news pull
    try {
      await EconomyNewsService().getNews(isLocal: true);
      newsDone = true;
    } catch (_) {}

    // 3. Achievement badge evaluation
    try {
      await AchievementService().initialize();
      achDone = true;
    } catch (_) {}

    stopwatch.stop();
    _isPrewarmed = true;

    final result = PreWarmStatus(
      isCompleted: true,
      fxSynced: fxDone,
      rssNewsSynced: newsDone,
      achievementsEvaluated: achDone,
      elapsed: stopwatch.elapsed,
    );

    statusNotifier.value = result;
    _prewarmCompleter?.complete(result);
    return result;
  }

  /// Reset internal state (primarily for test harness isolation)
  void reset() {
    _deferTimer?.cancel();
    _deferTimer = null;
    _isScheduled = false;
    _isPrewarmed = false;
    _prewarmCompleter = null;
    statusNotifier.value = const PreWarmStatus(isCompleted: false);
  }
}
