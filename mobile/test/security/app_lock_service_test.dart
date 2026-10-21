import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/services/app_lock_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppLockService Unit Tests', () {
    late AppLockService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        AppLockService.keyAppLockEnabled: true,
        AppLockService.keyTimeoutSeconds: 60,
        AppLockService.keyPrivacyBlurEnabled: true,
        AppLockService.keyBiometricEnabled: true,
      });

      service = AppLockService();
      await service.initialize();
      service.unlock();
    });

    test('Initializes with stored or default preferences', () {
      expect(service.isAppLockEnabled, isTrue);
      expect(service.timeoutSeconds, 60);
      expect(service.isPrivacyBlurEnabled, isTrue);
      expect(service.isBiometricEnabled, isTrue);
      expect(service.isLocked, isFalse);
      expect(service.isPrivacyShieldActive, isFalse);
    });

    test('Activates privacy shield when backgrounded with active session', () {
      service.onAppBackgrounded(hasActiveSession: true);
      expect(service.isPrivacyShieldActive, isTrue);

      // Resumed without lock timeout triggers deactivation of shield
      service.onAppResumed(hasActiveSession: true);
      expect(service.isPrivacyShieldActive, isFalse);
      expect(service.isLocked, isFalse);
    });

    test('Immediate lock timeout (0 seconds) triggers lock upon resume', () async {
      await service.setTimeoutSeconds(0);
      expect(service.timeoutSeconds, 0);

      service.onAppBackgrounded(hasActiveSession: true);
      expect(service.isPrivacyShieldActive, isTrue);

      service.onAppResumed(hasActiveSession: true);
      expect(service.isLocked, isTrue);
      expect(service.isPrivacyShieldActive, isTrue);

      // Explicit unlock
      service.unlock();
      expect(service.isLocked, isFalse);
      expect(service.isPrivacyShieldActive, isFalse);
    });

    test('lockNow() locks the app immediately', () {
      service.lockNow();
      expect(service.isLocked, isTrue);
      expect(service.isPrivacyShieldActive, isTrue);

      service.unlock();
      expect(service.isLocked, isFalse);
    });

    test('Temporary action bypass prevents auto-locking during camera or file picker', () async {
      await service.setTimeoutSeconds(0); // Immediate lock configured

      service.pauseLockForTemporaryAction();
      service.onAppBackgrounded(hasActiveSession: true);
      service.onAppResumed(hasActiveSession: true);

      // Should NOT be locked because it was bypassed for external action
      expect(service.isLocked, isFalse);
    });

    test('formatTimeout provides human-readable labels', () {
      expect(AppLockService.formatTimeout(0), 'Immediately');
      expect(AppLockService.formatTimeout(60), 'After 1 minute');
      expect(AppLockService.formatTimeout(300), 'After 5 minutes');
      expect(AppLockService.formatTimeout(900), 'After 15 minutes');
      expect(AppLockService.formatTimeout(-1), 'Never');
    });

    test('Updates and persists preferences', () async {
      await service.setAppLockEnabled(false);
      expect(service.isAppLockEnabled, isFalse);

      await service.setPrivacyBlurEnabled(false);
      expect(service.isPrivacyBlurEnabled, isFalse);

      await service.setBiometricEnabled(false);
      expect(service.isBiometricEnabled, isFalse);

      await service.setTimeoutSeconds(300);
      expect(service.timeoutSeconds, 300);
    });
  });
}
