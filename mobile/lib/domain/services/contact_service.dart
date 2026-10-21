import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/contact_model.dart';
import 'package:peggy/data/models/invite_candidate.dart';

/// Domain service for managing user contacts, friend requests, and candidate invitees.
class ContactService {
  static final ContactService _instance = ContactService._internal();
  final ApiDataService _api = ApiDataService();

  factory ContactService() => _instance;
  ContactService._internal();

  /// Retrieve ranked invite candidates combining contacts and recent interactions.
  Future<List<InviteCandidate>> getInviteCandidates({
    String? query,
    String? pocketId,
    int page = 1,
    int limit = 20,
  }) async {
    final rawList = await _api.getInviteCandidates(
      query: query,
      pocketId: pocketId,
      page: page,
      limit: limit,
    );
    return rawList.map((e) => InviteCandidate.fromJson(e)).toList();
  }

  /// Retrieve contacts with optional status filter ('accepted', 'pending', 'blocked')
  /// and type filter ('incoming', 'outgoing').
  Future<List<ContactModel>> getContacts({
    String? status,
    String? type,
  }) async {
    final rawList = await _api.getContacts(status: status, type: type);
    return rawList.map((e) => ContactModel.fromJson(e)).toList();
  }

  /// Send a contact request to a user by numeric user ID or flexible identifier (user code / email).
  Future<ContactModel> sendContactRequest({
    int? targetUserId,
    String? identifier,
  }) async {
    final data = await _api.sendContactRequest(
      targetUserId: targetUserId,
      identifier: identifier,
    );
    return ContactModel.fromJson(data);
  }

  /// Accept incoming contact request.
  Future<void> acceptContactRequest(int contactId) async {
    await _api.acceptContactRequest(contactId);
  }

  /// Reject incoming contact request.
  Future<void> rejectContactRequest(int contactId) async {
    await _api.rejectContactRequest(contactId);
  }

  /// Cancel outgoing contact request.
  Future<void> cancelContactRequest(int contactId) async {
    await _api.cancelContactRequest(contactId);
  }

  /// Remove accepted contact relationship.
  Future<void> removeContact(int contactId) async {
    await _api.removeContact(contactId);
  }

  /// Block a user.
  Future<void> blockUser(int targetUserId) async {
    await _api.blockUser(targetUserId);
  }

  /// Unblock a user.
  Future<void> unblockUser(int targetUserId) async {
    await _api.unblockUser(targetUserId);
  }
}
