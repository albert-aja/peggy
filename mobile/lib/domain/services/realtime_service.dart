import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:peggy/data/models/realtime_models.dart';

/// Real-time WebSocket Service managing push notifications, live collaborator presence,
/// typing indicators, and in-app toast alerts.
class RealtimeService {
  static final RealtimeService _instance = RealtimeService._internal();
  factory RealtimeService() => _instance;

  RealtimeService._internal();

  // Visible for testing / mock injection
  @visibleForTesting
  RealtimeService.custom();

  // Reactive state notifiers
  final ValueNotifier<RealtimeConnectionStatus> connectionStatus =
      ValueNotifier<RealtimeConnectionStatus>(RealtimeConnectionStatus.disconnected);

  final ValueNotifier<List<CollaboratorPresence>> activeCollaborators =
      ValueNotifier<List<CollaboratorPresence>>([]);

  final ValueNotifier<RealtimeNotificationEvent?> latestToastEvent =
      ValueNotifier<RealtimeNotificationEvent?>(null);

  final StreamController<RealtimeNotificationEvent> _eventController =
      StreamController<RealtimeNotificationEvent>.broadcast();
  Stream<RealtimeNotificationEvent> get onEventReceived => _eventController.stream;

  // Active room tracking
  String? _currentPocketId;
  String? _currentUserId;
  String? _currentUserName;
  String? _currentAvatarUrl;

  // Underlying WebSocket client
  WebSocket? _socket;
  Timer? _reconnectTimer;
  Timer? _heartbeatTimer;
  bool _isDisposed = false;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;

  String? _currentWsUrl;

  /// Connect to the Peggy WebSocket server
  Future<void> connect({
    String? wsUrl,
    String? userId,
    String? token,
  }) async {
    if (_isDisposed) return;
    if (connectionStatus.value == RealtimeConnectionStatus.connected) return;

    _currentUserId = userId ?? _currentUserId ?? '1';
    final targetUrl = wsUrl ??
        _currentWsUrl ??
        'ws://10.0.2.2:8080/ws/realtime?userId=$_currentUserId';
    _currentWsUrl = targetUrl;

    connectionStatus.value = RealtimeConnectionStatus.connecting;

    try {
      _socket = await WebSocket.connect(targetUrl)
          .timeout(const Duration(seconds: 4));

      connectionStatus.value = RealtimeConnectionStatus.connected;
      _reconnectAttempts = 0;

      // Start ping heartbeat
      _startHeartbeat();

      // Re-join active pocket if one was established
      if (_currentPocketId != null && _currentUserId != null) {
        joinPocketRoom(
          _currentPocketId!,
          userId: _currentUserId!,
          userName: _currentUserName ?? 'You',
          avatarUrl: _currentAvatarUrl,
        );
      }

      _socket!.listen(
        _onMessageReceived,
        onError: (err) {
          debugPrint('RealtimeService socket error: $err');
          _handleDisconnect();
        },
        onDone: () {
          debugPrint('RealtimeService socket closed');
          _handleDisconnect();
        },
        cancelOnError: false,
      );
    } catch (e) {
      debugPrint('RealtimeService connect failed: $e. Operating in resilient offline mode.');
      _handleDisconnect();
    }
  }

  /// Disconnect and clean up active socket connection
  Future<void> disconnect() async {
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    _reconnectAttempts = 0;

    if (_socket != null) {
      try {
        await _socket!.close();
      } catch (_) {}
      _socket = null;
    }

    connectionStatus.value = RealtimeConnectionStatus.disconnected;
  }

  void _handleDisconnect() {
    _heartbeatTimer?.cancel();
    _socket = null;

    if (_isDisposed) return;

    if (_reconnectAttempts < _maxReconnectAttempts) {
      connectionStatus.value = RealtimeConnectionStatus.reconnecting;
      _reconnectAttempts++;
      final delay = Duration(seconds: 1 << _reconnectAttempts); // Exponential backoff: 2s, 4s, 8s...
      _reconnectTimer?.cancel();
      _reconnectTimer = Timer(delay, () {
        if (connectionStatus.value == RealtimeConnectionStatus.reconnecting) {
          connect();
        }
      });
    } else {
      connectionStatus.value = RealtimeConnectionStatus.disconnected;
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      if (_socket != null &&
          connectionStatus.value == RealtimeConnectionStatus.connected) {
        _sendJson({'type': 'PING', 'timestamp': DateTime.now().millisecondsSinceEpoch});
        if (_currentPocketId != null && _currentUserId != null) {
          sendHeartbeat(_currentPocketId!, userId: _currentUserId!);
        }
      }
    });
  }

  void _onMessageReceived(dynamic data) {
    try {
      final Map<String, dynamic> msg =
          data is String ? jsonDecode(data) : Map<String, dynamic>.from(data as Map);
      final type = msg['type']?.toString().toUpperCase() ?? '';

      switch (type) {
        case 'TOAST':
        case 'NOTIFICATION':
        case 'TRANSACTION':
        case 'BUDGET_ALERT':
        case 'RECURRING':
        case 'GOAL':
        case 'SECURITY':
          final event = RealtimeNotificationEvent.fromJson(msg);
          latestToastEvent.value = event;
          _eventController.add(event);
          break;

        case 'PRESENCE_JOIN':
        case 'PRESENCE_LEAVE':
        case 'COLLABORATORS_LIST':
          if (msg['data'] != null && msg['data']['collaborators'] is List) {
            final rawList = msg['data']['collaborators'] as List;
            activeCollaborators.value = rawList
                .map((e) => CollaboratorPresence.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList();
          }
          break;

        case 'PRESENCE_TYPING':
          _handleTypingMessage(msg);
          break;

        case 'PONG':
        case 'ACK':
          // Heartbeat acknowledged
          break;
      }
    } catch (e) {
      debugPrint('RealtimeService failed to parse message: $e');
    }
  }

  void _handleTypingMessage(Map<String, dynamic> msg) {
    final userId = msg['userId']?.toString() ?? '';
    final isTyping = msg['isTyping'] == true;
    final action = msg['action']?.toString() ?? (isTyping ? 'Typing...' : null);

    final current = List<CollaboratorPresence>.from(activeCollaborators.value);
    final idx = current.indexWhere((c) => c.userId == userId);

    if (idx >= 0) {
      current[idx] = current[idx].copyWith(
        status: isTyping ? CollaboratorStatus.typing : CollaboratorStatus.online,
        action: action,
        lastActiveTime: DateTime.now(),
      );
      activeCollaborators.value = current;
    }
  }

  /// Join a collaborative pocket room
  void joinPocketRoom(
    String pocketId, {
    required String userId,
    required String userName,
    String? avatarUrl,
  }) {
    _currentPocketId = pocketId;
    _currentUserId = userId;
    _currentUserName = userName;
    _currentAvatarUrl = avatarUrl;

    final payload = {
      'type': 'SUBSCRIBE_POCKET',
      'pocketId': int.tryParse(pocketId) ?? pocketId,
      'userId': int.tryParse(userId) ?? userId,
      'userName': userName,
      'avatarUrl': avatarUrl,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    _sendJson(payload);

    // If socket is offline / local preview, seed local presence
    if (connectionStatus.value != RealtimeConnectionStatus.connected) {
      _seedLocalPresence(pocketId, userId, userName, avatarUrl);
    }
  }

  /// Leave a collaborative pocket room
  void leavePocketRoom(String pocketId, {required String userId}) {
    final payload = {
      'type': 'UNSUBSCRIBE_POCKET',
      'pocketId': int.tryParse(pocketId) ?? pocketId,
      'userId': int.tryParse(userId) ?? userId,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    _sendJson(payload);

    if (_currentPocketId == pocketId) {
      _currentPocketId = null;
      activeCollaborators.value = [];
    }
  }

  /// Broadcast typing/action status in a collaborative pocket
  void sendTypingIndicator(
    String pocketId, {
    required String userId,
    required String userName,
    required bool isTyping,
    String? action,
  }) {
    final payload = {
      'type': 'PRESENCE_TYPING',
      'pocketId': int.tryParse(pocketId) ?? pocketId,
      'userId': int.tryParse(userId) ?? userId,
      'userName': userName,
      'isTyping': isTyping,
      'action': action,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    _sendJson(payload);

    // Update local representation immediately for snappy UI
    _handleTypingMessage(payload);
  }

  /// Heartbeat ping for presence
  void sendHeartbeat(String pocketId, {required String userId}) {
    _sendJson({
      'type': 'PRESENCE_HEARTBEAT',
      'pocketId': int.tryParse(pocketId) ?? pocketId,
      'userId': int.tryParse(userId) ?? userId,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }

  void _sendJson(Map<String, dynamic> data) {
    if (_socket != null &&
        connectionStatus.value == RealtimeConnectionStatus.connected) {
      try {
        _socket!.add(jsonEncode(data));
      } catch (e) {
        debugPrint('RealtimeService failed to send data: $e');
      }
    }
  }

  void _seedLocalPresence(String pocketId, String userId, String userName, String? avatarUrl) {
    final self = CollaboratorPresence(
      userId: userId,
      userName: userName,
      avatarUrl: avatarUrl,
      pocketId: pocketId,
      status: CollaboratorStatus.online,
      action: 'Viewing pocket',
      lastActiveTime: DateTime.now(),
    );
    activeCollaborators.value = [self];
  }

  // ==========================================
  // Simulation & Testing Primitives
  // ==========================================

  /// Simulate an incoming real-time push notification or toast alert
  void simulateIncomingToast({
    required String title,
    required String content,
    String type = 'TOAST',
    String category = 'SYSTEM',
    String priority = 'NORMAL',
    String? deepLink,
    Map<String, dynamic>? data,
  }) {
    final event = RealtimeNotificationEvent(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      title: title,
      content: content,
      category: category,
      priority: priority,
      deepLink: deepLink,
      data: data,
      timestamp: DateTime.now(),
    );

    latestToastEvent.value = event;
    _eventController.add(event);
  }

  /// Simulate collaborator join
  void simulateCollaboratorJoin({
    required String userId,
    required String userName,
    String? avatarUrl,
    required String pocketId,
  }) {
    final current = List<CollaboratorPresence>.from(activeCollaborators.value);
    current.removeWhere((c) => c.userId == userId);
    current.add(CollaboratorPresence(
      userId: userId,
      userName: userName,
      avatarUrl: avatarUrl,
      pocketId: pocketId,
      status: CollaboratorStatus.online,
      action: 'Viewing pocket',
      lastActiveTime: DateTime.now(),
    ));
    activeCollaborators.value = current;
  }

  /// Simulate collaborator typing/action
  void simulateCollaboratorTyping({
    required String userId,
    required bool isTyping,
    String? action,
  }) {
    _handleTypingMessage({
      'userId': userId,
      'isTyping': isTyping,
      'action': action,
    });
  }

  /// Simulate collaborator leaving
  void simulateCollaboratorLeave(String userId) {
    final current = List<CollaboratorPresence>.from(activeCollaborators.value);
    current.removeWhere((c) => c.userId == userId);
    activeCollaborators.value = current;
  }

  /// Dismiss active toast banner
  void dismissToast() {
    latestToastEvent.value = null;
  }

  void dispose() {
    _isDisposed = true;
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    disconnect();
    _eventController.close();
  }
}
