import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/economy_news_article.dart';
import 'package:peggy/domain/services/economy_news_service.dart';
import 'package:peggy/presentation/screens/economy_news_screen.dart';
import 'package:peggy/presentation/widgets/economic_pulse_card.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('EconomyNewsArticle Model Tests', () {
    test('JSON serialization & deserialization works correctly', () {
      final now = DateTime.now();
      final article = EconomyNewsArticle(
        id: 'test_123',
        title: 'Bank Indonesia Holds BI-Rate at 6.00%',
        snippet: 'Central bank maintains benchmark rate to anchor inflation and stabilise Rupiah.',
        url: 'https://bi.go.id/news/123',
        source: 'Bank Indonesia',
        publishedAt: now.subtract(const Duration(minutes: 45)),
        isLocal: true,
        category: EconomyNewsCategory.inflation,
        sentiment: MarketSentiment.neutral,
        isBookmarked: true,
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
      expect(restored.timeAgo, '45m ago');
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

      final hoursAgo = recent.copyWith(publishedAt: now.subtract(const Duration(hours: 3)));
      expect(hoursAgo.timeAgo, '3h ago');

      final daysAgo = recent.copyWith(publishedAt: now.subtract(const Duration(days: 2)));
      expect(daysAgo.timeAgo, '2d ago');
    });

    test('Category labels and icons are populated', () {
      for (final cat in EconomyNewsCategory.values) {
        expect(cat.label.isNotEmpty, true);
        expect(cat.iconEmoji.isNotEmpty, true);
      }
    });
  });

  group('EconomyNewsService Tests', () {
    test('getNews returns rich baseline when offline for Local and International', () async {
      final service = EconomyNewsService();

      final localNews = await service.getNews(isLocal: true);
      expect(localNews.isNotEmpty, true);
      expect(localNews.every((a) => a.isLocal == true), true);

      final intlNews = await service.getNews(isLocal: false);
      expect(intlNews.isNotEmpty, true);
      expect(intlNews.every((a) => a.isLocal == false), true);
    });

    test('Category filtering restricts articles to requested topic', () async {
      final service = EconomyNewsService();

      final cryptoNews = await service.getNews(
        isLocal: true,
        category: EconomyNewsCategory.crypto,
      );
      expect(cryptoNews.every((a) => a.category == EconomyNewsCategory.crypto), true);

      final stocksNews = await service.getNews(
        isLocal: false,
        category: EconomyNewsCategory.stocks,
      );
      expect(stocksNews.every((a) => a.category == EconomyNewsCategory.stocks), true);
    });

    test('Bookmark toggle persists across calls', () async {
      final service = EconomyNewsService();
      final articles = await service.getNews(isLocal: true);
      final target = articles.first;

      expect(service.isBookmarked(target.id), false);

      final added = await service.toggleBookmark(target);
      expect(added, true);
      expect(service.isBookmarked(target.id), true);

      final removed = await service.toggleBookmark(target);
      expect(removed, false);
      expect(service.isBookmarked(target.id), false);
    });
  });

  group('EconomyNewsScreen & EconomicPulseCard Widget Tests', () {
    testWidgets('EconomyNewsScreen renders tabs, chips, and article feed', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: EconomyNewsScreen(),
        ),
      );

      await tester.pumpAndSettle();

      // Verify title and tabs
      expect(find.text('Economy News'), findsOneWidget);
      expect(find.text('Local Economy'), findsOneWidget);
      expect(find.text('International'), findsOneWidget);

      // Verify Category filter chips
      expect(find.widgetWithText(FilterChip, '🌐 All'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, '📈 Inflation & Rates'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, '📊 Stocks & Markets'), findsOneWidget);

      // Verify featured card exists
      expect(find.text('FEATURED'), findsOneWidget);

      // Switch tab to International
      await tester.tap(find.text('International'));
      await tester.pumpAndSettle();
      expect(find.text('International'), findsOneWidget);

      // Search interaction
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Bitcoin');
      await tester.pumpAndSettle();

      // Reset search
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
    });

    testWidgets('EconomicPulseCard renders on Dashboard and is tappable', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EconomicPulseCard(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('ECONOMIC PULSE'), findsOneWidget);
      expect(find.text('All News →'), findsOneWidget);
    });
  });
}
