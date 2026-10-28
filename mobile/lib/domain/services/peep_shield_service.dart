import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Money masking used by every amount formatter. While Peep Shield is active,
/// figures render as `***` instead of the real number.
class PeepMask {
  static const String stars = '***';

  static bool get active => PeepShieldService().isHidden;

  /// Drop-in replacement for `NumberFormat(...).format(value)`.
  static String fmt(NumberFormat f, dynamic value) =>
      active ? stars : f.format(value);

  /// Masks any digit run in an already-formatted string (e.g. `Rp 50.000`).
  static String text(String s) =>
      active ? s.replaceAll(RegExp(r'\d[\d.,]*'), stars) : s;
}

/// Quick-Hide "Peep Shield": shake the device or lay it face-down to instantly
/// censor every balance figure as `***`. Opt-in; disabled by default.
class PeepShieldService {
  static final PeepShieldService _instance = PeepShieldService._internal();
  factory PeepShieldService() => _instance;
  PeepShieldService._internal();

  static const String keyEnabled = 'peep_shield_enabled';
  static const String keyShake = 'peep_shield_shake_enabled';
  static const String keyFaceDown = 'peep_shield_face_down_enabled';

  /// Shake threshold in m/s² of total acceleration (gravity ≈ 9.8).
  static const double shakeThreshold = 24.0;
  static const Duration shakeWindow = Duration(milliseconds: 900);
  static const int shakeJoltsRequired = 2;
  static const Duration shakeJoltGap = Duration(milliseconds: 120);

  /// Face-down: z axis points into the table (≈ -9.8) and x/y near flat.
  static const double faceDownZ = -8.5;
  static const double faceDownTilt = 3.0;
  static const Duration faceDownHold = Duration(milliseconds: 700);

  bool _enabled = false;
  bool _shakeEnabled = true;
  bool _faceDownEnabled = true;
  bool _loaded = false;

  /// True while the shield overlay should be visible.
  final ValueNotifier<bool> isHiddenNotifier = ValueNotifier<bool>(false);

  StreamSubscription<AccelerometerEvent>? _sub;
  final List<DateTime> _jolts = [];
  DateTime? _faceDownSince;
  bool _faceDownLatched = false;

  bool get isEnabled => _enabled;
  bool get isShakeEnabled => _shakeEnabled;
  bool get isFaceDownEnabled => _faceDownEnabled;
  bool get isHidden => isHiddenNotifier.value;

  Future<void> initialize() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(keyEnabled) ?? false;
      _shakeEnabled = prefs.getBool(keyShake) ?? true;
      _faceDownEnabled = prefs.getBool(keyFaceDown) ?? true;
    } catch (_) {}
    _loaded = true;
    _syncListener();
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    if (!value) reveal();
    await _save(keyEnabled, value);
    _syncListener();
  }

  Future<void> setShakeEnabled(bool value) async {
    _shakeEnabled = value;
    await _save(keyShake, value);
    _syncListener();
  }

  Future<void> setFaceDownEnabled(bool value) async {
    _faceDownEnabled = value;
    await _save(keyFaceDown, value);
    _syncListener();
  }

  Future<void> _save(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  void hide() {
    if (!_enabled || isHiddenNotifier.value) return;
    isHiddenNotifier.value = true;
    HapticFeedback.mediumImpact();
    _rebuildApp();
  }

  void reveal() {
    if (!isHiddenNotifier.value) return;
    isHiddenNotifier.value = false;
    _jolts.clear();
    _faceDownSince = null;
    _rebuildApp();
  }

  /// Re-renders every widget (state preserved) so formatters re-run with the
  /// new masked / unmasked value.
  void _rebuildApp() {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    try {
      WidgetsBinding.instance.rootElement?.visitChildren(visit);
    } catch (_) {}
  }

  void _syncListener() {
    final needed = _enabled && (_shakeEnabled || _faceDownEnabled);
    if (!needed) {
      _sub?.cancel();
      _sub = null;
      return;
    }
    if (_sub != null) return;
    try {
      _sub = accelerometerEventStream(
        samplingPeriod: SensorInterval.gameInterval,
      ).listen(_onEvent, onError: (_) {});
    } catch (_) {
      _sub = null;
    }
  }

  void _onEvent(AccelerometerEvent e) {
    final now = e.timestamp;
    if (_shakeEnabled) _detectShake(e, now);
    if (_faceDownEnabled) _detectFaceDown(e, now);
  }

  void _detectShake(AccelerometerEvent e, DateTime now) {
    final magnitude = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
    if (magnitude < shakeThreshold) return;
    if (_jolts.isNotEmpty && now.difference(_jolts.last) < shakeJoltGap) return;
    _jolts.add(now);
    _jolts.removeWhere((t) => now.difference(t) > shakeWindow);
    if (_jolts.length >= shakeJoltsRequired) {
      _jolts.clear();
      if (isHidden) {
        reveal();
      } else {
        hide();
      }
    }
  }

  void _detectFaceDown(AccelerometerEvent e, DateTime now) {
    final isFaceDown =
        e.z < faceDownZ && e.x.abs() < faceDownTilt && e.y.abs() < faceDownTilt;
    if (!isFaceDown) {
      final wasLatched = _faceDownLatched;
      _faceDownSince = null;
      _faceDownLatched = false;
      // Lifting a face-down phone auto-reveals what face-down hid.
      if (wasLatched) reveal();
      return;
    }
    _faceDownSince ??= now;
    if (!_faceDownLatched && now.difference(_faceDownSince!) >= faceDownHold) {
      _faceDownLatched = true;
      hide();
    }
  }

  @visibleForTesting
  void debugFeed(double x, double y, double z, DateTime at) =>
      _onEvent(AccelerometerEvent(x, y, z, at));

  @visibleForTesting
  void debugConfigure({bool? enabled, bool? shake, bool? faceDown}) {
    _enabled = enabled ?? _enabled;
    _shakeEnabled = shake ?? _shakeEnabled;
    _faceDownEnabled = faceDown ?? _faceDownEnabled;
  }
}
