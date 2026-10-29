import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum TtsState { stopped, playing, paused }

class TtsPlaybackState {
  final TtsState state;
  final String? activeId;
  final String? text;
  final String locale; // 'id' or 'en'
  final double speechRate;

  const TtsPlaybackState({
    this.state = TtsState.stopped,
    this.activeId,
    this.text,
    this.locale = 'id',
    this.speechRate = 0.5,
  });

  bool get isPlaying => state == TtsState.playing;
  bool get isPaused => state == TtsState.paused;
  bool get isStopped => state == TtsState.stopped;

  bool isPlayingId(String id) => isPlaying && activeId == id;
  bool isCurrentId(String id) => activeId == id;

  TtsPlaybackState copyWith({
    TtsState? state,
    String? activeId,
    bool clearActiveId = false,
    String? text,
    bool clearText = false,
    String? locale,
    double? speechRate,
  }) {
    return TtsPlaybackState(
      state: state ?? this.state,
      activeId: clearActiveId ? null : (activeId ?? this.activeId),
      text: clearText ? null : (text ?? this.text),
      locale: locale ?? this.locale,
      speechRate: speechRate ?? this.speechRate,
    );
  }
}

class TtsService extends ChangeNotifier {
  static final TtsService _instance = TtsService._internal();

  factory TtsService() => _instance;

  TtsService._internal() {
    _initTts();
  }

  FlutterTts? _flutterTts;
  bool _isTtsAvailable = true;
  bool _mockMode = false;

  TtsPlaybackState _state = const TtsPlaybackState();

  TtsPlaybackState get state => _state;
  bool get isPlaying => _state.isPlaying;
  String? get activeId => _state.activeId;
  double get speechRate => _state.speechRate;

  void _initTts() {
    try {
      _flutterTts = FlutterTts();
      _flutterTts!.setStartHandler(() {
        _state = _state.copyWith(state: TtsState.playing);
        notifyListeners();
      });

      _flutterTts!.setCompletionHandler(() {
        _state = _state.copyWith(state: TtsState.stopped, clearActiveId: true, clearText: true);
        notifyListeners();
      });

      _flutterTts!.setCancelHandler(() {
        _state = _state.copyWith(state: TtsState.stopped, clearActiveId: true, clearText: true);
        notifyListeners();
      });

      _flutterTts!.setPauseHandler(() {
        _state = _state.copyWith(state: TtsState.paused);
        notifyListeners();
      });

      _flutterTts!.setContinueHandler(() {
        _state = _state.copyWith(state: TtsState.playing);
        notifyListeners();
      });

      _flutterTts!.setErrorHandler((msg) {
        _state = _state.copyWith(state: TtsState.stopped, clearActiveId: true, clearText: true);
        notifyListeners();
      });
    } catch (_) {
      _isTtsAvailable = false;
    }
  }

  String _resolveLanguageCode(String locale) {
    final lower = locale.toLowerCase();
    if (lower.startsWith('id')) return 'id-ID';
    return 'en-US';
  }

  Future<void> speak({
    required String id,
    required String text,
    String locale = 'id',
    double? rate,
  }) async {
    final effectiveRate = rate ?? _state.speechRate;

    // If currently speaking this exact item, toggle to stop
    if (_state.isPlaying && _state.activeId == id) {
      await stop();
      return;
    }

    _state = TtsPlaybackState(
      state: TtsState.playing,
      activeId: id,
      text: text,
      locale: locale,
      speechRate: effectiveRate,
    );
    notifyListeners();

    if (_mockMode || !_isTtsAvailable || _flutterTts == null) {
      return;
    }

    try {
      final lang = _resolveLanguageCode(locale);
      await _flutterTts!.setLanguage(lang);
      await _flutterTts!.setSpeechRate(effectiveRate);
      await _flutterTts!.setVolume(1.0);
      await _flutterTts!.setPitch(1.0);
      await _flutterTts!.speak(text);
    } catch (_) {
      // Graceful fallback for simulator / headless test runners
    }
  }

  Future<void> pronounceTerm({
    required String id,
    required String term,
    String? definition,
    String locale = 'id',
  }) async {
    final cleanTerm = term.trim();
    String speech = cleanTerm;
    if (definition != null && definition.trim().isNotEmpty) {
      final snippet = definition.trim().replaceAll('\n', ' ');
      speech = '$cleanTerm. $snippet';
    }
    await speak(
      id: id,
      text: speech,
      locale: locale,
      rate: 0.45, // Slightly measured cadence for educational clarity
    );
  }

  Future<void> stop() async {
    _state = _state.copyWith(state: TtsState.stopped, clearActiveId: true, clearText: true);
    notifyListeners();

    if (_mockMode || !_isTtsAvailable || _flutterTts == null) return;

    try {
      await _flutterTts!.stop();
    } catch (_) {}
  }

  Future<void> pause() async {
    if (!_state.isPlaying) return;

    _state = _state.copyWith(state: TtsState.paused);
    notifyListeners();

    if (_mockMode || !_isTtsAvailable || _flutterTts == null) return;

    try {
      await _flutterTts!.pause();
    } catch (_) {}
  }

  Future<void> resume() async {
    if (!_state.isPaused || _state.text == null) return;

    _state = _state.copyWith(state: TtsState.playing);
    notifyListeners();

    if (_mockMode || !_isTtsAvailable || _flutterTts == null) return;

    try {
      await _flutterTts!.speak(_state.text!);
    } catch (_) {}
  }

  Future<void> setRate(double rate) async {
    _state = _state.copyWith(speechRate: rate);
    notifyListeners();

    if (_mockMode || !_isTtsAvailable || _flutterTts == null) return;

    try {
      await _flutterTts!.setSpeechRate(rate);
    } catch (_) {}
  }

  bool isPlayingId(String id) => _state.isPlayingId(id);

  @visibleForTesting
  void enableMockMode({bool enabled = true}) {
    _mockMode = enabled;
  }

  @visibleForTesting
  void simulateCompletion() {
    _state = _state.copyWith(state: TtsState.stopped, clearActiveId: true, clearText: true);
    notifyListeners();
  }
}
