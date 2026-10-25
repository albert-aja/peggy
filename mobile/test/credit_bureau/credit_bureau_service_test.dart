import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/models/credit_score_report.dart';
import 'package:peggy/domain/services/credit_bureau_service.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'API_BASE_URL=http://localhost:8080\nSUPABASE_URL=http://localhost:54321\nSUPABASE_ANON_KEY=mock-key',
    );
  });

  group('CreditBureauService Unit Tests', () {
    late CreditBureauService service;

    setUp(() {
      service = CreditBureauService();
    });

    test('Calculates valid baseline credit report within 300-850 range', () async {
      final report = await service.calculateCreditScoreReport();

      expect(report.overallScore, greaterThanOrEqualTo(300));
      expect(report.overallScore, lessThanOrEqualTo(850));
      expect(report.baseScore, equals(300.0));
      expect(report.accumulatedPoints, greaterThanOrEqualTo(0.0));
      expect(report.accumulatedPoints, lessThanOrEqualTo(550.0));
      expect(report.tier, isNotNull);
      expect(report.slikEquivalent, isNotEmpty);
    });

    test('All 5 pillars adhere to theoretical weights and max point bounds', () async {
      final report = await service.calculateCreditScoreReport();

      // Pillar 1: Payment History (35%)
      expect(report.paymentHistory.weightPct, equals(0.35));
      expect(report.paymentHistory.maxPoints, equals(192.5));
      expect(report.paymentHistory.earnedPoints, inInclusiveRange(0.0, 192.5));

      // Pillar 2: DTI & Utilization (30%)
      expect(report.amountsOwedDti.weightPct, equals(0.30));
      expect(report.amountsOwedDti.maxPoints, equals(165.0));
      expect(report.amountsOwedDti.earnedPoints, inInclusiveRange(0.0, 165.0));

      // Pillar 3: Liquidity Runway (15%)
      expect(report.liquidityRunway.weightPct, equals(0.15));
      expect(report.liquidityRunway.maxPoints, equals(82.5));
      expect(report.liquidityRunway.earnedPoints, inInclusiveRange(0.0, 82.5));

      // Pillar 4: Account Age & Longevity (15%)
      expect(report.accountAge.weightPct, equals(0.15));
      expect(report.accountAge.maxPoints, equals(82.5));
      expect(report.accountAge.earnedPoints, inInclusiveRange(0.0, 82.5));

      // Pillar 5: Portfolio Mix (5%)
      expect(report.portfolioMix.weightPct, equals(0.05));
      expect(report.portfolioMix.maxPoints, equals(27.5));
      expect(report.portfolioMix.earnedPoints, inInclusiveRange(0.0, 27.5));

      // Sum of max points equals 550
      final totalMax = report.paymentHistory.maxPoints +
          report.amountsOwedDti.maxPoints +
          report.liquidityRunway.maxPoints +
          report.accountAge.maxPoints +
          report.portfolioMix.maxPoints;
      expect(totalMax, equals(550.0));
    });

    test('Rating tiers map correctly across score boundaries', () {
      expect(CreditRatingTierX.fromScore(820), equals(CreditRatingTier.exceptional));
      expect(CreditRatingTierX.fromScore(800), equals(CreditRatingTier.exceptional));
      expect(CreditRatingTierX.fromScore(770), equals(CreditRatingTier.veryGood));
      expect(CreditRatingTierX.fromScore(740), equals(CreditRatingTier.veryGood));
      expect(CreditRatingTierX.fromScore(700), equals(CreditRatingTier.good));
      expect(CreditRatingTierX.fromScore(670), equals(CreditRatingTier.good));
      expect(CreditRatingTierX.fromScore(620), equals(CreditRatingTier.fair));
      expect(CreditRatingTierX.fromScore(580), equals(CreditRatingTier.fair));
      expect(CreditRatingTierX.fromScore(520), equals(CreditRatingTier.poor));
      expect(CreditRatingTierX.fromScore(300), equals(CreditRatingTier.poor));
    });

    test('What-If: simulated late payments significantly penalize credit score', () async {
      final baseline = await service.calculateCreditScoreReport();
      final simulated = await service.calculateCreditScoreReport(
        simulatedAdditionalLatePayments: 3,
        isSimulation: true,
      );

      expect(simulated.isSimulatedScenario, isTrue);
      expect(simulated.overallScore, lessThan(baseline.overallScore));
      expect(simulated.paymentHistory.earnedPoints, lessThan(baseline.paymentHistory.earnedPoints));
      expect(simulated.riskFactors, isNotEmpty);
    });

    test('What-If: reducing monthly debt enhances DTI score and overall score', () async {
      final highDebt = await service.calculateCreditScoreReport(
        customMonthlyDebt: 8000000.0,
        customIncome: 10000000.0,
        isSimulation: true,
      );

      final reducedDebt = await service.calculateCreditScoreReport(
        customMonthlyDebt: 1500000.0,
        customIncome: 10000000.0,
        isSimulation: true,
      );

      expect(reducedDebt.amountsOwedDti.earnedPoints, greaterThan(highDebt.amountsOwedDti.earnedPoints));
      expect(reducedDebt.overallScore, greaterThan(highDebt.overallScore));
      expect(reducedDebt.dtiRatioPct, equals(15.0));
    });

    test('Generates 6-month historical progression snapshots', () async {
      final report = await service.calculateCreditScoreReport();

      expect(report.scoreHistory.length, equals(6));
      expect(report.scoreHistory.last.score, equals(report.overallScore));
      for (final s in report.scoreHistory) {
        expect(s.score, inInclusiveRange(300, 850));
      }
    });

    test('Produces actionable credit tips with projected point boosts', () async {
      final report = await service.calculateCreditScoreReport();

      expect(report.actionableTips, isNotEmpty);
      for (final tip in report.actionableTips) {
        expect(tip.projectedPointGain, greaterThan(0));
        expect(tip.title, isNotEmpty);
        expect(tip.actionLabel, isNotEmpty);
      }
    });
  });
}
