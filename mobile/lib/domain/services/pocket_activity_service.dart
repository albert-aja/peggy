import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/pocket_activity.dart';

/// Domain service for shared pocket activity events, comments, reactions, and in-pocket chat.
class PocketActivityService {
  static final PocketActivityService _instance = PocketActivityService._internal();
  final ApiDataService _api = ApiDataService();

  factory PocketActivityService() => _instance;
  PocketActivityService._internal();

  /// Retrieve activity events and chat feed for a given pocket.
  Future<List<PocketActivity>> getPocketActivities(dynamic pocketId, {int page = 1, int size = 40}) async {
    final raw = await _api.getPocketActivities(pocketId, page: page, size: size);
    return raw.map((e) => PocketActivity.fromJson(e)).toList();
  }

  /// Post a new chat message inside the pocket.
  Future<PocketActivity> postMessage(dynamic pocketId, String content) async {
    final raw = await _api.postPocketMessage(pocketId, content);
    return PocketActivity.fromJson(raw);
  }

  /// Add a comment to an activity or chat item.
  Future<ActivityComment> addComment(int activityId, String content) async {
    final raw = await _api.addActivityComment(activityId, content);
    return ActivityComment.fromJson(raw);
  }

  /// Toggle reaction (LIKE, HEART, CLAP) on an activity or chat item.
  Future<ActivityReaction> toggleReaction(int activityId, String reactionType) async {
    final raw = await _api.toggleActivityReaction(activityId, reactionType);
    return ActivityReaction.fromJson(raw);
  }

  /// Stream real-time activity events for live pocket synchronization.
  Stream<PocketActivity> streamActivities(dynamic pocketId) {
    return _api.streamPocketActivities(pocketId).map((json) {
      return PocketActivity.fromJson(json);
    });
  }
}
