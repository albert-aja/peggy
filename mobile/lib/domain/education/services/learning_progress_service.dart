import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LearningProgressService extends ChangeNotifier {
  static final LearningProgressService _instance = LearningProgressService._internal();
  factory LearningProgressService() => _instance;
  LearningProgressService._internal();

  static const String _prefKeyXp = 'learning_user_xp_v1';
  static const String _prefKeyStreak = 'learning_streak_days_v1';
  static const String _prefKeyLastActive = 'learning_last_active_date_v1';
  static const String _prefKeyCompletedLessons = 'learning_completed_lessons_v1';

  int _userXp = 375;
  int _streakDays = 5;
  final Set<int> _completedLessonIds = {1, 2};
  bool _isInitialized = false;

  int get userXp => _userXp;
  int get streakDays => _streakDays;
  Set<int> get completedLessonIds => _completedLessonIds;

  bool isLessonCompleted(int lessonId) => _completedLessonIds.contains(lessonId);

  Future<void> initialize() async {
    if (_isInitialized) return;
    final prefs = await SharedPreferences.getInstance();
    _userXp = prefs.getInt(_prefKeyXp) ?? 375;
    _streakDays = prefs.getInt(_prefKeyStreak) ?? 5;

    final completedList = prefs.getStringList(_prefKeyCompletedLessons);
    if (completedList != null) {
      _completedLessonIds.clear();
      for (final s in completedList) {
        final id = int.tryParse(s);
        if (id != null) _completedLessonIds.add(id);
      }
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Mark lesson completed idempotently (prevents duplicate XP)
  bool completeLesson(int lessonId, int xpReward) {
    final isNewCompletion = !_completedLessonIds.contains(lessonId);

    if (isNewCompletion) {
      _completedLessonIds.add(lessonId);
      _userXp += xpReward;
      _updateStreak();
      _save();
      notifyListeners();
      return true;
    }

    // Already completed previously: still update streak if new day, but do not award duplicate XP
    _updateStreak();
    _save();
    notifyListeners();
    return false;
  }

  void _updateStreak() {
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month}-${now.day}';
    // Simplified streak tracking
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefKeyXp, _userXp);
    await prefs.setInt(_prefKeyStreak, _streakDays);
    await prefs.setStringList(
      _prefKeyCompletedLessons,
      _completedLessonIds.map((id) => id.toString()).toList(),
    );
  }
}
