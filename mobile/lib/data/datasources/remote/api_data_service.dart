import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:peggy/core/network/api_client.dart';

enum EntryEligibilityFailureKind { unreachable, denied, error }

/// Entry-eligibility failure. Only [EntryEligibilityFailureKind.unreachable]
/// (no HTTP response at all) may enable the owner-only offline entry path;
/// explicit denials and every other server/client error fail closed.
class EntryEligibilityFailure implements Exception {
  final EntryEligibilityFailureKind kind;
  final int? statusCode;
  final String message;

  const EntryEligibilityFailure(this.kind, this.message, {this.statusCode});

  bool get serverUnreachable => kind == EntryEligibilityFailureKind.unreachable;
  bool get explicitDenial => kind == EntryEligibilityFailureKind.denied;

  static const _deniedStatuses = {401, 403, 404};

  factory EntryEligibilityFailure.fromDio(DioException e, String message) {
    final status = e.response?.statusCode;
    if (status != null) {
      return EntryEligibilityFailure(
        _deniedStatuses.contains(status)
            ? EntryEligibilityFailureKind.denied
            : EntryEligibilityFailureKind.error,
        message,
        statusCode: status,
      );
    }
    final unreachable = switch (e.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => true,
      _ => false,
    };
    return EntryEligibilityFailure(
      unreachable
          ? EntryEligibilityFailureKind.unreachable
          : EntryEligibilityFailureKind.error,
      message,
    );
  }

  @override
  String toString() => message;
}

/// Remote data source for all data operations.
///
/// Communicates with the Peggy Go backend instead of hitting Supabase
/// PostgreSQL directly.  Auth & session tokens are still managed by
/// Supabase — they are forwarded as Bearer tokens by [ApiClient].
class ApiDataService {
  static final ApiDataService _instance = ApiDataService._internal();

  final Dio _dio;

  factory ApiDataService() => _instance;

  ApiDataService._internal() : _dio = ApiClient().dio;

  // ============ TRANSACTION OPERATIONS ============

  /// Fetch all transactions for the current user.
  Future<List<Map<String, dynamic>>> getTransactions() async {
    try {
      final response = await _dio.get<List<dynamic>>('/transactions');
      return (response.data ?? []).cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch transactions');
    }
  }

  /// Sync a batch of offline transaction operations with the backend.
  /// Uses high-performance Bulk Batch Ingestion (/api/sync/batch) with 10x throughput.
  Future<Map<String, dynamic>> syncTransactionsBatch(
    List<Map<String, dynamic>> operations,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/sync/batch',
        data: {'operations': operations},
      );
      return response.data!;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        final fallback = await _dio.post<Map<String, dynamic>>(
          '/transactions/sync',
          data: {'operations': operations},
        );
        return fallback.data!;
      }
      throw _handleError(e, 'Failed to sync offline transactions');
    }
  }

  /// Resolve an offline transaction sync conflict with server-side revalidation.
  Future<Map<String, dynamic>> resolveConflict({
    required String operationId,
    required String clientId,
    int? serverTransactionId,
    required String resolutionType,
    required int expectedServerVersion,
    Map<String, dynamic>? localData,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/transactions/sync/resolve',
        data: {
          'operationId': operationId,
          'clientId': clientId,
          'serverTransactionId': serverTransactionId,
          'resolutionType': resolutionType,
          'expectedServerVersion': expectedServerVersion,
          if (localData != null) 'localData': localData,
        },
      );
      return response.data!;
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to resolve sync conflict');
    }
  }

  /// Create a new transaction. Returns the created transaction map.
  Future<Map<String, dynamic>> createTransaction({
    required String title,
    required double amount,
    required String type,
    required String category,
    required DateTime date,
    String? description,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/transactions',
        data: {
          'title': title,
          'amount': amount,
          'type': type,
          'category': category,
          'date': date.toUtc().toIso8601String(),
          'description': ?description,
        },
      );
      return response.data!;
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to create transaction');
    }
  }

  /// Update an existing transaction (partial update).
  Future<Map<String, dynamic>> updateTransaction(
    String id,
    Map<String, dynamic> updates,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/transactions/$id',
        data: updates,
      );
      return response.data!;
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to update transaction');
    }
  }

  /// Delete a transaction by ID.
  Future<void> deleteTransaction(String id) async {
    try {
      await _dio.delete('/transactions/$id');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to delete transaction');
    }
  }

  // ============ USER PROFILE OPERATIONS ============

  /// Fetch the current user's profile from the backend.
  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/users/me');
      return response.data;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw _handleError(e, 'Failed to fetch user profile');
    }
  }

  /// Upsert the current user's profile.
  Future<void> upsertUserProfile({
    required String email,
    required String displayName,
    String? photoUrl,
  }) async {
    try {
      await _dio.post<void>(
        '/users',
        data: {
          'email': email,
          'display_name': displayName,
          'photo_url': ?photoUrl,
        },
      );
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to upsert user profile');
    }
  }

  // ============ POCKET OPERATIONS ============

  /// Fetch all pockets for the current user.
  Future<List<Map<String, dynamic>>> getPockets() async {
    try {
      final response = await _dio.get<List<dynamic>>('/pockets');
      return (response.data ?? []).cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch pockets');
    }
  }

  /// Owner-only metadata route. This is not transaction-entry authorization.
  Future<Map<String, dynamic>> getOwnedPocket(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/pockets/$id');
      if (response.data == null) throw StateError('Pocket response is empty');
      return response.data!;
    } on DioException catch (e) {
      throw _handleError(e, 'Could not verify pocket access');
    }
  }

  /// Always consults the server; a cached pocket is not an authorization grant.
  Future<Map<String, dynamic>> getPocketEntryEligibility(
    String id, {
    required String transactionType,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/pockets/$id/entry-eligibility',
        queryParameters: {'type': transactionType},
        options: Options(headers: {'Cache-Control': 'no-cache, no-store'}),
      );
      if (response.data == null)
        throw StateError('Eligibility response is empty');
      return response.data!;
    } on DioException catch (e) {
      throw EntryEligibilityFailure.fromDio(
        e,
        _handleError(e, 'Could not verify pocket entry access'),
      );
    }
  }

  Future<List<Map<String, dynamic>>> getEntryEligiblePockets({
    required String transactionType,
  }) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/pockets/entry-eligible',
        queryParameters: {'type': transactionType},
        options: Options(headers: {'Cache-Control': 'no-cache, no-store'}),
      );
      return (response.data ?? []).cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw EntryEligibilityFailure.fromDio(
        e,
        _handleError(e, 'Could not load eligible pockets'),
      );
    }
  }

  /// Create a new pocket. Returns the created pocket map.
  Future<Map<String, dynamic>> createPocket({
    required String name,
    required String type,
    required String currency,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/pockets',
        data: {'name': name, 'type': type, 'currency': currency},
      );
      return response.data!;
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to create pocket');
    }
  }

  /// Update an existing pocket (partial update).
  Future<Map<String, dynamic>> updatePocket(
    String id,
    Map<String, dynamic> updates,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/pockets/$id',
        data: updates,
      );
      return response.data!;
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to update pocket');
    }
  }

  /// Delete a pocket by ID.
  Future<void> deletePocket(String id) async {
    try {
      await _dio.delete('/api/pockets/$id');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to delete pocket');
    }
  }

  /// Create a shared pocket with invitees.
  Future<Map<String, dynamic>> createSharedPocket({
    required String name,
    required String type,
    required String currency,
    List<Map<String, dynamic>>? invitees,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/pockets',
        data: {
          'name': name,
          'type': type,
          'currency': currency,
          if (invitees != null && invitees.isNotEmpty) 'invitees': invitees,
        },
      );
      final body = response.data!;
      if (body.containsKey('data') && body['data'] is Map<String, dynamic>) {
        return body['data'] as Map<String, dynamic>;
      }
      return body;
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to create shared pocket');
    }
  }

  // ============ SUBPOCKET & ALLOCATION OPERATIONS ============

  /// Fetch all subpockets for a given pocket.
  Future<List<Map<String, dynamic>>> getSubpockets(dynamic pocketId) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/subpockets',
        queryParameters: {'pocketId': pocketId},
      );
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch subpockets');
    }
  }

  /// Create a new subpocket envelope.
  Future<Map<String, dynamic>> createSubpocket({
    required dynamic pocketId,
    required String name,
    double targetAmount = 0.0,
    double balance = 0.0,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/subpockets',
        data: {
          'pocketId': pocketId,
          'name': name,
          'targetAmount': targetAmount,
          'balance': balance,
        },
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to create subpocket');
    }
  }

  /// Update an existing subpocket.
  Future<Map<String, dynamic>> updateSubpocket(
    dynamic id,
    Map<String, dynamic> updates,
  ) async {
    try {
      final response = await _dio.put<dynamic>(
        '/api/subpockets/$id',
        data: updates,
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to update subpocket');
    }
  }

  /// Delete a subpocket by ID.
  Future<void> deleteSubpocket(dynamic id) async {
    try {
      await _dio.delete<dynamic>('/api/subpockets/$id');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to delete subpocket');
    }
  }

  /// Allocate funds from master pocket to a subpocket envelope.
  Future<Map<String, dynamic>> allocateToSubpocket(
    dynamic subpocketId,
    double amount,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/subpockets/$subpocketId/allocate',
        data: {'amount': amount},
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to allocate funds to subpocket');
    }
  }

  /// Deallocate funds from a subpocket envelope back to the master pocket.
  Future<Map<String, dynamic>> deallocateFromSubpocket(
    dynamic subpocketId,
    double amount,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/subpockets/$subpocketId/deallocate',
        data: {'amount': amount},
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to deallocate funds from subpocket');
    }
  }

  // ============ POCKET COLLABORATION & INVITATIONS ============

  /// Fetch pocket members / collaborators.
  Future<List<Map<String, dynamic>>> getPocketUsers(dynamic pocketId) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/pocket-users',
        queryParameters: {'pocketId': pocketId},
      );
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch pocket users');
    }
  }

  /// Remove a member from a shared pocket.
  Future<void> removePocketUser(dynamic memberId) async {
    try {
      await _dio.delete<dynamic>('/api/pocket-users/$memberId');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to remove pocket member');
    }
  }

  /// Fetch pending/sent invitations for a pocket.
  Future<List<Map<String, dynamic>>> getPocketInvitations(
    dynamic pocketId,
  ) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/pocket-invitations/pocket/$pocketId',
      );
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch pocket invitations');
    }
  }

  /// Send invitations to collaborate on a pocket.
  Future<List<Map<String, dynamic>>> sendPocketInvitations(
    dynamic pocketId,
    List<Map<String, dynamic>> invitees,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/pocket-invitations',
        data: {'pocketId': pocketId, 'invitees': invitees},
      );
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to send pocket invitations');
    }
  }

  /// Cancel a pending pocket invitation.
  Future<void> cancelPocketInvitation(dynamic invitationId) async {
    try {
      await _dio.delete<dynamic>('/api/pocket-invitations/$invitationId');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to cancel pocket invitation');
    }
  }

  // ============ CONTACTS & INVITE PICKER OPERATIONS ============

  /// Fetch ranked candidate users for pocket invitations or contact selection.
  Future<List<Map<String, dynamic>>> getInviteCandidates({
    String? query,
    String? pocketId,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/contacts/invite-picker',
        queryParameters: {
          if (query != null && query.isNotEmpty) 'query': query,
          if (pocketId != null && pocketId.isNotEmpty) 'pocketId': pocketId,
          'page': page,
          'limit': limit,
        },
      );
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch invite candidates');
    }
  }

  /// Fetch contacts for the authenticated user with optional status and type filter.
  Future<List<Map<String, dynamic>>> getContacts({
    String? status,
    String? type,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/contacts',
        queryParameters: {
          if (status != null) 'status': status,
          if (type != null) 'type': type,
        },
      );
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch contacts');
    }
  }

  /// Send a contact request by targetUserId or user identifier.
  Future<Map<String, dynamic>> sendContactRequest({
    int? targetUserId,
    String? identifier,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/contacts/request',
        data: {
          if (targetUserId != null) 'targetUserId': targetUserId,
          if (identifier != null) 'identifier': identifier,
        },
      );
      final body = response.data!;
      if (body.containsKey('data') && body['data'] is Map<String, dynamic>) {
        return body['data'] as Map<String, dynamic>;
      }
      return body;
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to send contact request');
    }
  }

  /// Accept an incoming contact request.
  Future<void> acceptContactRequest(int contactId) async {
    try {
      await _dio.put<void>('/api/contacts/$contactId/accept');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to accept contact request');
    }
  }

  /// Reject an incoming contact request.
  Future<void> rejectContactRequest(int contactId) async {
    try {
      await _dio.put<void>('/api/contacts/$contactId/reject');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to reject contact request');
    }
  }

  /// Cancel an outgoing pending contact request.
  Future<void> cancelContactRequest(int contactId) async {
    try {
      await _dio.delete<void>('/api/contacts/$contactId/cancel');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to cancel contact request');
    }
  }

  /// Remove an accepted contact.
  Future<void> removeContact(int contactId) async {
    try {
      await _dio.delete<void>('/api/contacts/$contactId');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to remove contact');
    }
  }

  /// Block a user.
  Future<void> blockUser(int targetUserId) async {
    try {
      await _dio.post<void>(
        '/api/contacts/block',
        queryParameters: {'targetUserId': targetUserId},
      );
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to block user');
    }
  }

  /// Unblock a user.
  Future<void> unblockUser(int targetUserId) async {
    try {
      await _dio.post<void>(
        '/api/contacts/unblock',
        queryParameters: {'targetUserId': targetUserId},
      );
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to unblock user');
    }
  }

  // ============ NOTIFICATIONS OPERATIONS ============

  /// Fetch in-app notifications with optional category and read status filtering.
  Future<List<Map<String, dynamic>>> getNotifications({
    String? category,
    bool? isRead,
    int page = 1,
    int size = 30,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/notifications',
        queryParameters: {
          if (category != null && category.isNotEmpty && category != 'ALL')
            'category': category,
          if (isRead != null) 'isRead': isRead,
          'page': page,
          'size': size,
        },
      );
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch notifications');
    }
  }

  /// Fetch unread and unseen notification counters.
  Future<Map<String, dynamic>> getNotificationUnreadCount() async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/notifications/unread-count',
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) {
        return payload;
      }
      return {'unreadCount': 0, 'unseenCount': 0};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch unread count');
    }
  }

  /// Mark a single notification as read.
  Future<Map<String, dynamic>> markNotificationAsRead(int id) async {
    try {
      final response = await _dio.put<dynamic>('/api/notifications/$id/read');
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to mark notification as read');
    }
  }

  /// Mark all notifications as read for current user.
  Future<void> markAllNotificationsAsRead() async {
    try {
      await _dio.put<void>('/api/notifications/read-all');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to mark all notifications as read');
    }
  }

  /// Mark notifications as seen.
  Future<void> markNotificationsAsSeen([List<int>? notificationIds]) async {
    try {
      await _dio.put<void>(
        '/api/notifications/seen',
        data: notificationIds != null
            ? {'notificationIds': notificationIds}
            : null,
      );
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to mark notifications as seen');
    }
  }

  /// Delete a notification.
  Future<void> deleteNotification(int id) async {
    try {
      await _dio.delete<void>('/api/notifications/$id');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to delete notification');
    }
  }

  /// Register or update an FCM device token with the backend.
  Future<void> registerDeviceToken({
    required String token,
    String deviceType = 'ANDROID',
    String? deviceName,
  }) async {
    try {
      await _dio.post<dynamic>(
        '/api/notifications/devices/token',
        data: {
          'token': token,
          'deviceType': deviceType,
          if (deviceName != null) 'deviceName': deviceName,
        },
      );
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to register device token');
    }
  }

  /// Unregister an FCM device token with the backend (e.g. on logout).
  Future<void> unregisterDeviceToken(String token) async {
    try {
      await _dio.delete<dynamic>(
        '/api/notifications/devices/token',
        queryParameters: {'token': token},
      );
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to unregister device token');
    }
  }

  // ============ POCKET ACTIVITY & IN-POCKET CHAT OPERATIONS ============

  /// Fetch activity feed and chat messages for a pocket.
  Future<List<Map<String, dynamic>>> getPocketActivities(
    dynamic pocketId, {
    int page = 1,
    int size = 40,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/pockets/$pocketId/activities',
        queryParameters: {'page': page, 'size': size},
      );
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch pocket activities');
    }
  }

  /// Post a chat message inside a pocket.
  Future<Map<String, dynamic>> postPocketMessage(
    dynamic pocketId,
    String content,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/pockets/$pocketId/activities/messages',
        data: {'content': content},
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) {
        return payload;
      }
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to send pocket message');
    }
  }

  /// Add a comment to an activity or chat item.
  Future<Map<String, dynamic>> addActivityComment(
    int activityId,
    String content,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/pockets/activities/$activityId/comments',
        data: {'content': content},
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) {
        return payload;
      }
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to post comment');
    }
  }

  /// Toggle reaction on an activity or chat item.
  Future<Map<String, dynamic>> toggleActivityReaction(
    int activityId,
    String reactionType,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/pockets/activities/$activityId/reactions',
        data: {'reactionType': reactionType},
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) {
        return payload;
      }
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to toggle reaction');
    }
  }

  /// Real-time Server-Sent Events (SSE) stream for live pocket activities, messages, and reactions.
  Stream<Map<String, dynamic>> streamPocketActivities(dynamic pocketId) async* {
    try {
      final response = await _dio.get<ResponseBody>(
        '/api/pockets/$pocketId/activities/stream',
        options: Options(
          responseType: ResponseType.stream,
          headers: {'Accept': 'text/event-stream'},
        ),
      );

      final stream = response.data?.stream;
      if (stream == null) return;

      String buffer = '';
      await for (final Uint8List chunk in stream) {
        buffer += utf8.decode(chunk, allowMalformed: true);
        final lines = buffer.split('\n');
        buffer = lines.removeLast();

        String? currentEvent;
        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.startsWith('event:')) {
            currentEvent = trimmed.substring(6).trim();
          } else if (trimmed.startsWith('data:')) {
            final dataStr = trimmed.substring(5).trim();
            if (dataStr.isNotEmpty && dataStr.startsWith('{')) {
              try {
                final decoded = jsonDecode(dataStr);
                if (decoded is Map<String, dynamic>) {
                  decoded['_streamEvent'] = currentEvent ?? 'activity';
                  yield decoded;
                }
              } catch (_) {}
            }
          }
        }
      }
    } catch (_) {
      // Stream disconnect or network error handled gracefully
    }
  }

  // ============ POCKET GROUP CONVERSATIONS & INTERACTIONS ============

  /// Fetch conversation thread and reactions for a transaction.
  Future<Map<String, dynamic>> getTransactionConversation(
    dynamic transactionId,
  ) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/transactions/$transactionId/conversation',
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch transaction conversation');
    }
  }

  /// Post a comment or reply on a transaction.
  Future<Map<String, dynamic>> addTransactionComment(
    dynamic transactionId,
    String content, {
    int? parentId,
    List<int>? mentionedUserIds,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/transactions/$transactionId/comments',
        data: {
          'content': content,
          if (parentId != null) 'parentId': parentId,
          if (mentionedUserIds != null && mentionedUserIds.isNotEmpty)
            'mentionedUserIds': mentionedUserIds,
        },
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to post transaction comment');
    }
  }

  /// Toggle/change reaction on a transaction.
  Future<Map<String, dynamic>> toggleTransactionReaction(
    dynamic transactionId,
    String reactionType,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/transactions/$transactionId/reactions',
        data: {'reactionType': reactionType},
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to toggle transaction reaction');
    }
  }

  /// Fetch general Pocket Group discussion messages and replies.
  Future<Map<String, dynamic>> getPocketDiscussion(
    dynamic pocketId, {
    int page = 1,
    int size = 50,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/pockets/$pocketId/discussions',
        queryParameters: {'page': page, 'size': size},
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch pocket discussion');
    }
  }

  /// Post a general discussion topic/message in a Pocket Group.
  Future<Map<String, dynamic>> postPocketDiscussion(
    dynamic pocketId,
    String content, {
    int? parentId,
    List<int>? mentionedUserIds,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/pockets/$pocketId/discussions',
        data: {
          'content': content,
          if (parentId != null) 'parentId': parentId,
          if (mentionedUserIds != null && mentionedUserIds.isNotEmpty)
            'mentionedUserIds': mentionedUserIds,
        },
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to post pocket discussion');
    }
  }

  /// Reply directly to any comment or discussion post.
  Future<Map<String, dynamic>> addCommentReply(
    int commentId,
    String content, {
    List<int>? mentionedUserIds,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/comments/$commentId/replies',
        data: {
          'content': content,
          if (mentionedUserIds != null && mentionedUserIds.isNotEmpty)
            'mentionedUserIds': mentionedUserIds,
        },
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to post reply');
    }
  }

  /// Soft-delete a comment or reply.
  Future<void> deleteComment(int commentId) async {
    try {
      await _dio.delete<dynamic>('/api/comments/$commentId');
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to delete comment');
    }
  }

  /// Toggle reaction on a comment or reply.
  Future<Map<String, dynamic>> toggleCommentReaction(
    int commentId,
    String reactionType,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/comments/$commentId/reactions',
        data: {'reactionType': reactionType},
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to toggle comment reaction');
    }
  }

  /// Fetch eligible pocket members for @mention auto-complete.
  Future<List<Map<String, dynamic>>> getPocketMembers(dynamic pocketId) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/pockets/$pocketId/members',
      );
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch pocket members');
    }
  }

  // ============ MASTER DATA & REQUEST OPERATIONS ============

  /// Fetch active institutions for selector
  Future<List<Map<String, dynamic>>> getInstitutions() async {
    try {
      final response = await _dio.get<dynamic>('/api/institutions');
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch institutions');
    }
  }

  /// Submit a request for a new financial institution.
  /// If pocketPayload is provided, preserves the user's intent to create a pocket.
  Future<Map<String, dynamic>> createInstitutionRequest({
    required String name,
    String type = 'bank',
    String? code,
    String countryCode = 'ID',
    String? iconLogo,
    Map<String, dynamic>? pocketPayload,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/masterdata/requests/institution',
        data: {
          'name': name,
          'type': type,
          if (code != null && code.isNotEmpty) 'code': code,
          'countryCode': countryCode,
          if (iconLogo != null && iconLogo.isNotEmpty) 'iconLogo': iconLogo,
          if (pocketPayload != null) 'pocketPayload': pocketPayload,
        },
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to submit institution request');
    }
  }

  /// Submit a request for a new merchant.
  Future<Map<String, dynamic>> createMerchantRequest({
    required String name,
    int? categoryId,
    int? subcategoryId,
    String countryCode = 'ID',
    String scope = 'LOCAL',
    String? iconLogo,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/masterdata/requests/merchant',
        data: {
          'name': name,
          if (categoryId != null) 'categoryId': categoryId,
          if (subcategoryId != null) 'subcategoryId': subcategoryId,
          'countryCode': countryCode,
          'scope': scope,
          if (iconLogo != null && iconLogo.isNotEmpty) 'iconLogo': iconLogo,
        },
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to submit merchant request');
    }
  }

  /// Search possible merchant duplicate candidates before submission.
  Future<List<Map<String, dynamic>>> searchMerchantDuplicates(
    String name, {
    int? countryId,
    String scope = 'LOCAL',
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/masterdata/requests/merchant/search-duplicates',
        queryParameters: {
          'name': name,
          if (countryId != null) 'countryId': countryId,
          'scope': scope,
        },
      );
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to search merchant duplicates');
    }
  }

  /// Fetch all master data requests submitted by current authenticated user.
  Future<List<Map<String, dynamic>>> getUserMasterDataRequests() async {
    try {
      final response = await _dio.get<dynamic>('/api/masterdata/requests/my');
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch your data requests');
    }
  }

  /// Fetch detail of a user's master data request.
  Future<Map<String, dynamic>> getUserMasterDataRequestDetail(String id) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/masterdata/requests/my/$id',
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch request detail');
    }
  }

  // ============ OCR & RECEIPT PROCESSING OPERATIONS ============

  /// Submit receipt image bytes to external/backend OCR endpoint for parsing.
  Future<Map<String, dynamic>> processReceiptOcr({
    required List<int> imageBytes,
    String fileName = 'receipt.jpg',
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(imageBytes, filename: fileName),
      });
      final response = await _dio.post<dynamic>(
        '/api/ocr/receipt',
        data: formData,
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to process receipt via OCR service');
    }
  }

  // ============ RECURRING TRANSACTIONS SYNC OPERATIONS ============

  /// Fetch recurring transaction rules from remote server.
  Future<List<Map<String, dynamic>>> getRecurringRules() async {
    try {
      final response = await _dio.get<dynamic>('/api/recurring');
      dynamic payload = response.data;
      if (payload is Map && payload.containsKey('data')) {
        payload = payload['data'];
      }
      if (payload is List) {
        return payload.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to fetch recurring rules');
    }
  }

  /// Sync local recurring rules with backend.
  Future<Map<String, dynamic>> syncRecurringRules(
    List<Map<String, dynamic>> rules,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/recurring/sync',
        data: {'rules': rules},
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
      return {'status': 'synced', 'count': rules.length};
    } on DioException catch (e) {
      throw _handleError(e, 'Failed to sync recurring rules');
    }
  }

  // ============ CURRENCY EXCHANGE RATE OPERATIONS ============

  /// Fetch live exchange rates against base currency.
  /// Tries backend endpoint first, falls back to open exchange API if offline.
  Future<Map<String, dynamic>> getExchangeRates({String base = 'USD'}) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/currency/rates',
        queryParameters: {'base': base.toUpperCase()},
      );
      dynamic payload = response.data;
      if (payload is Map &&
          payload.containsKey('data') &&
          payload['data'] is Map) {
        return (payload['data'] as Map).cast<String, dynamic>();
      }
      if (payload is Map<String, dynamic>) return payload;
    } catch (_) {
      // Backend unavailable; fallback to public open exchange rate provider
    }

    try {
      final fallbackDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await fallbackDio.get<dynamic>(
        'https://open.er-api.com/v6/latest/${base.toUpperCase()}',
      );
      if (res.data is Map<String, dynamic>) {
        final data = res.data as Map<String, dynamic>;
        final rates = data['rates'] as Map<String, dynamic>? ?? {};
        return {
          'baseCurrency': base.toUpperCase(),
          'rates': rates,
          'lastUpdated': DateTime.now().toIso8601String(),
          'provider': 'Open Exchange API',
        };
      }
    } catch (_) {
      // Offline fallback
    }

    return {};
  }

  String _handleError(DioException e, String fallback) {
    final message = e.response?.data is Map
        ? (e.response!.data as Map)['error'] ??
              (e.response!.data as Map)['message'] ??
              fallback
        : fallback;
    return message.toString();
  }
}
