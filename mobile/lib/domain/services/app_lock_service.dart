import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service managing App Lock timeout, background auto-lock, and multitasking privacy blur
class AppLockService {
  static final AppLockService _instance = AppLockService._internal();
  factory AppLockService() => _instance;
  AppLockService._internal();

  static const String keyAppLockEnabled = 'app_lock_enabled';
  static const String keyTimeoutSeconds = 'app_lock_timeout_seconds';
  static const String keyPrivacyBlurEnabled = 'app_lock_privacy_blur_enabled';
  static const String keyBiometricEnabled = 'app_lock_biometric_enabled';

  /// Predefined timeout options: 0 (Immediate), 60 (1m), 300 (5m), 900 (15m), -1 (Never)
  static const List<int> timeoutOptions = [0, 60, 300, 900, -1];

  bool _isAppLockEnabled = true;
  int _timeoutSeconds = 60; // 1 minute default
  bool _isPrivacyBlurEnabled = true;
  bool _isBiometricEnabled = true;

  final ValueNotifier<bool> isLockedNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isPrivacyShieldActiveNotifier = ValueNotifier<bool>(false);

  DateTime? _backgroundedAt;
  bool _isBypassedTemporarily = false;

  bool get isAppLockEnabled => _isAppLockEnabled;
  int get timeoutSeconds => _timeoutSeconds;
  bool get isPrivacyBlurEnabled => _isPrivacyBlurEnabled;
  bool get isBiometricEnabled => _isBiometricEnabled;
  bool get isLocked => isLockedNotifier.value;
  bool get isPrivacyShieldActive => isPrivacyShieldActiveNotifier.value;

  /// Load persisted security preferences
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isAppLockEnabled = prefs.getBool(keyAppLockEnabled) ?? true;
      _timeoutSeconds = prefs.getInt(keyTimeoutSeconds) ?? 60;
      _isPrivacyBlurEnabled = prefs.getBool(keyPrivacyBlurEnabled) ?? true;
      _isBiometricEnabled = prefs.getBool(keyBiometricEnabled) ?? true;
    } catch (_) {
      // Use defaults if prefs not accessible
    }
  }

  /// Called when app lifecycle transitions to inactive or paused
  void onAppBackgrounded({bool hasActiveSession = false}) {
    if (_isBypassedTemporarily) return;

    if (_isPrivacyBlurEnabled && hasActiveSession) {
      isPrivacyShieldActiveNotifier.value = true;
    }

    _backgroundedAt ??= DateTime.now();
  }

  /// Called when app lifecycle transitions back to resumed
  void onAppResumed({bool hasActiveSession = false}) {
    if (_isBypassedTemporarily) {
      _isBypassedTemporarily = false;
      _backgroundedAt = null;
      isPrivacyShieldActiveNotifier.value = false;
      return;
    }

    if (hasActiveSession && _isAppLockEnabled && _backgroundedAt != null) {
      // -1 means Never auto-lock on timeout
      if (_timeoutSeconds >= 0) {
        final elapsedSeconds = DateTime.now().difference(_backgroundedAt!).inSeconds;
        if (elapsedSeconds >= _timeoutSeconds) {
          isLockedNotifier.value = true;
        }
      }
    }

    _backgroundedAt = null;
    // Keep privacy shield up if locked, otherwise dismiss immediately
    isPrivacyShieldActiveNotifier.value = isLockedNotifier.value;
  }

  /// Unlock the app
  void unlock() {
    isLockedNotifier.value = false;
    isPrivacyShieldActiveNotifier.value = false;
    _backgroundedAt = null;
  }

  /// Manually lock the app immediately
  void lockNow() {
    isLockedNotifier.value = true;
    if (_isPrivacyBlurEnabled) {
      isPrivacyShieldActiveNotifier.value = true;
    }
  }

  /// Bypass lock temporarily (e.g. while camera or system file picker is active)
  void pauseLockForTemporaryAction() {
    _isBypassedTemporarily = true;
  }

  /// Resume lock monitoring after temporary external action
  void resumeLockAfterTemporaryAction() {
    _isBypassedTemporarily = false;
    _backgroundedAt = null;
  }

  /// Update app lock enabled setting
  Future<void> setAppLockEnabled(bool enabled) async {
    _isAppLockEnabled = enabled;
    if (!enabled) {
      unlock();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyAppLockEnabled, enabled);
  }

  /// Update timeout seconds setting
  Future<void> setTimeoutSeconds(int seconds) async {
    _timeoutSeconds = seconds;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(keyTimeoutSeconds, seconds);
  }

  /// Update privacy blur setting
  Future<void> setPrivacyBlurEnabled(bool enabled) async {
    _isPrivacyBlurEnabled = enabled;
    if (!enabled && !isLocked) {
      isPrivacyShieldActiveNotifier.value = false;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyPrivacyBlurEnabled, enabled);
  }

  /// Update biometric unlock setting
  Future<void> setBiometricEnabled(bool enabled) async {
    _isBiometricEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyBiometricEnabled, enabled);
  }

  /// Helper to format timeout seconds into human-readable label
  static String formatTimeout(int seconds) {
    if (seconds == 0) return 'Immediately';
    if (seconds == 60) return 'After 1 minute';
    if (seconds == 300) return 'After 5 minutes';
    if (seconds == 900) return 'After 15 minutes';
    if (seconds < 0) return 'Never';
    if (seconds < 60) return 'After $seconds seconds';
    final minutes = seconds ~/ 60;
    return 'After $minutes minutes';
  }
}
