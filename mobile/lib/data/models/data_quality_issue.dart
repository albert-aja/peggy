import 'dart:convert';
import 'package:flutter/material.dart';

enum DataQualitySeverity {
  critical,
  high,
  medium,
  low,
  info,
}

enum DataQualityStatus {
  open,
  acknowledged,
  resolved,
  dismissed,
}

class DataQualityIssue {
  final int id;
  final String issueCode;
  final DataQualitySeverity severity;
  final DataQualityStatus status;
  final String scopeType;
  final int? scopeId;
  final int? userId;
  final String? resourceType;
  final String? resourceId;
  final String deduplicationKey;
  final String title;
  final String description;
  final Map<String, dynamic>? details;
  final DateTime firstDetectedAt;
  final DateTime lastDetectedAt;
  final DateTime? resolvedAt;
  final DateTime createdAt;
  final List<DataQualityIssueEvent> events;

  const DataQualityIssue({
    required this.id,
    required this.issueCode,
    required this.severity,
    required this.status,
    required this.scopeType,
    this.scopeId,
    this.userId,
    this.resourceType,
    this.resourceId,
    required this.deduplicationKey,
    required this.title,
    required this.description,
    this.details,
    required this.firstDetectedAt,
    required this.lastDetectedAt,
    this.resolvedAt,
    required this.createdAt,
    this.events = const [],
  });

  bool get isOpen => status == DataQualityStatus.open;
  bool get isAcknowledged => status == DataQualityStatus.acknowledged;
  bool get isResolved => status == DataQualityStatus.resolved;
  bool get isDismissed => status == DataQualityStatus.dismissed;

  Color get severityColor {
    switch (severity) {
      case DataQualitySeverity.critical:
        return Colors.redAccent;
      case DataQualitySeverity.high:
        return Colors.deepOrangeAccent;
      case DataQualitySeverity.medium:
        return Colors.amber.shade700;
      case DataQualitySeverity.low:
        return Colors.blueAccent;
      case DataQualitySeverity.info:
        return Colors.blueGrey;
    }
  }

  IconData get severityIcon {
    switch (severity) {
      case DataQualitySeverity.critical:
        return Icons.dangerous_outlined;
      case DataQualitySeverity.high:
        return Icons.warning_amber_rounded;
      case DataQualitySeverity.medium:
        return Icons.info_outline;
      case DataQualitySeverity.low:
        return Icons.help_outline;
      case DataQualitySeverity.info:
        return Icons.notifications_none;
    }
  }

  Color get statusColor {
    switch (status) {
      case DataQualityStatus.open:
        return Colors.amber.shade800;
      case DataQualityStatus.acknowledged:
        return Colors.blue;
      case DataQualityStatus.resolved:
        return Colors.green;
      case DataQualityStatus.dismissed:
        return Colors.grey;
    }
  }

  String get humanSeverityTitle {
    switch (severity) {
      case DataQualitySeverity.critical:
        return 'Critical Attention';
      case DataQualitySeverity.high:
        return 'High Priority';
      case DataQualitySeverity.medium:
        return 'Recommended Check';
      case DataQualitySeverity.low:
        return 'Minor Suggestion';
      case DataQualitySeverity.info:
        return 'Informational Note';
    }
  }

  /// Helpful, user-friendly context without alarming the user
  String get humanAdvice {
    if (issueCode.contains('MISSING_CATEGORY')) {
      return 'Categorizing transactions helps generate complete monthly analytics and budget insights.';
    } else if (issueCode.contains('DUPLICATE')) {
      return 'If this was a single charge charged twice, you may review or remove one. If intentional, you can safely dismiss this check.';
    } else if (issueCode.contains('BALANCE_DISCREPANCY')) {
      return 'Stored pocket balance does not match total recorded transactions. Tap to investigate pocket transactions.';
    } else if (issueCode.contains('SYNC')) {
      return 'This item has pending changes queued on this device waiting for connectivity.';
    }
    return 'Review the details below to ensure your financial tracking remains accurate.';
  }

  factory DataQualityIssue.fromMap(Map<String, dynamic> map) {
    Map<String, dynamic>? parsedDetails;
    if (map['details'] != null) {
      if (map['details'] is Map) {
        parsedDetails = Map<String, dynamic>.from(map['details'] as Map);
      } else if (map['details'] is String) {
        try {
          parsedDetails = jsonDecode(map['details'] as String) as Map<String, dynamic>?;
        } catch (_) {}
      }
    }

    final rawEvents = map['events'];
    List<DataQualityIssueEvent> parsedEvents = [];
    if (rawEvents is List) {
      parsedEvents = rawEvents
          .map((e) => DataQualityIssueEvent.fromMap(e as Map<String, dynamic>))
          .toList();
    }

    return DataQualityIssue(
      id: (map['id'] as num?)?.toInt() ?? 0,
      issueCode: map['issueCode'] as String? ?? 'UNKNOWN',
      severity: _parseSeverity(map['severity'] as String?),
      status: _parseStatus(map['status'] as String?),
      scopeType: map['scopeType'] as String? ?? 'USER',
      scopeId: (map['scopeId'] as num?)?.toInt(),
      userId: (map['userId'] as num?)?.toInt(),
      resourceType: map['resourceType'] as String?,
      resourceId: map['resourceId']?.toString(),
      deduplicationKey: map['deduplicationKey'] as String? ?? '',
      title: map['title'] as String? ?? 'Data Notice',
      description: map['description'] as String? ?? '',
      details: parsedDetails,
      firstDetectedAt: DateTime.tryParse(map['firstDetectedAt']?.toString() ?? '') ?? DateTime.now(),
      lastDetectedAt: DateTime.tryParse(map['lastDetectedAt']?.toString() ?? '') ?? DateTime.now(),
      resolvedAt: map['resolvedAt'] != null ? DateTime.tryParse(map['resolvedAt'].toString()) : null,
      createdAt: DateTime.tryParse(map['createTime']?.toString() ?? '') ?? DateTime.now(),
      events: parsedEvents,
    );
  }

  static DataQualitySeverity _parseSeverity(String? val) {
    switch (val?.toUpperCase()) {
      case 'CRITICAL':
        return DataQualitySeverity.critical;
      case 'HIGH':
        return DataQualitySeverity.high;
      case 'MEDIUM':
        return DataQualitySeverity.medium;
      case 'LOW':
        return DataQualitySeverity.low;
      case 'INFO':
      default:
        return DataQualitySeverity.info;
    }
  }

  static DataQualityStatus _parseStatus(String? val) {
    switch (val?.toUpperCase()) {
      case 'ACKNOWLEDGED':
        return DataQualityStatus.acknowledged;
      case 'RESOLVED':
        return DataQualityStatus.resolved;
      case 'DISMISSED':
        return DataQualityStatus.dismissed;
      case 'OPEN':
      default:
        return DataQualityStatus.open;
    }
  }
}

class DataQualityIssueEvent {
  final int id;
  final int issueId;
  final String? actorId;
  final String action;
  final String? previousStatus;
  final String? newStatus;
  final String? note;
  final DateTime createdAt;

  const DataQualityIssueEvent({
    required this.id,
    required this.issueId,
    this.actorId,
    required this.action,
    this.previousStatus,
    this.newStatus,
    this.note,
    required this.createdAt,
  });

  factory DataQualityIssueEvent.fromMap(Map<String, dynamic> map) {
    return DataQualityIssueEvent(
      id: (map['id'] as num?)?.toInt() ?? 0,
      issueId: (map['issueId'] as num?)?.toInt() ?? 0,
      actorId: map['actorId']?.toString(),
      action: map['action'] as String? ?? '',
      previousStatus: map['previousStatus'] as String?,
      newStatus: map['newStatus'] as String?,
      note: map['note'] as String?,
      createdAt: DateTime.tryParse(map['createTime']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class DataQualitySummary {
  final int openCount;
  final int criticalCount;
  final int highCount;
  final int mediumCount;
  final int lowCount;
  final int infoCount;
  final int resolvedCount;
  final int dismissedCount;
  final DateTime? lastCheckTime;

  const DataQualitySummary({
    this.openCount = 0,
    this.criticalCount = 0,
    this.highCount = 0,
    this.mediumCount = 0,
    this.lowCount = 0,
    this.infoCount = 0,
    this.resolvedCount = 0,
    this.dismissedCount = 0,
    this.lastCheckTime,
  });

  int get totalActionable => openCount;

  factory DataQualitySummary.fromMap(Map<String, dynamic> map) {
    return DataQualitySummary(
      openCount: (map['openCount'] as num?)?.toInt() ?? 0,
      criticalCount: (map['criticalCount'] as num?)?.toInt() ?? 0,
      highCount: (map['highCount'] as num?)?.toInt() ?? 0,
      mediumCount: (map['mediumCount'] as num?)?.toInt() ?? 0,
      lowCount: (map['lowCount'] as num?)?.toInt() ?? 0,
      infoCount: (map['infoCount'] as num?)?.toInt() ?? 0,
      resolvedCount: (map['resolvedCount'] as num?)?.toInt() ?? 0,
      dismissedCount: (map['dismissedCount'] as num?)?.toInt() ?? 0,
      lastCheckTime: map['lastCheckTime'] != null
          ? DateTime.tryParse(map['lastCheckTime'].toString())
          : null,
    );
  }
}
