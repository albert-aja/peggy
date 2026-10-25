import 'package:peggy/domain/services/notification_preferences_service.dart';

/// Adapts notification wording to the user's mood.
/// Facts (numbers, names) are never changed; only framing is.
class NotificationToneAdapter {
  const NotificationToneAdapter._();

  /// [severity]: true when the news is bad (overspend, adverse move).
  static ({String title, String content}) adapt({
    required String title,
    required String content,
    required NotificationMood mood,
    bool isBadNews = false,
  }) {
    switch (mood) {
      case NotificationMood.neutral:
        return (title: title, content: content);
      case NotificationMood.stressed:
        // Calm, non-alarming, actionable.
        return (
          title: title,
          content: isBadNews
              ? '$content No rush — a quick look when you have a moment is enough.'
              : content,
        );
      case NotificationMood.happy:
        return (
          title: isBadNews ? title : '$title 🎉',
          content: isBadNews ? '$content You\'ve got this!' : '$content Nice work!',
        );
    }
  }
}
