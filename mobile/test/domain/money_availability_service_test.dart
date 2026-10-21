import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/domain/models/money_availability_summary.dart';
import 'package:peggy/domain/services/money_availability_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/scheduler_service.dart';

// Mock implementations for unit testing
class FakePocketService implements PocketService {
  final List<Pocket> _pockets;
  final Map<String, List<Subpocket>> _subpockets;

  FakePocketService(this._pockets, this._subpockets);

  @override
  List<Pocket> getAll() => List.unmodifiable(_pockets);

  @override
  Pocket? getPocketById(String id) =>
      _pockets.cast<Pocket?>().firstWhere((p) => p?.id == id, orElse: () => null);

  @override
  List<Subpocket> getAllSubpocketsCached(String pocketId) =>
      _subpockets[pocketId] ?? [];

  @override
  Future<void> initialize() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeSchedulerService implements SchedulerService {
  final List<RecurringTransaction> _testRules;

  FakeSchedulerService(this._testRules);

  @override
  List<RecurringTransaction> get rules => List.unmodifiable(_testRules);

  @override
  Future<void> loadRules() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('MoneyAvailabilityService Engine Tests', () {
    test('Calculates exact user prompt example: Rp 8M cash - Rp 2M bills - Rp 1.5M savings = Rp 4.5M safe', () async {
      // Pockets total Rp 8,000,000
      final pockets = [
        const Pocket(id: '1', name: 'BCA Checking', type: PocketType.bank, balance: 5000000.0),
        const Pocket(id: '2', name: 'Cash Wallet', type: PocketType.cash, balance: 2000000.0),
        const Pocket(id: '3', name: 'GoPay', type: PocketType.ewallet, balance: 1000000.0),
      ];

      // Reserved savings = Rp 1,500,000 (Goal + Savings envelope)
      final subpockets = {
        '1': [
          const Subpocket(
            id: 's1',
            pocketId: '1',
            name: 'Emergency Savings Fund',
            balance: 1000000.0,
            type: SubpocketType.savings,
          ),
          const Subpocket(
            id: 's2',
            pocketId: '1',
            name: 'Gadget Goal',
            balance: 500000.0,
            type: SubpocketType.goal,
          ),
        ],
      };

      // Upcoming bills = Rp 2,000,000 (Rent + WiFi, no overlapping envelopes)
      final now = DateTime.now();
      final rules = [
        RecurringTransaction(
          id: 'r1',
          title: 'Monthly Rent',
          amount: 1600000.0,
          type: 'expense',
          category: 'rent',
          frequency: RecurringFrequency.monthly,
          startDate: now.subtract(const Duration(days: 10)),
          nextExecutionDate: now.add(const Duration(days: 5)),
        ),
        RecurringTransaction(
          id: 'r2',
          title: 'Internet Indihome',
          amount: 400000.0,
          type: 'expense',
          category: 'internet',
          frequency: RecurringFrequency.monthly,
          startDate: now.subtract(const Duration(days: 10)),
          nextExecutionDate: now.add(const Duration(days: 12)),
        ),
      ];

      final service = MoneyAvailabilityService(
        pocketService: FakePocketService(pockets, subpockets),
        schedulerService: FakeSchedulerService(rules),
      );

      final summary = await service.recalculate(horizonDays: 30);

      expect(summary.totalEligibleCash, 8000000.0);
      expect(summary.totalReservedSavings, 1500000.0);
      expect(summary.totalUpcomingBills, 2000000.0);
      expect(summary.safeToSpend, 4500000.0);
      expect(summary.isDeficit, false);
      expect(summary.safeDailySpendRate, closeTo(4500000.0 / 30, 0.01));
    });

    test('Prevents double-counting when bill has an overlapping envelope', () async {
      // User has Rp 10,000,000 cash
      final pockets = [
        const Pocket(id: '1', name: 'BCA Checking', type: PocketType.bank, balance: 10000000.0),
      ];

      // User already allocated Rp 1,500,000 in an envelope named "Listrik PLN"
      final subpockets = {
        '1': [
          const Subpocket(
            id: 's_pln',
            pocketId: '1',
            name: 'Listrik PLN',
            balance: 1500000.0,
            type: SubpocketType.bill,
          ),
        ],
      };

      // Upcoming bill for PLN Electricity is Rp 2,000,000
      final now = DateTime.now();
      final rules = [
        RecurringTransaction(
          id: 'r_pln',
          title: 'PLN Electricity Bill',
          amount: 2000000.0,
          type: 'expense',
          category: 'electricity',
          frequency: RecurringFrequency.monthly,
          startDate: now,
          nextExecutionDate: now.add(const Duration(days: 7)),
        ),
      ];

      final service = MoneyAvailabilityService(
        pocketService: FakePocketService(pockets, subpockets),
        schedulerService: FakeSchedulerService(rules),
      );

      final summary = await service.recalculate(horizonDays: 30);

      // Total cash = 10M
      // Envelopes = 1.5M, Bill = 2.0M
      // Without deduplication, naive deduction = 1.5M + 2.0M = 3.5M -> safe = 6.5M
      // With our deduplication: overlap = 1.5M, net committed bills = max(1.5M, 2.0M) = 2.0M
      // Safe to spend = 10M - 2.0M = 8.0M!
      expect(summary.totalEligibleCash, 10000000.0);
      expect(summary.totalReservedBillEnvelopes, 1500000.0);
      expect(summary.totalUpcomingBills, 2000000.0);
      expect(summary.overlappingDeduplicationAmount, 1500000.0);
      expect(summary.netCommittedBills, 2000000.0);
      expect(summary.safeToSpend, 8000000.0);
    });

    test('Affordability check correctly flags safe, caution, and warning amounts', () async {
      final pockets = [
        const Pocket(id: '1', name: 'Main', type: PocketType.cash, balance: 5000000.0),
      ];
      final subpockets = {
        '1': [
          const Subpocket(
            id: 's1',
            pocketId: '1',
            name: 'Savings Reserve',
            balance: 1000000.0,
            type: SubpocketType.savings,
          ),
        ],
      };
      final now = DateTime.now();
      final rules = [
        RecurringTransaction(
          id: 'r1',
          title: 'WiFi',
          amount: 500000.0,
          type: 'expense',
          category: 'internet',
          frequency: RecurringFrequency.monthly,
          startDate: now,
          nextExecutionDate: now.add(const Duration(days: 3)),
        ),
      ];

      // Cash = 5M, Savings = 1M, Bill = 0.5M => Safe = 3.5M
      final service = MoneyAvailabilityService(
        pocketService: FakePocketService(pockets, subpockets),
        schedulerService: FakeSchedulerService(rules),
      );
      await service.recalculate();

      // 1. Expense Rp 2,000,000 is fully safe (within 3.5M)
      final res1 = service.checkAffordability(2000000.0);
      expect(res1.canAffordSafely, true);
      expect(res1.level, AffordabilityLevel.safe);

      // 2. Expense Rp 4,000,000 exceeds 3.5M by 500k, which dips into the 1M savings
      final res2 = service.checkAffordability(4000000.0);
      expect(res2.canAffordSafely, false);
      expect(res2.level, AffordabilityLevel.caution);
      expect(res2.warnings.first, contains('reserved savings'));

      // 3. Expense Rp 4,800,000 exceeds 3.5M by 1.3M, impairing savings AND upcoming bills
      final res3 = service.checkAffordability(4800000.0);
      expect(res3.canAffordSafely, false);
      expect(res3.level, AffordabilityLevel.warning);
      expect(res3.warnings.first, contains('upcoming bills'));
    });
  });
}
