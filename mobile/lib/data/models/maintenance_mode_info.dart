/// Model representing gateway maintenance mode status and custom user-facing banner.
class MaintenanceModeInfo {
  final bool enabled;
  final String title;
  final String bannerMessage;
  final DateTime? startTime;
  final DateTime? estimatedEndTime;
  final DateTime? updatedAt;
  final String? updatedBy;

  const MaintenanceModeInfo({
    required this.enabled,
    required this.title,
    required this.bannerMessage,
    this.startTime,
    this.estimatedEndTime,
    this.updatedAt,
    this.updatedBy,
  });

  factory MaintenanceModeInfo.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      if (val is String) {
        final parsed = int.tryParse(val);
        if (parsed != null) return DateTime.fromMillisecondsSinceEpoch(parsed);
        return DateTime.tryParse(val);
      }
      return null;
    }

    return MaintenanceModeInfo(
      enabled: json['enabled'] == true || json['maintenance'] == true,
      title: json['title'] as String? ?? 'Scheduled System Maintenance',
      bannerMessage: json['bannerMessage'] as String? ??
          'Peggy mobile services are temporarily undergoing scheduled maintenance. Please check back shortly.',
      startTime: parseDate(json['startTime']),
      estimatedEndTime: parseDate(json['estimatedEndTime']),
      updatedAt: parseDate(json['updatedAt']),
      updatedBy: json['updatedBy'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'title': title,
      'bannerMessage': bannerMessage,
      'startTime': startTime?.millisecondsSinceEpoch,
      'estimatedEndTime': estimatedEndTime?.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
      'updatedBy': updatedBy,
    };
  }

  /// Calculates remaining minutes until estimated maintenance completion.
  int? get remainingMinutes {
    if (estimatedEndTime == null) return null;
    final diff = estimatedEndTime!.difference(DateTime.now()).inMinutes;
    return diff > 0 ? diff : 0;
  }

  /// Whether scheduled maintenance time has elapsed.
  bool get isExpired {
    if (estimatedEndTime == null) return false;
    return DateTime.now().isAfter(estimatedEndTime!);
  }

  MaintenanceModeInfo copyWith({
    bool? enabled,
    String? title,
    String? bannerMessage,
    DateTime? startTime,
    DateTime? estimatedEndTime,
    DateTime? updatedAt,
    String? updatedBy,
  }) {
    return MaintenanceModeInfo(
      enabled: enabled ?? this.enabled,
      title: title ?? this.title,
      bannerMessage: bannerMessage ?? this.bannerMessage,
      startTime: startTime ?? this.startTime,
      estimatedEndTime: estimatedEndTime ?? this.estimatedEndTime,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }
}
