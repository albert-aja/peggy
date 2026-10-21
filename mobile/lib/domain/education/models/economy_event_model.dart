class EventMilestone {
  final String dateLabel;
  final String title;
  final String description;

  const EventMilestone({
    required this.dateLabel,
    required this.title,
    required this.description,
  });
}

class EconomyEvent {
  final String id;
  final String slug;
  final String title;
  final String category;
  final int startYear;
  final int? endYear;
  final String geographicScope;
  final String summary;
  final String causes;
  final String consequences;
  final List<EventMilestone> milestones;
  final List<String> relatedConceptIds;
  final List<int> linkedLessonIds;

  const EconomyEvent({
    required this.id,
    required this.slug,
    required this.title,
    required this.category,
    required this.startYear,
    this.endYear,
    required this.geographicScope,
    required this.summary,
    required this.causes,
    required this.consequences,
    required this.milestones,
    this.relatedConceptIds = const [],
    this.linkedLessonIds = const [],
  });

  String get timeSpanText {
    if (endYear == null || endYear == startYear) {
      return '$startYear';
    }
    return '$startYear – $endYear';
  }
}
