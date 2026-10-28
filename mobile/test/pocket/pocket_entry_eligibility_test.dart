import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Map<String, dynamic> decision({
    bool eligible = true,
    bool granted = true,
    String capability = 'transactions:write',
    List<String> types = const ['income', 'expense'],
    String role = 'custom writer',
  }) => {
    'eligible': eligible,
    'roleId': 7,
    'roleName': role,
    'capability': capability,
    'capabilityGranted': granted,
    'allowedTransactionTypes': types,
    'pocket': {
      'id': 42,
      'name': 'Shared account',
      'type': 'bank',
      'balance': 100,
      'currency': 'IDR',
      'is_shared': true,
      'member_count': 3,
    },
  };

  bool permits(Map<String, dynamic> data) => PocketEntryEligibility.fromJson(
    data,
  ).permits(pocketId: '42', transactionType: 'expense', currency: 'IDR');

  test(
    'owner and explicitly authorized shared writer can enter transactions',
    () {
      expect(permits(decision(role: 'owner')), isTrue);
      final shared = PocketEntryEligibility.fromJson(decision());
      expect(shared.pocket!.isShared, isTrue);
      expect(shared.roleId, '7');
      expect(permits(decision()), isTrue);
    },
  );

  test('viewer, denied, revoked and unknown decisions fail closed', () {
    expect(permits(decision(granted: false, role: 'viewer')), isFalse);
    expect(permits(decision(eligible: false)), isFalse);
    expect(permits(decision(capability: 'transactions:read')), isFalse);
    expect(permits({}), isFalse);
    expect(permits({...decision(), 'pocket': null}), isFalse);
    expect(permits({...decision(), 'capabilityGranted': null}), isFalse);
  });

  test('currency, pocket identity and transaction type must match', () {
    final access = PocketEntryEligibility.fromJson(decision());
    expect(
      access.permits(
        pocketId: '42',
        transactionType: 'expense',
        currency: 'USD',
      ),
      isFalse,
    );
    expect(
      access.permits(
        pocketId: '99',
        transactionType: 'expense',
        currency: 'IDR',
      ),
      isFalse,
    );
    expect(
      access.permits(
        pocketId: '42',
        transactionType: 'transfer',
        currency: 'IDR',
      ),
      isFalse,
    );
    expect(permits(decision(types: [])), isFalse);
  });

  test('persistence retains shared safety metadata, not authorization', () {
    final pocket = PocketEntryEligibility.fromJson(decision()).pocket!;
    final map = pocket.toMap(userId: 'account-a');
    expect(map['is_shared'], 1);
    expect(map['member_count'], 3);
    final restored = Pocket.fromMap(map);
    expect(restored.isShared, isTrue);
    expect(restored.memberCount, 3);
    expect(restored.toJson()['is_shared'], isTrue);
    expect(restored.copyWith(balance: 200).isShared, isTrue);
    expect(map.containsKey('capabilityGranted'), isFalse);
    expect(
      PocketEntryEligibility.fromJson(restored.toJson()).eligible,
      isFalse,
    );
  });
  test(
    'local repository retains shared markers with account isolation',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      await AppDatabase().initInMemory();
      addTearDown(() => AppDatabase().close());
      final repository = LocalPocketRepository();
      final pocket = PocketEntryEligibility.fromJson(decision()).pocket!;
      await repository.saveAllPockets([pocket], 'account-a');
      final restored = await repository.getPocketById('42', 'account-a');
      expect(restored!.isShared, isTrue);
      expect(restored.memberCount, 3);
      expect(await repository.getPocketById('42', 'account-b'), isNull);
      final db = await AppDatabase().database;
      expect(await db.query('sync_outbox'), isEmpty);
    },
  );
}
