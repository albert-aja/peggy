import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/data_quality_issue.dart';

void main() {
  group('Financial Data Quality Mobile Models Tests', () {
    test('DataQualityIssue deserializes complete finding JSON accurately', () {
      final json = {
        'id': 101,
        'issueCode': 'TX_MISSING_CATEGORY',
        'severity': 'MEDIUM',
        'status': 'OPEN',
        'scopeType': 'USER',
        'scopeId': 5,
        'userId': 5,
        'resourceType': 'TRANSACTION',
        'resourceId': '909',
        'deduplicationKey': 'TX_CAT_909',
        'title': 'Uncategorized Transaction Detected',
        'description': 'Transaction #909 has no category assigned.',
        'details': '{"pocketId": 12, "amount": 75000.0}',
        'firstDetectedAt': '2026-10-24T10:00:00Z',
        'lastDetectedAt': '2026-10-24T12:00:00Z',
        'createTime': '2026-10-24T10:00:00Z',
        'events': [
          {
            'id': 1,
            'issueId': 101,
            'actorId': 'SYSTEM',
            'action': 'DETECTED',
            'previousStatus': null,
            'newStatus': 'OPEN',
            'note': 'Initial audit detection',
            'createTime': '2026-10-24T10:00:00Z',
          }
        ]
      };

      final issue = DataQualityIssue.fromMap(json);

      expect(issue.id, 101);
      expect(issue.issueCode, 'TX_MISSING_CATEGORY');
      expect(issue.severity, DataQualitySeverity.medium);
      expect(issue.status, DataQualityStatus.open);
      expect(issue.isOpen, isTrue);
      expect(issue.isAcknowledged, isFalse);
      expect(issue.humanSeverityTitle, 'Recommended Check');
      expect(issue.resourceType, 'TRANSACTION');
      expect(issue.resourceId, '909');
      expect(issue.details?['pocketId'], 12);
      expect(issue.events.length, 1);
      expect(issue.events.first.action, 'DETECTED');
      expect(issue.humanAdvice, contains('complete monthly analytics'));
    });

    test('DataQualityIssue correctly handles duplicate transaction context and advice', () {
      final json = {
        'id': 102,
        'issueCode': 'TX_POSSIBLE_DUPLICATE',
        'severity': 'HIGH',
        'status': 'OPEN',
        'scopeType': 'USER',
        'scopeId': 5,
        'title': 'Potential Duplicate Transaction',
        'description': 'Identical amount charged twice in 24 hours.',
        'firstDetectedAt': '2026-10-24T11:00:00Z',
        'lastDetectedAt': '2026-10-24T11:00:00Z',
        'createTime': '2026-10-24T11:00:00Z',
      };

      final issue = DataQualityIssue.fromMap(json);

      expect(issue.severity, DataQualitySeverity.high);
      expect(issue.severityColor, Colors.deepOrangeAccent);
      expect(issue.humanAdvice, contains('safely dismiss'));
    });

    test('DataQualitySummary parses aggregation counts correctly', () {
      final summaryJson = {
        'openCount': 5,
        'criticalCount': 1,
        'highCount': 2,
        'mediumCount': 2,
        'lowCount': 0,
        'infoCount': 0,
        'resolvedCount': 14,
        'dismissedCount': 3,
        'lastCheckTime': '2026-10-24T12:30:00Z',
      };

      final summary = DataQualitySummary.fromMap(summaryJson);

      expect(summary.openCount, 5);
      expect(summary.totalActionable, 5);
      expect(summary.criticalCount, 1);
      expect(summary.highCount, 2);
      expect(summary.resolvedCount, 14);
      expect(summary.lastCheckTime?.year, 2026);
    });
  });
}
