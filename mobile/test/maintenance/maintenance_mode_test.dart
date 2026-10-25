import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/maintenance_mode_info.dart';
import 'package:peggy/domain/services/maintenance_mode_service.dart';
import 'package:peggy/core/network/maintenance_interceptor.dart';
import 'package:peggy/presentation/widgets/maintenance_banner.dart';

class _TestErrorHandler extends ErrorInterceptorHandler {
  DioException? errorPassed;

  @override
  void next(DioException err) {
    errorPassed = err;
  }
}

void main() {
  group('MaintenanceModeInfo Model Tests', () {
    test('Parses from full JSON payload correctly', () {
      final json = {
        'enabled': true,
        'title': 'Core Infrastructure Upgrade',
        'bannerMessage': 'We are upgrading our ledger databases.',
        'startTime': 1729700000000,
        'estimatedEndTime': DateTime.now().add(const Duration(minutes: 45)).millisecondsSinceEpoch,
        'updatedAt': 1729700000000,
        'updatedBy': 'admin-albert',
      };

      final info = MaintenanceModeInfo.fromJson(json);

      expect(info.enabled, isTrue);
      expect(info.title, 'Core Infrastructure Upgrade');
      expect(info.bannerMessage, 'We are upgrading our ledger databases.');
      expect(info.updatedBy, 'admin-albert');
      expect(info.remainingMinutes, greaterThanOrEqualTo(44));
      expect(info.isExpired, isFalse);
    });

    test('Serializes to JSON and deserializes back faithfully', () {
      final original = MaintenanceModeInfo(
        enabled: true,
        title: 'Security Patching',
        bannerMessage: 'Routine hardware security update.',
        startTime: DateTime.fromMillisecondsSinceEpoch(1729700000000),
        estimatedEndTime: DateTime.fromMillisecondsSinceEpoch(1729703600000),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(1729700000000),
        updatedBy: 'SEC-OPS',
      );

      final json = original.toJson();
      final reconstructed = MaintenanceModeInfo.fromJson(json);

      expect(reconstructed.enabled, original.enabled);
      expect(reconstructed.title, original.title);
      expect(reconstructed.bannerMessage, original.bannerMessage);
      expect(reconstructed.updatedBy, original.updatedBy);
    });

    test('Default values applied if fields missing', () {
      final info = MaintenanceModeInfo.fromJson({});
      expect(info.enabled, isFalse);
      expect(info.title, isNotEmpty);
      expect(info.bannerMessage, isNotEmpty);
    });
  });

  group('MaintenanceModeService Tests', () {
    late MaintenanceModeService service;

    setUp(() {
      service = MaintenanceModeService();
      service.clear();
    });

    tearDown(() {
      service.clear();
    });

    test('Initial state is inactive', () {
      expect(service.isMaintenanceActive, isFalse);
      expect(service.currentInfo, isNull);
    });

    test('updateFromPayload activates maintenance mode and notifies listeners', () {
      bool notified = false;
      service.activeMaintenanceNotifier.addListener(() {
        notified = true;
      });

      final payload = {
        'code': 503,
        'message': 'System Under Maintenance',
        'data': {
          'maintenance': true,
          'title': 'Emergency Node Rebalance',
          'bannerMessage': 'All mobile nodes undergoing synchronization.',
        }
      };

      service.updateFromPayload(payload);

      expect(notified, isTrue);
      expect(service.isMaintenanceActive, isTrue);
      expect(service.currentInfo?.title, 'Emergency Node Rebalance');
      expect(service.currentInfo?.bannerMessage, 'All mobile nodes undergoing synchronization.');
    });

    test('clear() deactivates maintenance mode', () {
      service.setMaintenance(const MaintenanceModeInfo(
        enabled: true,
        title: 'Temp',
        bannerMessage: 'Msg',
      ));
      expect(service.isMaintenanceActive, isTrue);

      service.clear();
      expect(service.isMaintenanceActive, isFalse);
      expect(service.currentInfo, isNull);
    });
  });

  group('MaintenanceInterceptor Tests', () {
    late MaintenanceModeService service;
    late MaintenanceInterceptor interceptor;

    setUp(() {
      service = MaintenanceModeService();
      service.clear();
      interceptor = MaintenanceInterceptor(service: service);
    });

    test('Captures 503 with maintenance payload and updates service', () {
      final dio = Dio();
      dio.interceptors.add(interceptor);

      final requestOptions = RequestOptions(path: '/api/pockets');
      final response = Response(
        requestOptions: requestOptions,
        statusCode: 503,
        data: {
          'code': 503,
          'message': 'System Under Maintenance',
          'data': {
            'maintenance': true,
            'title': 'Interceptor Test Title',
            'bannerMessage': 'Captured by Dio interceptor successfully.',
          }
        },
      );

      final dioError = DioException(
        requestOptions: requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
      );

      final handler = _TestErrorHandler();
      interceptor.onError(dioError, handler);

      expect(handler.errorPassed, equals(dioError));
      expect(service.isMaintenanceActive, isTrue);
      expect(service.currentInfo?.title, 'Interceptor Test Title');
      expect(service.currentInfo?.bannerMessage, 'Captured by Dio interceptor successfully.');
    });
  });

  group('Maintenance Widgets Tests', () {
    testWidgets('MaintenanceBanner renders title, message and button', (tester) async {
      final info = MaintenanceModeInfo(
        enabled: true,
        title: 'Critical DB Rebuild',
        bannerMessage: 'Balances temporarily frozen during migration.',
        estimatedEndTime: DateTime.now().add(const Duration(minutes: 30)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MaintenanceBanner(info: info),
          ),
        ),
      );

      expect(find.text('Critical DB Rebuild'), findsOneWidget);
      expect(find.text('Balances temporarily frozen during migration.'), findsOneWidget);
      expect(find.text('Details'), findsOneWidget);
      expect(find.byIcon(Icons.build_circle_rounded), findsOneWidget);
    });

    testWidgets('MaintenanceGate reacts dynamically to MaintenanceModeService updates', (tester) async {
      final service = MaintenanceModeService();
      service.clear();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MaintenanceGate(
              child: Container(key: const Key('child_screen')),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('child_screen')), findsOneWidget);
      expect(find.byType(MaintenanceBanner), findsNothing);

      // Now trigger maintenance
      service.setMaintenance(const MaintenanceModeInfo(
        enabled: true,
        title: 'Live Outage',
        bannerMessage: 'Gateway undergoing routine restart.',
      ));

      await tester.pumpAndSettle();

      expect(find.byKey(const Key('child_screen')), findsOneWidget);
      expect(find.byType(MaintenanceBanner), findsOneWidget);
      expect(find.text('Live Outage'), findsOneWidget);

      // Clear maintenance
      service.clear();
      await tester.pumpAndSettle();
      expect(find.byType(MaintenanceBanner), findsNothing);
    });
  });
}
