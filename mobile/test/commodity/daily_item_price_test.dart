import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/commodity_price_item.dart';
import 'package:peggy/domain/services/commodity_price_service.dart';
import 'package:peggy/presentation/screens/daily_item_price_screen.dart';
import 'package:peggy/presentation/widgets/commodity_trend_chart.dart';
import 'package:peggy/presentation/widgets/daily_price_ticker_card.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('CommodityPriceItem Model Tests', () {
    test('JSON serialization & deserialization works accurately', () {
      final now = DateTime.now();
      final item = CommodityPriceItem(
        id: 'test_pertamax_92',
        name: 'Pertamax (RON 92)',
        category: CommodityCategory.fuel,
        countryCode: 'ID',
        regionCode: 'ID-JK',
        regionName: 'DKI Jakarta',
        price: 12300.0,
        previousPrice: 12600.0,
        currencyCode: 'IDR',
        currencySymbol: 'Rp',
        unit: 'L',
        priceChangePercent: -2.38,
        isSubsidized: false,
        sourceProvider: 'MyPertamina Fuel Price API',
        effectiveDate: now,
        isBookmarked: true,
        normalizedPricePerLiter: 0.78,
      );

      final json = item.toJson();
      final restored = CommodityPriceItem.fromJson(json);

      expect(restored.id, 'test_pertamax_92');
      expect(restored.name, 'Pertamax (RON 92)');
      expect(restored.category, CommodityCategory.fuel);
      expect(restored.countryCode, 'ID');
      expect(restored.regionName, 'DKI Jakarta');
      expect(restored.price, 12300.0);
      expect(restored.previousPrice, 12600.0);
      expect(restored.priceChangePercent, -2.38);
      expect(restored.isSubsidized, false);
      expect(restored.sourceProvider, 'MyPertamina Fuel Price API');
      expect(restored.isBookmarked, true);
      expect(restored.formattedPrice, 'Rp 12,300');
      expect(restored.isDecrease, true);
      expect(restored.isIncrease, false);
      expect(restored.changeFormatted, '-2.4%');
    });

    test('CommodityCountry findByCode returns correct country and fallback', () {
      final id = CommodityCountry.findByCode('ID');
      expect(id.name, 'Indonesia');
      expect(id.currencyCode, 'IDR');
      expect(id.flag, '🇮🇩');
      expect(id.regions.contains('DKI Jakarta'), true);

      final us = CommodityCountry.findByCode('US');
      expect(us.name, 'United States');
      expect(us.currencyCode, 'USD');
      expect(us.flag, '🇺🇸');

      final fallback = CommodityCountry.findByCode('UNKNOWN');
      expect(fallback.code, 'ID');
    });

    test('USD and other non-IDR currencies format decimals properly', () {
      final usItem = CommodityPriceItem(
        id: 'us_gas',
        name: 'Regular Unleaded',
        category: CommodityCategory.fuel,
        countryCode: 'US',
        regionCode: 'US-CA',
        regionName: 'California',
        price: 4.65,
        currencyCode: 'USD',
        currencySymbol: '\$',
        unit: 'gal',
        sourceProvider: 'US EIA',
        effectiveDate: DateTime.now(),
      );

      expect(usItem.formattedPrice, '\$ 4.65');
    });
  });

  group('CommodityPriceService Multi-Country Tests', () {
    final service = CommodityPriceService();

    test('Fetches Indonesian items including Fuel, Gas, and Sembako', () async {
      final items = await service.getItems(countryCode: 'ID', regionName: 'DKI Jakarta');
      expect(items.isNotEmpty, true);

      final hasPertalite = items.any((i) => i.name.contains('Pertalite'));
      final hasPertamax = items.any((i) => i.name.contains('Pertamax'));
      final hasBrightGas = items.any((i) => i.name.contains('Bright Gas'));
      final hasBeras = items.any((i) => i.name.contains('Beras'));

      expect(hasPertalite, true);
      expect(hasPertamax, true);
      expect(hasBrightGas, true);
      expect(hasBeras, true);
    });

    test('Category filtering restricts items to chosen category', () async {
      final fuelOnly = await service.getItems(
        countryCode: 'ID',
        regionName: 'DKI Jakarta',
        category: CommodityCategory.fuel,
      );

      expect(fuelOnly.isNotEmpty, true);
      expect(fuelOnly.every((i) => i.category == CommodityCategory.fuel), true);

      final gasOnly = await service.getItems(
        countryCode: 'ID',
        regionName: 'DKI Jakarta',
        category: CommodityCategory.lpgGas,
      );

      expect(gasOnly.isNotEmpty, true);
      expect(gasOnly.every((i) => i.category == CommodityCategory.lpgGas), true);
    });

    test('Multi-country support retrieves USA, UK, and Japan datasets', () async {
      final usItems = await service.getItems(countryCode: 'US', regionName: 'California');
      expect(usItems.isNotEmpty, true);
      expect(usItems.first.currencyCode, 'USD');
      expect(usItems.any((i) => i.name.contains('Regular Unleaded')), true);

      final gbItems = await service.getItems(countryCode: 'GB', regionName: 'Greater London');
      expect(gbItems.isNotEmpty, true);
      expect(gbItems.first.currencyCode, 'GBP');
      expect(gbItems.any((i) => i.name.contains('Petrol')), true);

      final jpItems = await service.getItems(countryCode: 'JP', regionName: 'Tokyo');
      expect(jpItems.isNotEmpty, true);
      expect(jpItems.first.currencyCode, 'JPY');
      expect(jpItems.any((i) => i.name.contains('Gasoline')), true);
    });

    test('Top movers retrieves highest price volatility items', () async {
      final movers = await service.getTopMovers(countryCode: 'ID', limit: 3);
      expect(movers.length, 3);
      // Items should be ordered by descending absolute change
      expect(movers[0].priceChangePercent.abs() >= movers[1].priceChangePercent.abs(), true);
    });

    test('Regional comparison computes price differences between two provinces', () async {
      final comparisons = await service.compareRegions(
        countryCode: 'ID',
        regionA: 'DKI Jakarta',
        regionB: 'Sumatera Utara',
      );

      expect(comparisons.isNotEmpty, true);
      final pertamaxComp = comparisons.firstWhere((c) => c.itemName == 'Pertamax (RON 92)');
      expect(pertamaxComp.priceA, 12300.0);
      expect(pertamaxComp.priceB, 12600.0);
      expect(pertamaxComp.priceDiff, 300.0);
      expect(pertamaxComp.cheaperRegion, 'DKI Jakarta');
    });

    test('Cross-border unit and currency converter converts gallon to liter and IDR', () {
      // 1 gallon US regular gas = $3.78541 USD. If rate is 15850 IDR/USD, 1 liter is $1.00 USD = Rp 15,850.
      final convertedPrice = service.convertPrice(
        price: 3.78541,
        fromUnit: 'gal',
        toUnit: 'L',
        exchangeRate: 15850.0,
      );

      // Price per liter in IDR should be approximately 15850
      expect((convertedPrice - 15850.0).abs() < 1.0, true);
    });

    test('Watchlist bookmark toggle persists across calls', () async {
      final itemId = 'id_jk_pertamax';
      final before = await service.isBookmarked(itemId);
      final after = await service.toggleBookmark(itemId);

      expect(after, !before);
      final persisted = await service.isBookmarked(itemId);
      expect(persisted, after);
    });
  });

  group('DailyItemPriceScreen & DailyPriceTickerCard Widget Tests', () {
    testWidgets('DailyItemPriceScreen renders header, chips, and commodity cards', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: DailyItemPriceScreen(
            initialCountryCode: 'ID',
            initialRegion: 'DKI Jakarta',
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Header
      expect(find.text('Daily Price Intelligence'), findsOneWidget);
      expect(find.text('BBM • Bright Gas • Sembako • Global Commodities'), findsOneWidget);

      // Verify Category Filter Chips
      expect(find.widgetWithText(FilterChip, '🌐 All'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, '⛽ Fuel (BBM)'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, '🔥 Gas (LPG)'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, '🌾 Sembako / Staples'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, '⭐ Watchlist'), findsOneWidget);

      // Verify Commodity Items rendered
      expect(find.text('Pertalite (RON 90)'), findsWidgets);
      expect(find.text('Pertamax (RON 92)'), findsWidgets);
      expect(find.text('Bright Gas (5.5 kg)'), findsOneWidget);
    });

    testWidgets('Tapping compare button opens regional comparison modal', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: DailyItemPriceScreen(
            initialCountryCode: 'ID',
            initialRegion: 'DKI Jakarta',
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap compare button
      final compareBtn = find.byIcon(Icons.compare_arrows_rounded);
      expect(compareBtn, findsOneWidget);
      await tester.tap(compareBtn);
      await tester.pumpAndSettle();

      // Verify sheet title appears
      expect(find.text('Regional Price Comparison'), findsOneWidget);
      expect(find.text('Region A'), findsOneWidget);
      expect(find.text('Region B'), findsOneWidget);
    });

    testWidgets('DailyPriceTickerCard renders on dashboard and is tappable', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DailyPriceTickerCard(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify card content
      expect(find.text('Daily Price Ticker'), findsOneWidget);
      expect(find.text('View All'), findsOneWidget);
      expect(find.byIcon(Icons.local_gas_station_rounded), findsWidgets);
    });
  });

  group('Price Spike Alerts & Trend Line Charts Tests', () {
    final service = CommodityPriceService();

    test('CommodityPriceHistoryPoint model serialization', () {
      final now = DateTime(2026, 10, 23);
      final point = CommodityPriceHistoryPoint(
        date: now,
        price: 13500.0,
        changePercent: 3.85,
      );

      final json = point.toJson();
      final restored = CommodityPriceHistoryPoint.fromJson(json);

      expect(restored.date.year, 2026);
      expect(restored.price, 13500.0);
      expect(restored.changePercent, 3.85);
    });

    test('CommodityPriceService.getPriceHistory generates exact day lengths and end prices', () async {
      final item = CommodityPriceItem(
        id: 'test_oil',
        name: 'Minyakita',
        category: CommodityCategory.stapleFood,
        countryCode: 'ID',
        regionCode: 'ID-JK',
        regionName: 'DKI Jakarta',
        price: 16500.0,
        previousPrice: 15700.0,
        currencyCode: 'IDR',
        currencySymbol: 'Rp',
        unit: 'L',
        priceChangePercent: 5.1,
        sourceProvider: 'PIHPS',
        effectiveDate: DateTime.now(),
      );

      final history7 = await service.getPriceHistory(item, days: 7);
      expect(history7.length, 7);
      expect(history7.last.price, item.price);
      expect(history7[history7.length - 2].price, item.previousPrice);

      final history14 = await service.getPriceHistory(item, days: 14);
      expect(history14.length, 14);
      expect(history14.last.price, item.price);

      final history30 = await service.getPriceHistory(item, days: 30);
      expect(history30.length, 30);
      expect(history30.last.price, item.price);
    });

    test('Spike threshold and alert preference persistence', () async {
      // Default
      expect(await service.getSpikeThreshold(), 3.0);
      expect(await service.isSpikeAlertsEnabled(), true);

      // Custom
      await service.setSpikeThreshold(5.0);
      expect(await service.getSpikeThreshold(), 5.0);

      await service.setSpikeAlertsEnabled(false);
      expect(await service.isSpikeAlertsEnabled(), false);

      // Reset
      await service.setSpikeThreshold(3.0);
      await service.setSpikeAlertsEnabled(true);
    });

    test('getSpikingItems filters commodities meeting or exceeding threshold', () async {
      final spikingItems = await service.getSpikingItems(countryCode: 'ID', threshold: 3.0);
      expect(spikingItems.isNotEmpty, true);
      for (final item in spikingItems) {
        expect(item.priceChangePercent >= 3.0, true);
      }

      // Very high threshold should return empty or only huge spikes
      final highSpikes = await service.getSpikingItems(countryCode: 'ID', threshold: 99.0);
      expect(highSpikes.isEmpty, true);
    });

    testWidgets('CommoditySparkline renders without crashing', (tester) async {
      final points = [
        CommodityPriceHistoryPoint(date: DateTime.now().subtract(const Duration(days: 2)), price: 100),
        CommodityPriceHistoryPoint(date: DateTime.now().subtract(const Duration(days: 1)), price: 105),
        CommodityPriceHistoryPoint(date: DateTime.now(), price: 110),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CommoditySparkline(
              points: points,
              color: Colors.redAccent,
            ),
          ),
        ),
      );

      expect(find.byType(CommoditySparkline), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('CommodityTrendLineChart renders stats and day selector', (tester) async {
      final item = CommodityPriceItem(
        id: 'test_item',
        name: 'Beras Premium',
        category: CommodityCategory.stapleFood,
        countryCode: 'ID',
        regionCode: 'ID-JK',
        regionName: 'DKI Jakarta',
        price: 15400,
        currencyCode: 'IDR',
        currencySymbol: 'Rp',
        unit: 'kg',
        sourceProvider: 'PIHPS',
        effectiveDate: DateTime.now(),
      );

      final points = [
        CommodityPriceHistoryPoint(date: DateTime(2026, 10, 1), price: 14800),
        CommodityPriceHistoryPoint(date: DateTime(2026, 10, 2), price: 15000),
        CommodityPriceHistoryPoint(date: DateTime(2026, 10, 3), price: 15400),
      ];

      int selectedDays = 7;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CommodityTrendLineChart(
              item: item,
              points: points,
              selectedDays: selectedDays,
              onDaysChanged: (days) => selectedDays = days,
            ),
          ),
        ),
      );

      // Verify stats pills
      expect(find.text('LOW'), findsOneWidget);
      expect(find.text('AVG'), findsOneWidget);
      expect(find.text('HIGH'), findsOneWidget);

      // Verify timeframe chips
      expect(find.text('7D'), findsOneWidget);
      expect(find.text('14D'), findsOneWidget);
      expect(find.text('30D'), findsOneWidget);

      // Tap 30D chip
      await tester.tap(find.text('30D'));
      await tester.pump();
      expect(selectedDays, 30);
    });

    testWidgets('DailyItemPriceScreen shows spike alert button and opens settings sheet', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: DailyItemPriceScreen(
            initialCountryCode: 'ID',
            initialRegion: 'DKI Jakarta',
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find notification bell in AppBar
      final bellButton = find.byIcon(Icons.notifications_active_rounded);
      expect(bellButton, findsOneWidget);

      // Tap bell to open Spike Alert Settings
      await tester.tap(bellButton);
      await tester.pumpAndSettle();

      expect(find.text('Price Spike Alert Intelligence'), findsOneWidget);
      expect(find.text('Alert Sensitivity Threshold'), findsOneWidget);
      expect(find.text('+3% Surge'), findsOneWidget);
      expect(find.text('+5% Surge'), findsOneWidget);
      expect(find.text('Send Test Alert'), findsOneWidget);
    });
  });
}

