import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:peggy/data/models/credit_score_report.dart';
import 'package:peggy/domain/services/credit_bureau_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/credit_score_screen.dart';
import 'package:peggy/presentation/widgets/credit_score_card.dart';

CreditScoreReport createMockReport({int score = 785}) {
  final tier = CreditRatingTierX.fromScore(score);
  return CreditScoreReport(
    overallScore: score,
    tier: tier,
    slikEquivalent: tier.slikKolektibilitas,
    baseScore: 300.0,
    accumulatedPoints: (score - 300).toDouble(),
    paymentHistory: const CreditPillarScore(
      id: 'payment_history',
      title: 'Payment Timeliness & History',
      weightPct: 0.35,
      maxPoints: 192.5,
      earnedPoints: 185.0,
      normalizedScore: 0.96,
      status: 'Flawless',
      metricSummary: '98.5% on-time settlement',
      detail: 'Zero overdue obligations recorded.',
    ),
    amountsOwedDti: const CreditPillarScore(
      id: 'amounts_owed_dti',
      title: 'Debt-to-Income & Utilization',
      weightPct: 0.30,
      maxPoints: 165.0,
      earnedPoints: 152.0,
      normalizedScore: 0.92,
      status: 'Healthy (18% DTI)',
      metricSummary: '18.2% DTI ratio',
      detail: 'Monthly debt commitments well within safe thresholds.',
    ),
    liquidityRunway: const CreditPillarScore(
      id: 'liquidity_runway',
      title: 'Liquidity Reserves & Buffer',
      weightPct: 0.15,
      maxPoints: 82.5,
      earnedPoints: 75.0,
      normalizedScore: 0.91,
      status: 'Adequate (4.5 months)',
      metricSummary: '4.5 months survival runway',
      detail: 'Strong emergency buffer across verified pockets.',
    ),
    accountAge: const CreditPillarScore(
      id: 'account_age',
      title: 'Credit Age & Record Longevity',
      weightPct: 0.15,
      maxPoints: 82.5,
      earnedPoints: 65.0,
      normalizedScore: 0.78,
      status: 'Established (5 months)',
      metricSummary: '150 days history • 85 records',
      detail: 'Consistent financial auditing record.',
    ),
    portfolioMix: const CreditPillarScore(
      id: 'portfolio_mix',
      title: 'Financial Portfolio Diversity',
      weightPct: 0.05,
      maxPoints: 27.5,
      earnedPoints: 25.0,
      normalizedScore: 0.91,
      status: 'Well-Diversified',
      metricSummary: '3 pocket types • 4 accounts',
      detail: 'Active multi-instrument financial allocation.',
    ),
    monthlyIncome: 12000000.0,
    monthlyDebtObligations: 2200000.0,
    dtiRatioPct: 18.3,
    totalLiquidReserves: 25000000.0,
    monthlyExpenseBurn: 5500000.0,
    runwayMonths: 4.5,
    onTimePaymentRatePct: 98.5,
    activeLedgerDays: 150,
    totalTransactionsLogged: 85,
    distinctPocketCount: 3,
    positiveFactors: const [
      'High payment punctuality on all recorded bills & obligations',
      'Low debt-to-income ratio (18.3%) leaves ample financial headroom',
      'Healthy liquid cushion (4.5 months of living expenses)',
    ],
    riskFactors: const [],
    actionableTips: const [
      CreditTip(
        id: 'tip_reduce_dti',
        title: 'Pay Down Rp 1.500.000 in Recurring Debt',
        description: 'Lowering your monthly debt commitments provides additional buffer.',
        projectedPointGain: 18,
        actionLabel: 'View Commitments',
      ),
    ],
    scoreHistory: [
      CreditScoreSnapshot(date: DateTime(2026, 5, 1), score: 740, note: 'May Close'),
      CreditScoreSnapshot(date: DateTime(2026, 6, 1), score: 752, note: 'Jun Close'),
      CreditScoreSnapshot(date: DateTime(2026, 7, 1), score: 760, note: 'Jul Close'),
      CreditScoreSnapshot(date: DateTime(2026, 8, 1), score: 771, note: 'Aug Close'),
      CreditScoreSnapshot(date: DateTime(2026, 9, 1), score: 778, note: 'Sep Close'),
      CreditScoreSnapshot(date: DateTime(2026, 10, 1), score: score, note: 'Current Rating'),
    ],
    evaluatedAt: DateTime(2026, 10, 24),
  );
}

class MockCreditBureauService implements CreditBureauService {
  @override
  Future<CreditScoreReport> calculateCreditScoreReport({
    double? customIncome,
    double? customMonthlyDebt,
    double? customLiquidSavings,
    int? simulatedAdditionalLatePayments,
    bool isSimulation = false,
  }) async {
    int score = 785;
    if (simulatedAdditionalLatePayments != null && simulatedAdditionalLatePayments > 0) {
      score -= (simulatedAdditionalLatePayments * 40);
    }
    if (customMonthlyDebt != null && customMonthlyDebt < 2000000) {
      score += 15;
    }
    return createMockReport(score: score.clamp(300, 850));
  }
}

Widget createTestableWidget(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
    ],
    child: MaterialApp(
      home: child,
    ),
  );
}

void main() {
  late MockCreditBureauService mockBureau;

  setUp(() {
    mockBureau = MockCreditBureauService();
  });

  group('CreditScoreScreen & CreditScoreCard Widget Tests', () {
    testWidgets('CreditScoreCard mounts and displays bureau score indicator', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(Scaffold(body: CreditScoreCard(bureauService: mockBureau))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Credit Bureau Score'), findsOneWidget);
      expect(find.text('FICO 300-850 & SLIK OJK'), findsOneWidget);
      expect(find.text('/ 850'), findsOneWidget);
      expect(find.text('785'), findsOneWidget);
    });

    testWidgets('CreditScoreScreen mounts successfully and displays analysis tab', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(CreditScoreScreen(bureauService: mockBureau)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Simulated Credit Bureau Score'), findsOneWidget);
      expect(find.text('Bureau Analysis'), findsOneWidget);
      expect(find.text('What-If Simulator'), findsOneWidget);
      expect(find.text('5 Foundation Credit Pillars'), findsOneWidget);
      expect(find.text('FICO Range 300 - 850'), findsOneWidget);
      expect(find.text('785'), findsWidgets);
    });

    testWidgets('Tapping What-If Simulator tab switches view and shows presets', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(CreditScoreScreen(bureauService: mockBureau)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final simTab = find.text('What-If Simulator');
      expect(simTab, findsOneWidget);

      await tester.tap(simTab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('What-If Bureau Simulation'), findsOneWidget);
      expect(find.text('Baseline Score'), findsOneWidget);
      expect(find.text('Projected Score'), findsOneWidget);
      expect(find.text('Pay Off Rp 2M Debt'), findsOneWidget);
      expect(find.text('+Rp 5M Emergency Cushion'), findsOneWidget);
    });

    testWidgets('Tapping certificate icon button displays bottom sheet', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(CreditScoreScreen(bureauService: mockBureau)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final certBtn = find.byIcon(Icons.workspace_premium_outlined);
      expect(certBtn, findsOneWidget);

      await tester.tap(certBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Simulated Credit Standing Certificate'), findsOneWidget);
      expect(find.text('Copy Bureau Report Summary'), findsOneWidget);
    });
  });
}
