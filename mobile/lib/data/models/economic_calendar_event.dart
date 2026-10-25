enum EventImpactLevel {
  high,
  medium,
  low;

  String get label {
    switch (this) {
      case EventImpactLevel.high:
        return 'High Impact';
      case EventImpactLevel.medium:
        return 'Medium Impact';
      case EventImpactLevel.low:
        return 'Low Impact';
    }
  }

  String get badgeEmoji {
    switch (this) {
      case EventImpactLevel.high:
        return '🔥';
      case EventImpactLevel.medium:
        return '⚡';
      case EventImpactLevel.low:
        return 'ℹ️';
    }
  }
}

/// Represents an economic or macroeconomic scheduled calendar event.
class EconomicCalendarEvent {
  final String id;
  final String title;
  final String countryCode;
  final String countryName;
  final String flagEmoji;
  final DateTime scheduledAt;
  final EventImpactLevel impactLevel;
  final String category;
  final String description;
  final List<String> affectedAssets;
  final String? previousValue;
  final String? forecastValue;
  final String? actualValue;
  final String? unit;
  final bool isCompleted;
  final String howItAffectsYou;

  const EconomicCalendarEvent({
    required this.id,
    required this.title,
    required this.countryCode,
    required this.countryName,
    required this.flagEmoji,
    required this.scheduledAt,
    required this.impactLevel,
    required this.category,
    required this.description,
    required this.affectedAssets,
    this.previousValue,
    this.forecastValue,
    this.actualValue,
    this.unit,
    this.isCompleted = false,
    required this.howItAffectsYou,
  });

  bool get isToday {
    final now = DateTime.now();
    return scheduledAt.year == now.year &&
        scheduledAt.month == now.month &&
        scheduledAt.day == now.day;
  }

  bool get isUpcoming {
    return scheduledAt.isAfter(DateTime.now()) && !isCompleted;
  }

  /// Relative timing or countdown representation.
  String get relativeTimeStatus {
    final now = DateTime.now();
    final diff = scheduledAt.difference(now);

    if (isCompleted || diff.inMinutes < -60) {
      return 'Completed';
    }

    if (isToday) {
      if (diff.isNegative) {
        return 'Happening Today (Active)';
      }
      if (diff.inHours >= 1) {
        return 'Today in ${diff.inHours}h';
      }
      return 'Today in ${diff.inMinutes.clamp(1, 59)}m';
    }

    if (diff.inDays == 1 || (diff.inHours > 0 && diff.inHours <= 24)) {
      return 'Tomorrow';
    } else if (diff.inDays > 1) {
      return 'In ${diff.inDays} days';
    } else {
      return 'Completed';
    }
  }

  EconomicCalendarEvent copyWith({
    String? id,
    String? title,
    String? countryCode,
    String? countryName,
    String? flagEmoji,
    DateTime? scheduledAt,
    EventImpactLevel? impactLevel,
    String? category,
    String? description,
    List<String>? affectedAssets,
    String? previousValue,
    String? forecastValue,
    String? actualValue,
    String? unit,
    bool? isCompleted,
    String? howItAffectsYou,
  }) {
    return EconomicCalendarEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      countryCode: countryCode ?? this.countryCode,
      countryName: countryName ?? this.countryName,
      flagEmoji: flagEmoji ?? this.flagEmoji,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      impactLevel: impactLevel ?? this.impactLevel,
      category: category ?? this.category,
      description: description ?? this.description,
      affectedAssets: affectedAssets ?? this.affectedAssets,
      previousValue: previousValue ?? this.previousValue,
      forecastValue: forecastValue ?? this.forecastValue,
      actualValue: actualValue ?? this.actualValue,
      unit: unit ?? this.unit,
      isCompleted: isCompleted ?? this.isCompleted,
      howItAffectsYou: howItAffectsYou ?? this.howItAffectsYou,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'countryCode': countryCode,
      'countryName': countryName,
      'flagEmoji': flagEmoji,
      'scheduledAt': scheduledAt.toIso8601String(),
      'impactLevel': impactLevel.name,
      'category': category,
      'description': description,
      'affectedAssets': affectedAssets,
      'previousValue': previousValue,
      'forecastValue': forecastValue,
      'actualValue': actualValue,
      'unit': unit,
      'isCompleted': isCompleted,
      'howItAffectsYou': howItAffectsYou,
    };
  }

  factory EconomicCalendarEvent.fromJson(Map<String, dynamic> json) {
    return EconomicCalendarEvent(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      countryCode: json['countryCode'] as String? ?? 'ID',
      countryName: json['countryName'] as String? ?? 'Indonesia',
      flagEmoji: json['flagEmoji'] as String? ?? '🇮🇩',
      scheduledAt: json['scheduledAt'] != null
          ? DateTime.tryParse(json['scheduledAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      impactLevel: EventImpactLevel.values.firstWhere(
        (e) => e.name == json['impactLevel'],
        orElse: () => EventImpactLevel.medium,
      ),
      category: json['category'] as String? ?? 'Macro',
      description: json['description'] as String? ?? '',
      affectedAssets: (json['affectedAssets'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      previousValue: json['previousValue'] as String?,
      forecastValue: json['forecastValue'] as String?,
      actualValue: json['actualValue'] as String?,
      unit: json['unit'] as String?,
      isCompleted: json['isCompleted'] as bool? ?? false,
      howItAffectsYou: json['howItAffectsYou'] as String? ?? '',
    );
  }
}
