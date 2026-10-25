import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/services/step_up_auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StepUpAuthService Unit Tests', () {
    late StepUpAuthService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        StepUpAuthService.keyStepUpEnabled: true,
        StepUpAuthService.keyThresholdAmount: 5000000.0,
        StepUpAuthService.keyAllowPinFallback: true,
        StepUpAuthService.keyAuditRecords: <String>[],
      });

      service = StepUpAuthService();
      await service.initialize();
    });

    test('Initializes with default or stored preferences', () {
      expect(service.isStepUpEnabled, isTrue);
      expect(service.thresholdAmount, 5000000.0);
      expect(service.allowPinFallback, isTrue);
      expect(service.auditRecords, isEmpty);
    });

    test('isStepUpRequiredForAmount evaluates threshold correctly', () {
      // Below threshold (Rp 4.999.999) -> false
      expect(service.isStepUpRequiredForAmount(4999999.0), isFalse);

      // Exactly at threshold (Rp 5.000.000) -> true
      expect(service.isStepUpRequiredForAmount(5000000.0), isTrue);

      // Above threshold (Rp 15.000.000) -> true
      expect(service.isStepUpRequiredForAmount(15000000.0), isTrue);
    });

    test('Disabling step-up bypasses requirement for any amount', () async {
      await service.setStepUpEnabled(false);
      expect(service.isStepUpEnabled, isFalse);

      expect(service.isStepUpRequiredForAmount(100000000.0), isFalse);
    });

    test('Updating threshold changes the boundary amount', () async {
      await service.setThresholdAmount(10000000.0); // Rp 10.000.000
      expect(service.thresholdAmount, 10000000.0);

      expect(service.isStepUpRequiredForAmount(8000000.0), isFalse);
      expect(service.isStepUpRequiredForAmount(10000000.0), isTrue);
      expect(service.isStepUpRequiredForAmount(12000000.0), isTrue);
    });

    test('formatAmount formats currency in IDR format', () {
      final formatted = StepUpAuthService.formatAmount(5000000.0);
      expect(formatted.contains('5.000.000') || formatted.contains('5,000,000'), isTrue);
      expect(formatted.contains('Rp'), isTrue);
    });

    test('Recording audit items prepends history and limits size to 50', () async {
      final record = StepUpAuthRecord(
        id: 'rec-001',
        timestamp: DateTime(2026, 10, 23, 14, 30),
        amount: 7500000.0,
        actionDescription: 'Transfer to Savings Pocket',
        method: 'BIOMETRIC',
        isSuccess: true,
      );

      await service.recordAudit(record);
      expect(service.auditRecords.length, 1);
      expect(service.auditRecords.first.id, 'rec-001');
      expect(service.auditRecords.first.amount, 7500000.0);
      expect(service.auditRecords.first.isSuccess, isTrue);

      // Record 60 more items to test truncation at 50
      for (int i = 0; i < 60; i++) {
        await service.recordAudit(
          StepUpAuthRecord(
            id: 'rec-$i',
            timestamp: DateTime.now(),
            amount: 6000000.0 + i,
            actionDescription: 'Transaction #$i',
            method: 'PIN_FALLBACK',
            isSuccess: i % 2 == 0,
          ),
        );
      }

      expect(service.auditRecords.length, 50);

      // Clear history
      await service.clearAuditLogs();
      expect(service.auditRecords, isEmpty);
    });

    test('StepUpAuthRecord JSON serialization and deserialization', () {
      final now = DateTime(2026, 10, 23, 15, 0, 0);
      final record = StepUpAuthRecord(
        id: 'rec-test',
        timestamp: now,
        amount: 12000000.0,
        actionDescription: 'MacBook Pro Purchase',
        method: 'BIOMETRIC',
        isSuccess: true,
        failureReason: null,
      );

      final json = record.toJson();
      expect(json['id'], 'rec-test');
      expect(json['amount'], 12000000.0);
      expect(json['actionDescription'], 'MacBook Pro Purchase');
      expect(json['method'], 'BIOMETRIC');
      expect(json['isSuccess'], isTrue);

      final reconstructed = StepUpAuthRecord.fromJson(json);
      expect(reconstructed.id, record.id);
      expect(reconstructed.amount, record.amount);
      expect(reconstructed.actionDescription, record.actionDescription);
      expect(reconstructed.method, record.method);
      expect(reconstructed.isSuccess, record.isSuccess);
    });

    test('Default threshold presets contains expected standard options', () {
      expect(StepUpAuthService.defaultThresholdPresets, contains(1000000.0));
      expect(StepUpAuthService.defaultThresholdPresets, contains(5000000.0));
      expect(StepUpAuthService.defaultThresholdPresets, contains(10000000.0));
    });
  });
}
