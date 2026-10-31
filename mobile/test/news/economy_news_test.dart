import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/economy_news_article.dart';
import 'package:peggy/data/models/economic_calendar_event.dart';
import 'package:peggy/domain/services/economy_news_service.dart';
import 'package:peggy/domain/education/services/economy_glossary_matcher.dart';
import 'package:peggy/presentation/screens/economy_news_screen.dart';
import 'package:peggy/presentation/widgets/economic_pulse_card.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({
      'custom_news_currencies_pref_v1': ['IDR', 'USD'],
      'custom_news_categories_pref_v1': ['Food & Dining', 'Transportation'],
    });
    EconomyNewsService().enableLiveNetwork = false;
  });

  group('EconomyNewsArticle Model Tests', () {
    test(
      'JSON serialization & deserialization works with impactTags and personalization',
      () {
        final now = DateTime.now();
        final article = EconomyNewsArticle(
          id: 'test_123',
          title: 'Bank Indonesia Holds BI-Rate at 6.00%',
          snippet:
              'Central bank maintains benchmark rate to anchor inflation and stabilise Rupiah.',
          url: 'https://bi.go.id/news/123',
          source: 'Bank Indonesia',
          publishedAt: now.subtract(const Duration(minutes: 45)),
          isLocal: true,
          category: EconomyNewsCategory.inflation,
          sentiment: MarketSentiment.neutral,
          isBookmarked: true,
          impactTags: const ['Affects USD/IDR', 'Affects Bank Loan Rates'],
          personalizationReason: 'Impacts your IDR Cash Pocket & Loan Rates',
          relevanceScore: 85.0,
        );

        final json = article.toJson();
        final restored = EconomyNewsArticle.fromJson(json);

        expect(restored.id, 'test_123');
        expect(restored.title, 'Bank Indonesia Holds BI-Rate at 6.00%');
        expect(restored.source, 'Bank Indonesia');
        expect(restored.isLocal, true);
        expect(restored.category, EconomyNewsCategory.inflation);
        expect(restored.sentiment, MarketSentiment.neutral);
        expect(restored.isBookmarked, true);
        expect(restored.impactTags, contains('Affects USD/IDR'));
        expect(restored.impactTags, contains('Affects Bank Loan Rates'));
        expect(
          restored.personalizationReason,
          'Impacts your IDR Cash Pocket & Loan Rates',
        );
        expect(restored.relevanceScore, 85.0);
        expect(restored.timeAgo, '45m ago');
      },
    );

    group('EconomyGlossaryMatcher Tests', () {
      test(
        'Matches longest Indonesian phrase and resolves to encyclopedia concept',
        () {
          final matches = EconomyGlossaryMatcher.findMatches(
            'Suku Bunga BI and bunga are discussed.',
          );

          expect(matches, hasLength(1));
          expect(matches.single.text, 'Suku Bunga BI');
          expect(matches.single.concept.id, 'concept_interest_rates');
        },
      );

      test('Matches Indonesian and English aliases case-insensitively', () {
        final matches = EconomyGlossaryMatcher.findMatches(
          'Inflasi, SBN, and CAPITAL GAIN.',
        );

        expect(matches.map((match) => match.concept.id), [
          'concept_inflation',
          'concept_sbn',
          'concept_capital_gain',
        ]);
      });

      test(
        'Does not match terms embedded in unrelated words or unknown terms',
        () {
          expect(
            EconomyGlossaryMatcher.findMatches('unrelatedinflationary wording'),
            isEmpty,
          );
          expect(EconomyGlossaryMatcher.findMatches('unlisted term'), isEmpty);
        },
      );
    });

    test('timeAgo computes accurate intervals', () {
      final now = DateTime.now();
      final recent = EconomyNewsArticle(
        id: '1',
        title: 'A',
        snippet: 'B',
        url: 'C',
        source: 'D',
        publishedAt: now.subtract(const Duration(seconds: 10)),
        isLocal: true,
        category: EconomyNewsCategory.all,
        sentiment: MarketSentiment.neutral,
      );
      expect(recent.timeAgo, 'Just now');

      final hoursAgo = recent.copyWith(
        publishedAt: now.subtract(const Duration(hours: 3)),
      );
      expect(hoursAgo.timeAgo, '3h ago');

      final daysAgo = recent.copyWith(
        publishedAt: now.subtract(const Duration(days: 2)),
      );
      expect(daysAgo.timeAgo, '2d ago');
    });

    test('Category labels and icons are populated', () {
      for (final cat in EconomyNewsCategory.values) {
        expect(cat.label.isNotEmpty, true);
        expect(cat.iconEmoji.isNotEmpty, true);
      }
    });
  });

  group('EconomicCalendarEvent Model Tests', () {
    test('Event serialization & status helpers behave accurately', () {
      final now = DateTime.now();
      final event = EconomicCalendarEvent(
        id: 'evt_test_1',
        title: 'Bank Indonesia BI-Rate Announcement',
        countryCode: 'ID',
        countryName: 'Indonesia',
        flagEmoji: '🇮🇩',
        scheduledAt: DateTime(now.year, now.month, now.day, 14, 0),
        impactLevel: EventImpactLevel.high,
        category: 'Monetary Policy',
        description: 'BI benchmark interest rate meeting.',
        affectedAssets: const ['Affects USD/IDR', 'Affects Bank Loan Rates'],
        previousValue: '6.00%',
        forecastValue: '6.00%',
        actualValue: '6.00%',
        unit: '%',
        isCompleted: true,
        howItAffectsYou: 'Keeps loan interest rates stable.',
      );

      final json = event.toJson();
      final restored = EconomicCalendarEvent.fromJson(json);

      expect(restored.id, 'evt_test_1');
      expect(restored.countryCode, 'ID');
      expect(restored.flagEmoji, '🇮🇩');
      expect(restored.impactLevel, EventImpactLevel.high);
      expect(restored.isToday, true);
      expect(restored.isCompleted, true);
      expect(restored.relativeTimeStatus, 'Completed');
      expect(restored.affectedAssets, contains('Affects USD/IDR'));
    });

    test('Upcoming event status generates countdown label', () {
      final futureDate = DateTime.now().add(const Duration(days: 3));
      final event = EconomicCalendarEvent(
        id: 'evt_future',
        title: 'Fed Rate Decision',
        countryCode: 'US',
        countryName: 'United States',
        flagEmoji: '🇺🇸',
        scheduledAt: futureDate,
        impactLevel: EventImpactLevel.high,
        category: 'Monetary Policy',
        description: 'FOMC interest rate setting.',
        affectedAssets: const ['Affects USD/IDR'],
        howItAffectsYou: 'Moves exchange rate.',
      );

      expect(event.isUpcoming, true);
      expect(event.relativeTimeStatus.contains('days'), true);
    });
  });

  group('EconomyNewsService Impact Tagging & Personalization Tests', () {
    test('extractImpactTags detects affected assets from keywords', () {
      final service = EconomyNewsService();

      final usdTags = service.extractImpactTags(
        'Rupiah menguat terhadap Dolar AS (USD) berkat surplus valas',
      );
      expect(usdTags, contains('Affects USD/IDR'));

      final oilTags = service.extractImpactTags(
        'Harga minyak mentah WTI dan BBM Pertamax disesuaikan',
      );
      expect(oilTags, contains('Affects Oil & BBM'));

      final foodTags = service.extractImpactTags(
        'Panen raya beras dan pasokan sembako jaga stabilitas pangan',
      );
      expect(foodTags, contains('Affects Groceries & Food'));

      final rateTags = service.extractImpactTags(
        'Keputusan suku bunga BI-Rate pengaruhi bunga KPR pinjaman bank',
      );
      expect(rateTags, contains('Affects Bank Loan Rates'));

      final stockTags = service.extractImpactTags(
        'IHSG melonjak didorong aksi beli saham perbankan',
      );
      expect(stockTags, contains('Affects Equities & Stocks'));

      final cryptoTags = service.extractImpactTags(
        'Bitcoin melesat tembus rekor baru dalam pasar kripto',
      );
      expect(cryptoTags, contains('Affects Crypto & Web3'));

      final goldTags = service.extractImpactTags(
        'Harga emas Antam dan logam mulia melonjak tajam',
      );
      expect(goldTags, contains('Affects Gold & Metals'));
    });

    test('getNews attaches impact tags to baseline articles', () async {
      final service = EconomyNewsService();
      final localNews = await service.getNews(isLocal: true);

      expect(localNews.isNotEmpty, true);
      for (final a in localNews) {
        expect(a.impactTags.isNotEmpty, true);
      }
    });

    test(
      'getPersonalizedNews ranks stories according to user currencies and spending habits',
      () async {
        final service = EconomyNewsService();

        // Test with USD holder spending on fuel and groceries
        final personalized = await service.getPersonalizedNews(
          userCurrencies: ['USD', 'IDR'],
          userSpendingCategories: ['Transportation', 'Food & Dining'],
        );

        expect(personalized.isNotEmpty, true);
        // Top articles should have higher relevance scores and explanations
        expect(personalized.first.relevanceScore, greaterThan(30.0));
        expect(personalized.first.personalizationReason, isNotNull);
        expect(personalized.first.personalizationReason!.isNotEmpty, true);

        // Verify sorting descending by relevance score
        for (int i = 0; i < personalized.length - 1; i++) {
          expect(
            personalized[i].relevanceScore,
            greaterThanOrEqualTo(personalized[i + 1].relevanceScore),
          );
        }
      },
    );

    test(
      'Preference customization persists and updates personalized feeds',
      () async {
        final service = EconomyNewsService();

        await service.savePersonalizationPreferences(
          currencies: ['USD', 'EUR'],
          categories: ['Investments', 'Travel'],
        );

        final detectedCurrencies = await service.detectUserCurrencies();
        expect(detectedCurrencies, contains('USD'));
        expect(detectedCurrencies, contains('EUR'));

        final detectedCategories = await service.detectUserSpendingCategories();
        expect(detectedCategories, contains('Investments'));
        expect(detectedCategories, contains('Travel'));

        // Reset
        await service.resetPersonalizationPreferences();
        final resetCurrencies = await service.detectUserCurrencies();
        expect(resetCurrencies, contains('IDR'));
      },
    );

    test(
      'getEconomicEvents returns timeline with country and impact filters',
      () {
        final service = EconomyNewsService();

        final allEvents = service.getEconomicEvents();
        expect(allEvents.isNotEmpty, true);

        final idEvents = service.getEconomicEvents(country: 'ID');
        expect(idEvents.every((e) => e.countryCode == 'ID'), true);

        final highImpactEvents = service.getEconomicEvents(
          minImpact: EventImpactLevel.high,
        );
        expect(
          highImpactEvents.every((e) => e.impactLevel == EventImpactLevel.high),
          true,
        );
      },
    );
  });

  group('EconomyNewsScreen & EconomicPulseCard Widget Tests', () {
    testWidgets('Tapping a financial term opens its encyclopedia definition', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: EconomyNewsScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.textContaining('Bank Indonesia Tahan BI-Rate'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('BI-Rate'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'The cost of borrowing money or the reward for lending and depositing capital.',
        ),
        findsOneWidget,
      );
      expect(find.text('Read full entry'), findsOneWidget);
      await tester.tap(find.text('Read full entry'));
      await tester.pumpAndSettle();
      expect(find.text('Encyclopedia Concept'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('inflasi'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'The general increase in prices and gradual fall in the purchasing value of money.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'EconomyNewsScreen renders 4 tabs, impact chips, and tab transitions',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: EconomyNewsScreen()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Verify title and 4 tabs
        expect(find.text('Economy News'), findsOneWidget);
        expect(find.text('Local Economy'), findsOneWidget);
        expect(find.text('International'), findsOneWidget);
        expect(find.text('For You'), findsOneWidget);
        expect(find.text('Event Timeline'), findsOneWidget);

        // Verify Category filter chips
        expect(find.widgetWithText(FilterChip, '🌐 All'), findsOneWidget);
        expect(
          find.widgetWithText(FilterChip, '📈 Inflation & Rates'),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(FilterChip, '📊 Stocks & Markets'),
          findsOneWidget,
        );

        // Verify Impact filter chips
        expect(find.text('⚡ All Impacts'), findsOneWidget);
        expect(find.text('Affects USD/IDR'), findsWidgets);

        // Verify featured card exists
        expect(find.text('FEATURED'), findsOneWidget);

        // Switch tab to International
        await tester.tap(find.text('International'));
        await tester.pumpAndSettle();
        expect(find.text('International'), findsOneWidget);

        // Switch tab to For You (Personalized)
        await tester.tap(find.text('For You'));
        await tester.pumpAndSettle();
        expect(
          find.text('TAILORED FOR YOUR FINANCIAL PROFILE'),
          findsOneWidget,
        );
        expect(find.text('Tune'), findsOneWidget);

        // Switch tab to Event Timeline
        await tester.tap(find.text('Event Timeline'));
        await tester.pumpAndSettle();
        expect(find.text('🌐 All Markets'), findsOneWidget);
        expect(find.text('🇮🇩 Indonesia'), findsOneWidget);
        expect(find.text('🔥 High Impact Only'), findsOneWidget);

        // Return to Local Economy tab
        await tester.tap(find.text('Local Economy'));
        await tester.pumpAndSettle();

        // Search interaction
        await tester.tap(find.byIcon(Icons.search));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Bitcoin');
        await tester.pumpAndSettle();

        // Reset search
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
      },
    );

    testWidgets('EconomicPulseCard renders on Dashboard and is tappable', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: EconomicPulseCard())),
      );

      await tester.pumpAndSettle();

      expect(find.text('ECONOMIC PULSE'), findsOneWidget);
      expect(find.text('All News →'), findsOneWidget);
    });
  });
}
