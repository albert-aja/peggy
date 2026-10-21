import 'dart:async';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';

/// Handler callback signature for foreground and tapped push notifications.
typedef PushNotificationCallback = void Function(Map<String, dynamic> data, {String? title, String? body});

/// Top-level background message handler required by Firebase Messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // If needed, background processing or local notification display can be executed here.
  debugPrint('FCM background message received: ${message.messageId}');
}

/// Service managing Firebase Cloud Messaging (FCM) push notifications,
/// device registration token lifecycle, foreground reception, and deep link routing.
class PushNotificationService {
  static final PushNotificationService _instance = PushNotificationService._internal();

  final ApiDataService _api;
  String? _currentToken;
  bool _isInitialized = false;

  PushNotificationCallback? onForegroundNotification;
  PushNotificationCallback? onNotificationTapped;

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  factory PushNotificationService({ApiDataService? api}) {
    if (api != null) {
      return PushNotificationService._withApi(api);
    }
    return _instance;
  }

  PushNotificationService._internal() : _api = ApiDataService();
  PushNotificationService._withApi(this._api);

  String? get currentToken => _currentToken;
  bool get isInitialized => _isInitialized;

  /// Initialize Firebase app, request notification permissions, and register FCM token.
  Future<bool> initialize({
    PushNotificationCallback? onForeground,
    PushNotificationCallback? onTapped,
  }) async {
    if (onForeground != null) onForegroundNotification = onForeground;
    if (onTapped != null) onNotificationTapped = onTapped;

    if (_isInitialized) return true;

    try {
      // Initialize Firebase core if not already initialized
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }

      // Set background handler
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // Request notification permissions
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint('FCM Authorization status: ${settings.authorizationStatus}');

      // Fetch FCM device token
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await syncDeviceToken(token);
      }

      // Listen for token refreshes
      _tokenRefreshSub?.cancel();
      _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) async {
        debugPrint('FCM Token refreshed: $newToken');
        await syncDeviceToken(newToken);
      });

      // Listen for foreground notifications
      _foregroundSub?.cancel();
      _foregroundSub = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('FCM Foreground message received: ${message.messageId}');
        final data = message.data;
        final title = message.notification?.title;
        final body = message.notification?.body;
        onForegroundNotification?.call(data, title: title, body: body);
      });

      // Listen for notification tap when app is in background
      _openedAppSub?.cancel();
      _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('FCM Notification opened from background: ${message.messageId}');
        onNotificationTapped?.call(
          message.data,
          title: message.notification?.title,
          body: message.notification?.body,
        );
      });

      // Check if application was launched from a terminated state notification tap
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        debugPrint('FCM App opened from terminated message: ${initialMessage.messageId}');
        onNotificationTapped?.call(
          initialMessage.data,
          title: initialMessage.notification?.title,
          body: initialMessage.notification?.body,
        );
      }

      _isInitialized = true;
      return true;
    } catch (e) {
      debugPrint('Firebase push notification initialization skipped/failed: $e');
      _isInitialized = false;
      return false;
    }
  }

  /// Syncs an FCM registration token with the backend.
  Future<void> syncDeviceToken(String token, {String? deviceName}) async {
    _currentToken = token;
    final deviceType = _resolveDeviceType();

    try {
      await _api.registerDeviceToken(
        token: token,
        deviceType: deviceType,
        deviceName: deviceName ?? 'Mobile App',
      );
      debugPrint('FCM device token registered with backend successfully');
    } catch (e) {
      debugPrint('Failed to register FCM token with backend: $e');
    }
  }

  /// Unregister current device token on logout.
  Future<void> unregisterCurrentDevice() async {
    if (_currentToken != null && _currentToken!.isNotEmpty) {
      try {
        await _api.unregisterDeviceToken(_currentToken!);
        _currentToken = null;
        debugPrint('FCM device token unregistered on backend');
      } catch (e) {
        debugPrint('Failed to unregister device token: $e');
      }
    }
  }

  /// Helper to determine the device OS platform string.
  String _resolveDeviceType() {
    if (kIsWeb) return 'WEB';
    if (Platform.isAndroid) return 'ANDROID';
    if (Platform.isIOS) return 'IOS';
    return 'ANDROID';
  }

  /// Disposes active stream listeners.
  void dispose() {
    _tokenRefreshSub?.cancel();
    _foregroundSub?.cancel();
    _openedAppSub?.cancel();
  }
}
