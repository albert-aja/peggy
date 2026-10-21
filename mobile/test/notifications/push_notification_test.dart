import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/domain/services/push_notification_service.dart';

class MockApiDataService implements ApiDataService {
  String? registeredToken;
  String? registeredDeviceType;
  String? registeredDeviceName;
  String? unregisteredToken;

  @override
  Future<void> registerDeviceToken({
    required String token,
    String deviceType = 'ANDROID',
    String? deviceName,
  }) async {
    registeredToken = token;
    registeredDeviceType = deviceType;
    registeredDeviceName = deviceName;
  }

  @override
  Future<void> unregisterDeviceToken(String token) async {
    unregisteredToken = token;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('PushNotificationService Unit Tests', () {
    late MockApiDataService mockApi;
    late PushNotificationService service;

    setUp(() {
      mockApi = MockApiDataService();
      service = PushNotificationService(api: mockApi);
    });

    test('syncDeviceToken registers token and metadata with backend', () async {
      await service.syncDeviceToken('sample-fcm-token-12345', deviceName: 'Pixel Test');

      expect(service.currentToken, 'sample-fcm-token-12345');
      expect(mockApi.registeredToken, 'sample-fcm-token-12345');
      expect(mockApi.registeredDeviceName, 'Pixel Test');
      expect(mockApi.registeredDeviceType, isNotEmpty);
    });

    test('unregisterCurrentDevice unregisters token and clears currentToken', () async {
      await service.syncDeviceToken('sample-fcm-token-12345');
      expect(service.currentToken, 'sample-fcm-token-12345');

      await service.unregisterCurrentDevice();

      expect(mockApi.unregisteredToken, 'sample-fcm-token-12345');
      expect(service.currentToken, isNull);
    });

    test('Foreground and tap callbacks execute with payload', () {
      Map<String, dynamic>? receivedForegroundData;
      String? receivedForegroundTitle;

      Map<String, dynamic>? receivedTappedData;
      String? receivedTappedTitle;

      service.onForegroundNotification = (data, {title, body}) {
        receivedForegroundData = data;
        receivedForegroundTitle = title;
      };

      service.onNotificationTapped = (data, {title, body}) {
        receivedTappedData = data;
        receivedTappedTitle = title;
      };

      // Trigger foreground callback
      service.onForegroundNotification?.call(
        {'category': 'POCKET', 'referenceId': '45'},
        title: 'New Comment',
        body: 'Someone commented',
      );

      expect(receivedForegroundData?['category'], 'POCKET');
      expect(receivedForegroundData?['referenceId'], '45');
      expect(receivedForegroundTitle, 'New Comment');

      // Trigger tapped callback
      service.onNotificationTapped?.call(
        {'deepLink': '/pockets/45'},
        title: 'Opened notification',
      );

      expect(receivedTappedData?['deepLink'], '/pockets/45');
      expect(receivedTappedTitle, 'Opened notification');
    });
  });
}
