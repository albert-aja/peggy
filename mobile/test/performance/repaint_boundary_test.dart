import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/currency_history_models.dart';
import 'package:peggy/data/models/historical_balance.dart';
import 'package:peggy/data/models/commodity_price_item.dart';
import 'package:peggy/presentation/widgets/aquascape_canvas.dart';
import 'package:peggy/presentation/widgets/commodity_trend_chart.dart';
import 'package:peggy/presentation/widgets/currency_historical_chart.dart';
import 'package:peggy/presentation/widgets/historical_balance_chart.dart';

void main() {
  group('RepaintBoundary Dynamic Canvas Isolation Tests', () {
    testWidgets('HistoricalBalanceChart wraps canvas in RepaintBoundary and handles scrub touch', (tester) async {
      HistoricalBalancePoint? selectedPoint;

      final points = [
        HistoricalBalancePoint(
          date: DateTime(2026, 10, 1),
          balance: 1000000,
          netChange: 0,
          currency: 'IDR',
          coverageStatus: HistoricalCoverageStatus.complete,
        ),
        HistoricalBalancePoint(
          date: DateTime(2026, 10, 15),
          balance: 1500000,
          netChange: 500000,
          currency: 'IDR',
          coverageStatus: HistoricalCoverageStatus.complete,
        ),
        HistoricalBalancePoint(
          date: DateTime(2026, 10, 23),
          balance: 2000000,
          netChange: 500000,
          currency: 'IDR',
          coverageStatus: HistoricalCoverageStatus.complete,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 200,
              child: HistoricalBalanceChart(
                points: points,
                onPointSelected: (point) {
                  selectedPoint = point;
                },
              ),
            ),
          ),
        ),
      );

      // Verify HistoricalBalanceChart renders with an isolated RepaintBoundary
      final chartFinder = find.byType(HistoricalBalanceChart);
      expect(chartFinder, findsOneWidget);

      final repaintBoundaryFinder = find.descendant(
        of: chartFinder,
        matching: find.byType(RepaintBoundary),
      );
      expect(repaintBoundaryFinder, findsOneWidget);

      final customPaintFinder = find.descendant(
        of: repaintBoundaryFinder,
        matching: find.byType(CustomPaint),
      );
      expect(customPaintFinder, findsOneWidget);

      // Tap on chart to trigger touch inspection
      await tester.tap(chartFinder);
      await tester.pump();
      expect(selectedPoint, isNotNull);
    });

    testWidgets('CurrencyHistoricalChart wraps chart CustomPaint in RepaintBoundary', (tester) async {
      final List<CurrencyHistoryPoint> points = [
        CurrencyHistoryPoint(
          date: DateTime(2026, 10, 1),
          rate: 15000,
        ),
        CurrencyHistoryPoint(
          date: DateTime(2026, 10, 2),
          rate: 15100,
        ),
        CurrencyHistoryPoint(
          date: DateTime(2026, 10, 3),
          rate: 15200,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              height: 320,
              child: CurrencyHistoricalChart(
                points: points,
                baseCurrency: 'USD',
                targetCurrency: 'IDR',
              ),
            ),
          ),
        ),
      );

      final chartFinder = find.byType(CurrencyHistoricalChart);
      expect(chartFinder, findsOneWidget);

      final repaintBoundaryFinder = find.descendant(
        of: chartFinder,
        matching: find.byType(RepaintBoundary),
      );
      expect(repaintBoundaryFinder, findsOneWidget);

      final customPaintFinder = find.descendant(
        of: repaintBoundaryFinder,
        matching: find.byType(CustomPaint),
      );
      expect(customPaintFinder, findsOneWidget);
    });

    testWidgets('AquascapeCanvas wraps child or game inside RepaintBoundary', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AquascapeCanvas(
              child: SizedBox(
                width: 200,
                height: 200,
                child: Center(child: Text('Aquarium Scene')),
              ),
            ),
          ),
        ),
      );

      final canvasFinder = find.byType(AquascapeCanvas);
      expect(canvasFinder, findsOneWidget);

      final repaintBoundaryFinder = find.descendant(
        of: canvasFinder,
        matching: find.byType(RepaintBoundary),
      );
      expect(repaintBoundaryFinder, findsOneWidget);
      expect(find.text('Aquarium Scene'), findsOneWidget);
    });

    testWidgets('CommoditySparkline isolates canvas repaints using RepaintBoundary', (tester) async {
      final points = [
        CommodityPriceHistoryPoint(date: DateTime(2026, 10, 20), price: 10000),
        CommodityPriceHistoryPoint(date: DateTime(2026, 10, 21), price: 10200),
        CommodityPriceHistoryPoint(date: DateTime(2026, 10, 22), price: 10500),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CommoditySparkline(
              points: points,
              color: Colors.green,
            ),
          ),
        ),
      );

      final sparklineFinder = find.byType(CommoditySparkline);
      expect(sparklineFinder, findsOneWidget);

      final repaintBoundaryFinder = find.descendant(
        of: sparklineFinder,
        matching: find.byType(RepaintBoundary),
      );
      expect(repaintBoundaryFinder, findsOneWidget);
    });
  });
}
