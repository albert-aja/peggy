import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Do-Not-Disturb behaviour for notification alerting.
/// Notifications are always stored in the in-app center; the mode only
/// controls whether the user is actively alerted (push / toast / sound).
enum DndMode {
  /// Alert for everything.
  off,

  /// Alert only for HIGH / URGENT priority.
  priority,

  /// Never alert; notifications silently land in the center.
  silent;

  String get label {
    switch (this) {
      case DndMode.off:
        return 'Off';
      case DndMode.priority:
        return 'Priority only';
      case DndMode.silent:
        return 'Silent';
    }
  }
}

/// User mood used to adapt notification tone.
enum NotificationMood {
  neutral,
  stressed,
  happy;

  String get label {
    switch (this) {
      case NotificationMood.neutral:
        return 'Neutral';
      case NotificationMood.stressed:
        return 'Stressed';
      case NotificationMood.happy:
        return 'Happy';
    }
  }
}

/// Stores notification preferences: DND mode, FX / price-spike thresholds
/// and mood. Exposes [ValueNotifier]s so UI can react.
class NotificationPreferencesService {
  static final NotificationPreferencesService _instance =
      NotificationPreferencesService._internal();
  factory NotificationPreferencesService() => _instance;
  NotificationPreferencesService._internal();

  static const _dndKey = 'notif_dnd_mode_v1';
  static const _moodKey = 'notif_mood_v1';
  static const _fxThresholdKey = 'notif_fx_threshold_pct_v1';
  static const _spikeThresholdKey = 'notif_price_spike_pct_v1';
  static const _fxAlertsKey = 'notif_fx_alerts_enabled_v1';
  static const _spikeAlertsKey = 'notif_price_alerts_enabled_v1';
  static const _snoozeDigestEnabledKey = 'notif_snooze_digest_enabled_v1';
  static const _snoozeDigestMorningHourKey = 'notif_snooze_digest_morning_hour_v1';
  static const _snoozeDigestHorizonHoursKey = 'notif_snooze_digest_horizon_hours_v1';

  final ValueNotifier<DndMode> dndMode = ValueNotifier(DndMode.off);
  final ValueNotifier<NotificationMood> mood = ValueNotifier(NotificationMood.neutral);

  double fxThresholdPercent = 1.0;
  double priceSpikePercent = 3.0;
  bool fxAlertsEnabled = true;
  bool priceAlertsEnabled = true;
  bool snoozeDigestEnabled = true;
  int snoozeDigestMorningHour = 8; // 8:00 AM default
  int snoozeDigestHorizonHours = 24; // 24-hour horizon default

  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      dndMode.value = _enumByName(DndMode.values, prefs.getString(_dndKey), DndMode.off);
      mood.value = _enumByName(
          NotificationMood.values, prefs.getString(_moodKey), NotificationMood.neutral);
      fxThresholdPercent = prefs.getDouble(_fxThresholdKey) ?? 1.0;
      priceSpikePercent = prefs.getDouble(_spikeThresholdKey) ?? 3.0;
      fxAlertsEnabled = prefs.getBool(_fxAlertsKey) ?? true;
      priceAlertsEnabled = prefs.getBool(_spikeAlertsKey) ?? true;
      snoozeDigestEnabled = prefs.getBool(_snoozeDigestEnabledKey) ?? true;
      snoozeDigestMorningHour = prefs.getInt(_snoozeDigestMorningHourKey) ?? 8;
      snoozeDigestHorizonHours = prefs.getInt(_snoozeDigestHorizonHoursKey) ?? 24;
    } catch (_) {}
    _loaded = true;
  }

  Future<void> setDndMode(DndMode value) async {
    dndMode.value = value;
    await _write((p) => p.setString(_dndKey, value.name));
  }

  Future<void> setMood(NotificationMood value) async {
    mood.value = value;
    await _write((p) => p.setString(_moodKey, value.name));
  }

  Future<void> setFxThresholdPercent(double value) async {
    fxThresholdPercent = value.clamp(0.1, 50.0);
    await _write((p) => p.setDouble(_fxThresholdKey, fxThresholdPercent));
  }

  Future<void> setPriceSpikePercent(double value) async {
    priceSpikePercent = value.clamp(0.5, 100.0);
    await _write((p) => p.setDouble(_spikeThresholdKey, priceSpikePercent));
  }

  Future<void> setFxAlertsEnabled(bool value) async {
    fxAlertsEnabled = value;
    await _write((p) => p.setBool(_fxAlertsKey, value));
  }

  Future<void> setPriceAlertsEnabled(bool value) async {
    priceAlertsEnabled = value;
    await _write((p) => p.setBool(_spikeAlertsKey, value));
  }

  Future<void> setSnoozeDigestEnabled(bool value) async {
    snoozeDigestEnabled = value;
    await _write((p) => p.setBool(_snoozeDigestEnabledKey, value));
  }

  Future<void> setSnoozeDigestMorningHour(int value) async {
    snoozeDigestMorningHour = value.clamp(0, 23);
    await _write((p) => p.setInt(_snoozeDigestMorningHourKey, snoozeDigestMorningHour));
  }

  Future<void> setSnoozeDigestHorizonHours(int value) async {
    snoozeDigestHorizonHours = value.clamp(1, 168);
    await _write((p) => p.setInt(_snoozeDigestHorizonHoursKey, snoozeDigestHorizonHours));
  }



  /// Whether the user should be actively alerted for a notification of [priority].
  bool shouldAlert(String priority) {
    switch (dndMode.value) {
      case DndMode.off:
        return true;
      case DndMode.silent:
        return false;
      case DndMode.priority:
        final p = priority.toUpperCase();
        return p == 'HIGH' || p == 'URGENT';
    }
  }

  Future<void> _write(Future<bool> Function(SharedPreferences) op) async {
    try {
      await op(await SharedPreferences.getInstance());
    } catch (_) {}
  }

  T _enumByName<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}
