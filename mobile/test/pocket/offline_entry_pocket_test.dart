import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/offline_entry_pocket_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

PocketEntryEligibility _decision({
  required String id,
  bool shared = false,
  bool eligible = true,
  String? roleId,
  String roleName = 'owner',
  String currency = 'IDR',
}) => PocketEntryEligibility(
  eligible: eligible,
  roleId: roleId,
  roleName: roleName,
  capability: 'transactions:write',
  capabilityGranted: eligible,
  allowedTransactionTypes: const ['income', 'expense', 'transfer'],
  pocket: Pocket(
    id: id,
    name: 'P$id',
    type: PocketType.cash,
    balance: 0,
    currency: currency,
    isShared: shared,
    memberCount: shared ? 2 : 1,
  ),
);

DioException _dio(DioExceptionType type, {int? status}) => DioException(
  requestOptions: RequestOptions(path: '/pockets/entry-eligible'),
  type: type,
  response: status == null
      ? null
      : Response(
          requestOptions: RequestOptions(path: '/pockets/entry-eligible'),
          statusCode: status,
        ),
);

void main() {
  const cache = OfflineEntryPocketCache();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('EntryEligibilityFailure classification', () {
    test('only transport failures without a response are unreachable', () {
      for (final type in [
        DioExceptionType.connectionError,
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        expect(
          EntryEligibilityFailure.fromDio(_dio(type), 'x').serverUnreachable,
          isTrue,
          reason: type.name,
        );
      }
      for (final type in [
        DioExceptionType.cancel,
        DioExceptionType.badCertificate,
        DioExceptionType.unknown,
      ]) {
        final failure = EntryEligibilityFailure.fromDio(_dio(type), 'x');
        expect(failure.serverUnreachable, isFalse, reason: type.name);
        expect(failure.kind, EntryEligibilityFailureKind.error);
      }
    });

    test('explicit server answers are denial or error, never offline', () {
      for (final status in [401, 403, 404]) {
        final failure = EntryEligibilityFailure.fromDio(
          _dio(DioExceptionType.badResponse, status: status),
          'x',
        );
        expect(failure.explicitDenial, isTrue);
        expect(failure.serverUnreachable, isFalse);
        expect(failure.statusCode, status);
      }
      for (final status in [400, 409, 500, 503]) {
        final failure = EntryEligibilityFailure.fromDio(
          _dio(DioExceptionType.badResponse, status: status),
          'x',
        );
        expect(failure.kind, EntryEligibilityFailureKind.error);
        expect(failure.serverUnreachable, isFalse);
      }
      // A response attached to a timeout still counts as a server answer.
      expect(
        EntryEligibilityFailure.fromDio(
          _dio(DioExceptionType.receiveTimeout, status: 403),
          'x',
        ).serverUnreachable,
        isFalse,
      );
    });
  });

  group('OfflineEntryPocketCache', () {
    test('caches only verified non-shared owner pockets', () async {
      await cache.replaceFromVerifiedList('user-a', [
        _decision(id: '1'),
        _decision(id: '2', shared: true),
        _decision(id: '3', roleId: '9', roleName: 'writer', shared: true),
        _decision(id: '4', roleId: '9', roleName: 'owner'),
        _decision(id: '5', eligible: false),
      ]);
      final offline = await cache.load('user-a');
      expect(offline.map((p) => p.id), ['1']);
    });

    test('snapshot is profile scoped and replaced wholesale', () async {
      await cache.replaceFromVerifiedList('user-a', [
        _decision(id: '1'),
        _decision(id: '2'),
      ]);
      expect(await cache.load('user-b'), isEmpty);
      await cache.replaceFromVerifiedList('user-a', [_decision(id: '2')]);
      expect((await cache.load('user-a')).map((p) => p.id), ['2']);
    });

    test('explicit denial forgets a pocket and clear removes all', () async {
      await cache.replaceFromVerifiedList('user-a', [
        _decision(id: '1'),
        _decision(id: '2'),
      ]);
      await cache.forget('user-a', '1');
      expect((await cache.load('user-a')).map((p) => p.id), ['2']);
      await cache.clear('user-a');
      expect(await cache.load('user-a'), isEmpty);
    });

    test('snapshot keys are excluded from app-managed backup', () {
      expect(
        OfflineEntryPocketCache.isBackupExcludedKey(
          OfflineEntryPocketCache.keyFor('user-a'),
        ),
        isTrue,
      );
      expect(
        OfflineEntryPocketCache.isBackupExcludedKey('recent_pocket_id'),
        isFalse,
      );
    });

    test('corrupt snapshot fails closed to no offline pockets', () async {
      SharedPreferences.setMockInitialValues({
        OfflineEntryPocketCache.keyFor('user-a'): '{not json',
      });
      expect(await cache.load('user-a'), isEmpty);
    });

    test('tampered shared entries are never loaded', () async {
      SharedPreferences.setMockInitialValues({
        OfflineEntryPocketCache.keyFor('user-a'):
            '[{"id":"7","name":"S","type":"cash","balance":0,'
            '"currency":"IDR","is_shared":true,"member_count":3}]',
      });
      expect(await cache.load('user-a'), isEmpty);
    });

    test('offline permit requires cached pocket, currency and type', () {
      final offline = [_decision(id: '1').pocket!];
      bool permits(String id, String type, String currency) =>
          OfflineEntryPocketCache.permitsOffline(
            offline,
            pocketId: id,
            transactionType: type,
            currency: currency,
          );
      expect(permits('1', 'expense', 'IDR'), isTrue);
      expect(permits('1', 'income', 'IDR'), isTrue);
      expect(permits('1', 'expense', 'USD'), isFalse);
      expect(permits('1', 'transfer', 'IDR'), isFalse);
      expect(permits('2', 'expense', 'IDR'), isFalse);
      expect(
        OfflineEntryPocketCache.permitsOffline(
          [_decision(id: '8', shared: true).pocket!],
          pocketId: '8',
          transactionType: 'expense',
          currency: 'IDR',
        ),
        isFalse,
      );
    });
  });
}
