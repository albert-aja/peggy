import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/simulation_scenario.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/domain/models/future_projection.dart';
import 'package:peggy/domain/repositories/pocket_repository.dart';
import 'package:peggy/domain/services/future_planner_data_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/screens/future_planner_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows future estimate quality, balance, and empty plans', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final pocketService = PocketService(
      repository: _FakePocketRepository(),
      api: _FakePocketApi(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FuturePlannerScreen(
          dataService: _FakePlannerData(),
          pocketService: pocketService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Future Planner'), findsOneWidget);
    expect(find.text('Illustrative example'), findsOneWidget);
    expect(find.textContaining('12.000.000'), findsWidgets);
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('No active plans'), findsOneWidget);
  });
}

class _FakePlannerData implements FuturePlannerDataService {
  @override
  Future<FutureBalanceProjection> project({
    required DateTime targetDate,
    String? pocketId,
    double reserve = 0,
    SimulationScenario? scenario,
    DateTime? now,
  }) async {
    final start = now ?? DateTime.now();
    return FutureBalanceProjection(
      startDate: DateTime(start.year, start.month, start.day),
      targetDate: DateTime(targetDate.year, targetDate.month, targetDate.day),
      startingBalance: 12000000,
      reserve: reserve,
      expectedBalance: 12000000,
      balanceWithoutUncertainInflows: 12000000,
      expectedInflows: 0,
      expectedOutflows: 0,
      availableAfterReserve: 12000000 - reserve,
      dataQuality: ProjectionDataQuality.illustrative,
      events: const [],
      timeline: [
        ProjectedBalancePoint(
          date: DateTime(start.year, start.month, start.day),
          expectedBalance: 12000000,
          balanceWithoutUncertainInflows: 12000000,
        ),
      ],
      warnings: const ['Test sample balances only.'],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePocketApi implements ApiDataService {
  @override
  Future<List<Map<String, dynamic>>> getPockets() async => [];

  @override
  Future<List<Map<String, dynamic>>> getSubpockets(dynamic pocketId) async =>
      [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePocketRepository implements IPocketRepository {
  @override
  Future<List<Pocket>> getPockets(String userId) async => [];

  @override
  Future<List<Subpocket>> getSubpockets(String pocketId) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
