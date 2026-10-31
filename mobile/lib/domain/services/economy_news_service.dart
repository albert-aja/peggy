import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/economy_news_article.dart';
import 'package:peggy/data/models/economic_calendar_event.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';

/// Service responsible for fetching, parsing, categorizing, caching,
/// bookmarking, impact-tagging, personalizing, and calendar scheduling
/// for economic and financial news (Local & International).
class EconomyNewsService {
  static final EconomyNewsService _instance = EconomyNewsService._internal();
  factory EconomyNewsService() => _instance;

  final Dio _dio;

  EconomyNewsService._internal([Dio? dio])
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
                headers: {
                  'User-Agent':
                      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
                  'Accept': 'application/rss+xml, application/xml, text/xml, */*',
                },
              ),
            );

  static const String _cacheKey = 'cached_economy_news_v1';
  static const String _bookmarkKey = 'bookmarked_economy_news_ids_v1';
  static const String _customCurrenciesKey = 'custom_news_currencies_pref_v1';
  static const String _customCategoriesKey = 'custom_news_categories_pref_v1';

  bool enableLiveNetwork = true;

  final Set<String> _bookmarkedIds = {};
  bool _bookmarksLoaded = false;

  /// Load persisted bookmarked article IDs.
  Future<void> _loadBookmarks() async {
    if (_bookmarksLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids = prefs.getStringList(_bookmarkKey) ?? [];
      _bookmarkedIds.addAll(ids);
      _bookmarksLoaded = true;
    } catch (_) {
      _bookmarksLoaded = true;
    }
  }

  /// Toggle bookmark status for an article.
  Future<bool> toggleBookmark(EconomyNewsArticle article) async {
    await _loadBookmarks();
    final isCurrently = _bookmarkedIds.contains(article.id);
    if (isCurrently) {
      _bookmarkedIds.remove(article.id);
    } else {
      _bookmarkedIds.add(article.id);
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_bookmarkKey, _bookmarkedIds.toList());
    } catch (_) {}

    return !isCurrently;
  }

  /// Check if article ID is bookmarked.
  bool isBookmarked(String id) {
    return _bookmarkedIds.contains(id);
  }

  /// Fetch economic news articles.
  /// [isLocal] = true for Indonesia domestic economy, false for Global/International.
  /// [category] filters by topic (or `all`).
  /// [forceRefresh] bypasses in-memory cache to hit live RSS feeds.
  Future<List<EconomyNewsArticle>> getNews({
    required bool isLocal,
    EconomyNewsCategory category = EconomyNewsCategory.all,
    bool forceRefresh = false,
  }) async {
    await _loadBookmarks();

    List<EconomyNewsArticle> articles = [];

    // 1. Try fetching from live RSS feed if online
    if (enableLiveNetwork && (forceRefresh || articles.isEmpty)) {
      try {
        articles = await _fetchFromLiveRss(isLocal);
      } catch (_) {
        // Network failed or timed out, will fall back to cache/offline catalog
      }
    }

    // 2. If live fetch returned nothing, load from local storage cache
    if (articles.isEmpty) {
      articles = await _loadFromCache(isLocal);
    }

    // 3. If cache was also empty, load the rich offline baseline catalog
    if (articles.isEmpty) {
      articles = isLocal ? _getLocalBaseline() : _getInternationalBaseline();
    } else {
      // Cache the fresh articles asynchronously
      _saveToCache(articles, isLocal);
    }

    // Attach bookmark states and ensure impact tags are populated
    articles = articles.map((a) {
      final tags = a.impactTags.isNotEmpty
          ? a.impactTags
          : extractImpactTags('${a.title} ${a.snippet}');
      return a.copyWith(
        isBookmarked: _bookmarkedIds.contains(a.id),
        impactTags: tags,
      );
    }).toList();

    // 4. Apply category filter if specified
    if (category != EconomyNewsCategory.all) {
      articles = articles.where((a) => a.category == category).toList();
    }

    return articles;
  }

  // ==========================================
  // 🎯 PERSONALIZED NEWS (CURRENCIES & HABITS)
  // ==========================================

  /// Detect active user currencies from local pockets or stored preferences.
  Future<List<String>> detectUserCurrencies([String? userId]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final custom = prefs.getStringList(_customCurrenciesKey);
      if (custom != null && custom.isNotEmpty) {
        return custom;
      }
    } catch (_) {}

    try {
      final repo = LocalPocketRepository();
      final pockets = await repo.getPockets(userId ?? 'default_user');
      if (pockets.isNotEmpty) {
        final currencies = pockets
            .map((p) => p.currency.toUpperCase())
            .where((c) => c.isNotEmpty)
            .toSet()
            .toList();
        if (!currencies.contains('IDR')) currencies.add('IDR');
        return currencies;
      }
    } catch (_) {}

    return ['IDR', 'USD'];
  }

  /// Detect top expense categories reflecting user spending habits.
  Future<List<String>> detectUserSpendingCategories([String? userId]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final custom = prefs.getStringList(_customCategoriesKey);
      if (custom != null && custom.isNotEmpty) {
        return custom;
      }
    } catch (_) {}

    try {
      final repo = LocalTransactionRepository();
      final txs = await repo.getTransactions(userId ?? 'default_user');
      final expenseTxs = txs.where((t) => t.isExpense && !t.isDeleted && !t.isVoided);
      if (expenseTxs.isNotEmpty) {
        final categoryFrequency = <String, int>{};
        for (final t in expenseTxs) {
          categoryFrequency[t.category] = (categoryFrequency[t.category] ?? 0) + 1;
        }
        final sorted = categoryFrequency.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final top = sorted.take(3).map((e) => e.key).toList();
        if (top.isNotEmpty) return top;
      }
    } catch (_) {}

    return ['Food & Dining', 'Transportation', 'Bills & Utilities'];
  }

  /// Save customized interest preferences for personalization tuning.
  Future<void> savePersonalizationPreferences({
    List<String>? currencies,
    List<String>? categories,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (currencies != null) {
        await prefs.setStringList(_customCurrenciesKey, currencies);
      }
      if (categories != null) {
        await prefs.setStringList(_customCategoriesKey, categories);
      }
    } catch (_) {}
  }

  /// Reset personalization preferences back to auto-detected defaults.
  Future<void> resetPersonalizationPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_customCurrenciesKey);
      await prefs.remove(_customCategoriesKey);
    } catch (_) {}
  }

  /// Generate personalized news matching user held currencies and spending habits.
  Future<List<EconomyNewsArticle>> getPersonalizedNews({
    String? userId,
    List<String>? userCurrencies,
    List<String>? userSpendingCategories,
    bool forceRefresh = false,
  }) async {
    await _loadBookmarks();

    final localFuture = getNews(isLocal: true, forceRefresh: forceRefresh);
    final intlFuture = getNews(isLocal: false, forceRefresh: forceRefresh);
    final results = await Future.wait([localFuture, intlFuture]);

    // Combine and deduplicate
    final Map<String, EconomyNewsArticle> map = {};
    for (final a in [...results[0], ...results[1]]) {
      map[a.id] = a;
    }
    final allArticles = map.values.toList();

    final currencies = userCurrencies ?? await detectUserCurrencies(userId);
    final categories = userSpendingCategories ?? await detectUserSpendingCategories(userId);

    return scoreAndPersonalizeArticles(allArticles, currencies, categories);
  }

  /// Score and rank articles based on user currencies and spending categories.
  List<EconomyNewsArticle> scoreAndPersonalizeArticles(
    List<EconomyNewsArticle> articles,
    List<String> currencies,
    List<String> spendingCategories,
  ) {
    final currencySet = currencies.map((c) => c.toUpperCase()).toSet();
    final lowerCategories = spendingCategories.map((c) => c.toLowerCase()).toSet();

    final List<EconomyNewsArticle> scored = [];

    for (final article in articles) {
      double score = 15.0; // Baseline relevance
      final reasons = <String>[];

      final tags = article.impactTags.isNotEmpty
          ? article.impactTags
          : extractImpactTags('${article.title} ${article.snippet}');

      // Currency matching
      if (currencySet.contains('USD') &&
          (tags.contains('Affects USD/IDR') ||
              article.title.toUpperCase().contains('USD') ||
              article.title.toLowerCase().contains('dolar') ||
              article.title.toLowerCase().contains('dollar') ||
              article.snippet.toUpperCase().contains('USD'))) {
        score += 35.0;
        reasons.add('USD Pocket');
      }

      if (currencySet.contains('IDR') && article.isLocal) {
        score += 15.0;
        if (!reasons.contains('USD Pocket')) {
          reasons.add('IDR Cash Pocket');
        }
      }

      // Spending habit matching
      final hasFood = lowerCategories.any((c) =>
          c.contains('food') ||
          c.contains('makan') ||
          c.contains('grocer') ||
          c.contains('sembako') ||
          c.contains('pangan'));
      if (hasFood &&
          (tags.contains('Affects Groceries & Food') ||
              article.category == EconomyNewsCategory.inflation)) {
        score += 35.0;
        reasons.add('Food & Groceries');
      }

      final hasTransport = lowerCategories.any((c) =>
          c.contains('transport') ||
          c.contains('fuel') ||
          c.contains('bbm') ||
          c.contains('bensin') ||
          c.contains('kendaraan'));
      if (hasTransport &&
          (tags.contains('Affects Oil & BBM') ||
              tags.contains('Affects Travel & Transport') ||
              article.category == EconomyNewsCategory.oil)) {
        score += 35.0;
        reasons.add('Fuel & Transport');
      }

      final hasBills = lowerCategories.any((c) =>
          c.contains('bill') ||
          c.contains('utilit') ||
          c.contains('tagihan') ||
          c.contains('listrik') ||
          c.contains('rumah') ||
          c.contains('kpr') ||
          c.contains('cicilan'));
      if (hasBills &&
          (tags.contains('Affects Bank Loan Rates') ||
              tags.contains('Affects Household Bills') ||
              article.category == EconomyNewsCategory.inflation)) {
        score += 30.0;
        reasons.add('Bills & Loan Rates');
      }

      final hasInvest = lowerCategories.any((c) =>
          c.contains('invest') ||
          c.contains('saham') ||
          c.contains('crypto') ||
          c.contains('kripto') ||
          c.contains('tabungan'));
      if (hasInvest &&
          (tags.contains('Affects Equities & Stocks') ||
              tags.contains('Affects Crypto & Web3') ||
              tags.contains('Affects Gold & Metals') ||
              article.category == EconomyNewsCategory.stocks ||
              article.category == EconomyNewsCategory.crypto)) {
        score += 35.0;
        reasons.add('Investments');
      }

      // Bookmark priority boost
      if (article.isBookmarked) {
        score += 10.0;
      }

      String reasonText;
      if (reasons.isNotEmpty) {
        reasonText = 'Impacts your ${reasons.join(' & ')}';
      } else {
        reasonText = 'General macro impact on daily living costs';
      }

      scored.add(
        article.copyWith(
          impactTags: tags,
          relevanceScore: score,
          personalizationReason: reasonText,
        ),
      );
    }

    // Sort descending by relevance score, then by recency
    scored.sort((a, b) {
      final cmp = b.relevanceScore.compareTo(a.relevanceScore);
      if (cmp != 0) return cmp;
      return b.publishedAt.compareTo(a.publishedAt);
    });

    return scored;
  }

  // ==========================================
  // ⚡ NEWS IMPACT TAGGING ("Affects USD/Oil")
  // ==========================================

  /// Extract structured market impact tags from text.
  List<String> extractImpactTags(String text) {
    final lower = text.toLowerCase();
    final Set<String> tags = {};

    // USD / Forex / Currency
    if (lower.contains('usd') ||
        lower.contains('dolar') ||
        lower.contains('dollar') ||
        lower.contains('rupiah') ||
        lower.contains('idr') ||
        lower.contains('valas') ||
        lower.contains('forex') ||
        lower.contains('kurs') ||
        lower.contains('exchange rate')) {
      tags.add('Affects USD/IDR');
    }

    // Oil / Fuel / Energy / BBM
    if (lower.contains('minyak') ||
        lower.contains('oil') ||
        lower.contains('brent') ||
        lower.contains('wti') ||
        lower.contains('crude') ||
        lower.contains('bbm') ||
        lower.contains('pertamax') ||
        lower.contains('pertalite') ||
        lower.contains('solar') ||
        lower.contains('bensin') ||
        lower.contains('opec') ||
        lower.contains('lpg') ||
        lower.contains('gasoline')) {
      tags.add('Affects Oil & BBM');
    }

    // Groceries / Food / Staples
    if (lower.contains('beras') ||
        lower.contains('pangan') ||
        lower.contains('cabai') ||
        lower.contains('telur') ||
        lower.contains('sembako') ||
        lower.contains('daging') ||
        lower.contains('food') ||
        lower.contains('groceries') ||
        lower.contains('gula') ||
        lower.contains('panen') ||
        lower.contains('harga pangan')) {
      tags.add('Affects Groceries & Food');
    }

    // Bank Loans / Mortgages / Interest Rates
    if (lower.contains('suku bunga') ||
        lower.contains('interest rate') ||
        lower.contains('bi-rate') ||
        lower.contains('the fed') ||
        lower.contains('federal reserve') ||
        lower.contains('kpr') ||
        lower.contains('pinjaman') ||
        lower.contains('kredit') ||
        lower.contains('loan') ||
        lower.contains('deposito')) {
      tags.add('Affects Bank Loan Rates');
    }

    // Stocks / Equities
    if (lower.contains('saham') ||
        lower.contains('ihsg') ||
        lower.contains('idx') ||
        lower.contains('wall street') ||
        lower.contains('s&p') ||
        lower.contains('nasdaq') ||
        lower.contains('dow jones') ||
        lower.contains('equity') ||
        lower.contains('bursa') ||
        lower.contains('ipo')) {
      tags.add('Affects Equities & Stocks');
    }

    // Crypto / Web3
    if (lower.contains('crypto') ||
        lower.contains('kripto') ||
        lower.contains('bitcoin') ||
        lower.contains('btc') ||
        lower.contains('ethereum') ||
        lower.contains('solana') ||
        lower.contains('binance') ||
        lower.contains('bappebti')) {
      tags.add('Affects Crypto & Web3');
    }

    // Gold / Precious Metals
    if (lower.contains('emas') ||
        lower.contains('gold') ||
        lower.contains('logam mulia') ||
        lower.contains('antm') ||
        lower.contains('nikel') ||
        lower.contains('nickel') ||
        lower.contains('tembaga')) {
      tags.add('Affects Gold & Metals');
    }

    // Travel / Logistics / Transport
    if (lower.contains('transportasi') ||
        lower.contains('tiket') ||
        lower.contains('penerbangan') ||
        lower.contains('airline') ||
        lower.contains('freight') ||
        lower.contains('shipping') ||
        lower.contains('logistik') ||
        lower.contains('ongkir')) {
      tags.add('Affects Travel & Transport');
    }

    // Utilities / Living Costs
    if (lower.contains('pln') ||
        lower.contains('listrik') ||
        lower.contains('tarif') ||
        lower.contains('pajak') ||
        lower.contains('ppn') ||
        lower.contains('daya beli') ||
        lower.contains('subsidi')) {
      tags.add('Affects Household Bills');
    }

    if (tags.isEmpty) {
      tags.add('Affects General Economy');
    }

    return tags.toList();
  }

  // ==========================================
  // 📅 ECONOMIC EVENT TIMELINE
  // ==========================================

  /// Returns a curated timeline of scheduled and recent major macroeconomic events.
  List<EconomicCalendarEvent> getEconomicEvents({
    String country = 'ALL',
    EventImpactLevel? minImpact,
  }) {
    final now = DateTime.now();

    final allEvents = [
      EconomicCalendarEvent(
        id: 'evt_bi_rate_1',
        title: 'Bank Indonesia BI-Rate Announcement & Monetary Policy Review',
        countryCode: 'ID',
        countryName: 'Indonesia',
        flagEmoji: '🇮🇩',
        scheduledAt: DateTime(now.year, now.month, now.day, 14, 0),
        impactLevel: EventImpactLevel.high,
        category: 'Monetary Policy',
        description:
            'Bank Indonesia Board of Governors announces benchmark BI-Rate to anchor Rupiah stability and manage inflation expectations.',
        affectedAssets: [
          'Affects USD/IDR',
          'Affects Bank Loan Rates',
          'Affects Equities & Stocks'
        ],
        previousValue: '6.00%',
        forecastValue: '6.00%',
        actualValue: '6.00%',
        unit: '%',
        isCompleted: true,
        howItAffectsYou:
            'Keeps mortgage (KPR) and vehicle loan interest rates stable; helps protect Rupiah purchasing power against imported inflation.',
      ),
      EconomicCalendarEvent(
        id: 'evt_us_fomc_1',
        title: 'US Federal Reserve FOMC Interest Rate Decision & Press Conference',
        countryCode: 'US',
        countryName: 'United States',
        flagEmoji: '🇺🇸',
        scheduledAt: now.add(const Duration(days: 2, hours: 4)),
        impactLevel: EventImpactLevel.high,
        category: 'Monetary Policy',
        description:
            'Federal Open Market Committee (FOMC) determines the target range for the federal funds rate and forward balance sheet policy.',
        affectedAssets: [
          'Affects USD/IDR',
          'Affects Equities & Stocks',
          'Affects Gold & Metals',
          'Affects Crypto & Web3'
        ],
        previousValue: '5.00%',
        forecastValue: '4.75%',
        actualValue: null,
        unit: '%',
        isCompleted: false,
        howItAffectsYou:
            'A Fed rate cut typically softens the USD against IDR and boosts stock & crypto valuations while easing emerging market debt servicing.',
      ),
      EconomicCalendarEvent(
        id: 'evt_id_cpi_1',
        title: 'BPS Indonesia Consumer Price Index (CPI YoY) Inflation Release',
        countryCode: 'ID',
        countryName: 'Indonesia',
        flagEmoji: '🇮🇩',
        scheduledAt: now.add(const Duration(days: 5, hours: 2)),
        impactLevel: EventImpactLevel.high,
        category: 'Inflation',
        description:
            'Central Bureau of Statistics publishes nationwide headline and core inflation figures across food, transportation, and housing baskets.',
        affectedAssets: [
          'Affects Groceries & Food',
          'Affects Household Bills',
          'Affects USD/IDR'
        ],
        previousValue: '2.12%',
        forecastValue: '2.25%',
        actualValue: null,
        unit: '%',
        isCompleted: false,
        howItAffectsYou:
            'Directly indicates upcoming grocery price movements, food staples (sembako) inflation, and everyday dining expenses.',
      ),
      EconomicCalendarEvent(
        id: 'evt_us_nfp_1',
        title: 'US Non-Farm Payrolls (NFP) & Unemployment Rate',
        countryCode: 'US',
        countryName: 'United States',
        flagEmoji: '🇺🇸',
        scheduledAt: now.add(const Duration(days: 8, hours: 6)),
        impactLevel: EventImpactLevel.high,
        category: 'Employment',
        description:
            'Key monthly employment indicator measuring net payroll gains and wage inflation pressure in the United States.',
        affectedAssets: ['Affects USD/IDR', 'Affects Equities & Stocks'],
        previousValue: '254k',
        forecastValue: '140k',
        actualValue: null,
        unit: 'k',
        isCompleted: false,
        howItAffectsYou:
            'Spurs foreign exchange market volatility and shifts global investor capital between dollar assets and Asian markets.',
      ),
      EconomicCalendarEvent(
        id: 'evt_opec_1',
        title: 'OPEC+ Joint Ministerial Monitoring Committee (JMMC) Summit',
        countryCode: 'GLOBAL',
        countryName: 'Global / OPEC+',
        flagEmoji: '🛢️',
        scheduledAt: now.add(const Duration(days: 12)),
        impactLevel: EventImpactLevel.high,
        category: 'Commodity & Energy',
        description:
            'Major oil-producing nations review voluntary production cuts and assess global crude oil supply and demand balance.',
        affectedAssets: [
          'Affects Oil & BBM',
          'Affects Travel & Transport',
          'Affects Household Bills'
        ],
        previousValue: '-2.2M bpd',
        forecastValue: 'Extend cuts',
        actualValue: null,
        unit: 'bpd',
        isCompleted: false,
        howItAffectsYou:
            'Directly impacts Pertamina Pertamax/Dex fuel pump prices and freight delivery surcharges for online shopping.',
      ),
      EconomicCalendarEvent(
        id: 'evt_id_trade_1',
        title: 'Indonesia Trade Balance & Export-Import Surplus Report',
        countryCode: 'ID',
        countryName: 'Indonesia',
        flagEmoji: '🇮🇩',
        scheduledAt: now.subtract(const Duration(days: 3, hours: 2)),
        impactLevel: EventImpactLevel.medium,
        category: 'Trade & GDP',
        description:
            'BPS records bilateral trade balance driven by mineral processing (nickel, copper cathode) and palm oil exports.',
        affectedAssets: ['Affects USD/IDR', 'Affects Gold & Metals'],
        previousValue: '\$2.78B',
        forecastValue: '\$2.50B',
        actualValue: '\$3.26B',
        unit: 'B',
        isCompleted: true,
        howItAffectsYou:
            'Sustained trade surpluses bolster Bank Indonesia foreign exchange reserves and keep the Rupiah resilient against currency slides.',
      ),
      EconomicCalendarEvent(
        id: 'evt_ecb_rate_1',
        title: 'European Central Bank (ECB) Interest Rate Announcement',
        countryCode: 'EU',
        countryName: 'Eurozone',
        flagEmoji: '🇪🇺',
        scheduledAt: now.add(const Duration(days: 16)),
        impactLevel: EventImpactLevel.medium,
        category: 'Monetary Policy',
        description:
            'Governing Council of the ECB evaluates Eurozone inflation and industrial stagnation to decide monetary policy easing.',
        affectedAssets: ['Affects USD/IDR', 'Affects Equities & Stocks'],
        previousValue: '3.65%',
        forecastValue: '3.40%',
        actualValue: null,
        unit: '%',
        isCompleted: false,
        howItAffectsYou:
            'Impacts EUR/IDR exchange rates, affecting European travel budgets and imported consumer goods pricing.',
      ),
    ];

    var filtered = allEvents;
    if (country != 'ALL') {
      filtered = filtered.where((e) => e.countryCode == country).toList();
    }
    if (minImpact != null) {
      filtered = filtered.where((e) => e.impactLevel == minImpact).toList();
    }

    filtered.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return filtered;
  }

  // ==========================================
  // 🌐 RSS FEED RETRIEVAL & PARSING
  // ==========================================

  /// Fetch live RSS feed from Google News for localized economic queries.
  Future<List<EconomyNewsArticle>> _fetchFromLiveRss(bool isLocal) async {
    final query = isLocal
        ? 'ekonomi OR inflasi OR ihsg OR rupiah OR kripto OR minyak'
        : 'economy OR inflation OR stocks OR crypto OR oil OR war geopolitics';

    final hl = isLocal ? 'id' : 'en-US';
    final gl = isLocal ? 'ID' : 'US';
    final ceid = isLocal ? 'ID:id' : 'US:en';

    final url =
        'https://news.google.com/rss/search?q=${Uri.encodeComponent(query)}&hl=$hl&gl=$gl&ceid=$ceid';

    final response = await _dio.get<String>(
      url,
      options: Options(responseType: ResponseType.plain),
    );

    if (response.statusCode != 200 || response.data == null || response.data!.isEmpty) {
      return [];
    }

    return _parseRssFeed(response.data!, isLocal);
  }

  /// Parse RSS XML string into a structured list of [EconomyNewsArticle].
  List<EconomyNewsArticle> _parseRssFeed(String xmlString, bool isLocal) {
    final List<EconomyNewsArticle> results = [];

    final itemRegex = RegExp(r'<item>(.*?)</item>', dotAll: true, caseSensitive: false);
    final titleRegex = RegExp(r'<title>(.*?)</title>', dotAll: true, caseSensitive: false);
    final linkRegex = RegExp(r'<link>(.*?)</link>', dotAll: true, caseSensitive: false);
    final pubDateRegex = RegExp(r'<pubDate>(.*?)</pubDate>', dotAll: true, caseSensitive: false);
    final sourceRegex = RegExp(r'<source[^>]*>(.*?)</source>', dotAll: true, caseSensitive: false);
    final descRegex = RegExp(r'<description>(.*?)</description>', dotAll: true, caseSensitive: false);

    final matches = itemRegex.allMatches(xmlString);

    for (final match in matches) {
      final itemBlock = match.group(1) ?? '';

      final rawTitle = titleRegex.firstMatch(itemBlock)?.group(1) ?? '';
      final link = linkRegex.firstMatch(itemBlock)?.group(1) ?? '';
      final pubDateStr = pubDateRegex.firstMatch(itemBlock)?.group(1) ?? '';
      final rawSource = sourceRegex.firstMatch(itemBlock)?.group(1);
      final rawDesc = descRegex.firstMatch(itemBlock)?.group(1) ?? '';

      if (rawTitle.isEmpty) continue;

      // Clean title & source
      var cleanTitle = _cleanHtml(rawTitle);
      var source = rawSource != null ? _cleanHtml(rawSource) : 'Financial News';

      // Google News format: "Headline - Publisher Name"
      if (cleanTitle.contains(' - ')) {
        final parts = cleanTitle.split(' - ');
        if (parts.length > 1) {
          source = parts.last.trim();
          cleanTitle = parts.sublist(0, parts.length - 1).join(' - ').trim();
        }
      }

      final snippet = _cleanHtml(rawDesc);
      final pubDate = _parsePubDate(pubDateStr);
      final id = link.isNotEmpty ? link : '${cleanTitle.hashCode}';

      final category = _classifyCategory('$cleanTitle $snippet');
      final sentiment = _classifySentiment('$cleanTitle $snippet');
      final impactTags = extractImpactTags('$cleanTitle $snippet');

      results.add(
        EconomyNewsArticle(
          id: id,
          title: cleanTitle,
          snippet: snippet.isNotEmpty ? snippet : cleanTitle,
          url: link,
          source: source,
          publishedAt: pubDate,
          isLocal: isLocal,
          category: category,
          sentiment: sentiment,
          impactTags: impactTags,
        ),
      );
    }

    return results;
  }

  /// Classify article category based on economic and market keywords.
  EconomyNewsCategory _classifyCategory(String text) {
    final lower = text.toLowerCase();

    if (lower.contains('crypto') ||
        lower.contains('kripto') ||
        lower.contains('bitcoin') ||
        lower.contains('btc') ||
        lower.contains('ethereum') ||
        lower.contains('solana') ||
        lower.contains('blockchain') ||
        lower.contains('binance')) {
      return EconomyNewsCategory.crypto;
    }

    if (lower.contains('minyak') ||
        lower.contains('oil') ||
        lower.contains('brent') ||
        lower.contains('wti') ||
        lower.contains('crude') ||
        lower.contains('opec') ||
        lower.contains('bbm') ||
        lower.contains('energi') ||
        lower.contains('energy') ||
        lower.contains('emas') ||
        lower.contains('gold') ||
        lower.contains('nikel') ||
        lower.contains('nickel') ||
        lower.contains('komoditas') ||
        lower.contains('commodity')) {
      return EconomyNewsCategory.oil;
    }

    if (lower.contains('perang') ||
        lower.contains('war') ||
        lower.contains('konflik') ||
        lower.contains('conflict') ||
        lower.contains('geopolitik') ||
        lower.contains('geopolitical') ||
        lower.contains('sanksi') ||
        lower.contains('sanction') ||
        lower.contains('russia') ||
        lower.contains('rusia') ||
        lower.contains('ukraine') ||
        lower.contains('ukraina') ||
        lower.contains('gaza') ||
        lower.contains('israel') ||
        lower.contains('taiwan') ||
        lower.contains('red sea') ||
        lower.contains('laut merah')) {
      return EconomyNewsCategory.war;
    }

    if (lower.contains('saham') ||
        lower.contains('stock') ||
        lower.contains('ihsg') ||
        lower.contains('idx') ||
        lower.contains('wall street') ||
        lower.contains('nasdaq') ||
        lower.contains('s&p') ||
        lower.contains('dow jones') ||
        lower.contains('nikkei') ||
        lower.contains('bursa') ||
        lower.contains('ipo') ||
        lower.contains('dividen') ||
        lower.contains('dividend')) {
      return EconomyNewsCategory.stocks;
    }

    if (lower.contains('inflasi') ||
        lower.contains('inflation') ||
        lower.contains('cpi') ||
        lower.contains('bi-rate') ||
        lower.contains('suku bunga') ||
        lower.contains('interest rate') ||
        lower.contains('the fed') ||
        lower.contains('federal reserve') ||
        lower.contains('bank indonesia') ||
        lower.contains('daya beli') ||
        lower.contains('deflasi')) {
      return EconomyNewsCategory.inflation;
    }

    return EconomyNewsCategory.macro;
  }

  /// Classify market sentiment (Bullish, Bearish, or Neutral).
  MarketSentiment _classifySentiment(String text) {
    final lower = text.toLowerCase();

    const bullishKeywords = [
      'melonjak', 'menguat', 'rekor', 'naik', 'surges', 'rallies', 'rally',
      'jumps', 'gains', 'growth', 'optimis', 'bullish', 'melesat', 'untung',
      'terkerek', 'tumbuh', 'surplus', 'all-time high', 'ath', 'rebound'
    ];

    const bearishKeywords = [
      'anjlok', 'merosot', 'turun', 'melemah', 'jatuh', 'krisis', 'plunges',
      'drops', 'slumps', 'selloff', 'downturn', 'bearish', 'rugi', 'tertekan',
      'defisit', 'resesi', 'recession', 'terpuruk', 'tumbang', 'kekhawatiran'
    ];

    int bullScore = 0;
    int bearScore = 0;

    for (final kw in bullishKeywords) {
      if (lower.contains(kw)) bullScore++;
    }
    for (final kw in bearishKeywords) {
      if (lower.contains(kw)) bearScore++;
    }

    if (bullScore > bearScore) return MarketSentiment.bullish;
    if (bearScore > bullScore) return MarketSentiment.bearish;
    return MarketSentiment.neutral;
  }

  /// Strip HTML tags, CDATA, and decode common entities.
  String _cleanHtml(String html) {
    var text = html.replaceAll(RegExp(r'<!\[CDATA\[(.*?)\]\]>', dotAll: true), r'$1');
    text = text.replaceAll(RegExp(r'<[^>]*>'), ' ');
    text = text
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return text;
  }

  /// Robust RFC-822/ISO date parsing.
  DateTime _parsePubDate(String dateStr) {
    if (dateStr.isEmpty) return DateTime.now();
    try {
      return DateTime.parse(dateStr);
    } catch (_) {}

    // Fallback: simple RFC-822 / GMT parsing
    try {
      final sanitized = dateStr.replaceAll(RegExp(r'^[A-Za-z]+,\s*'), '');
      return DateTime.tryParse(sanitized) ?? DateTime.now();
    } catch (_) {
      return DateTime.now();
    }
  }

  // ==========================================
  // 💾 LOCAL CACHE PERSISTENCE
  // ==========================================

  Future<void> _saveToCache(List<EconomyNewsArticle> articles, bool isLocal) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '${_cacheKey}_${isLocal ? 'local' : 'intl'}';
      final jsonList = articles.take(30).map((a) => a.toJson()).toList();
      await prefs.setString(key, jsonEncode(jsonList));
    } catch (_) {}
  }

  Future<List<EconomyNewsArticle>> _loadFromCache(bool isLocal) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '${_cacheKey}_${isLocal ? 'local' : 'intl'}';
      final str = prefs.getString(key);
      if (str != null && str.isNotEmpty) {
        final list = jsonDecode(str) as List<dynamic>;
        return list.map((item) => EconomyNewsArticle.fromJson(item as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  // ==========================================
  // 📚 RICH OFFLINE BASELINE CATALOG
  // ==========================================

  List<EconomyNewsArticle> _getLocalBaseline() {
    final now = DateTime.now();
    return [
      EconomyNewsArticle(
        id: 'local_1',
        title: 'Bank Indonesia Tahan BI-Rate di 6,00% untuk Menjaga Stabilitas Rupiah',
        snippet: 'Gubernur BI menyatakan keputusan suku bunga konsisten dengan fokus stabilisasi nilai tukar rupiah dan pengendalian inflasi tahun 2026 dalam target sasaran 2,5±1%.',
        url: 'https://www.bi.go.id',
        source: 'Bank Indonesia',
        publishedAt: now.subtract(const Duration(minutes: 25)),
        isLocal: true,
        category: EconomyNewsCategory.inflation,
        sentiment: MarketSentiment.neutral,
        impactTags: const ['Affects USD/IDR', 'Affects Bank Loan Rates'],
      ),
      EconomyNewsArticle(
        id: 'local_2',
        title: 'IHSG Ditutup Menguat ke Level 7.780 Didorong Aksi Beli Bersih Asing pada Saham Perbankan',
        snippet: 'Indeks Harga Saham Gabungan (IHSG) melesat 0,85% dipimpin oleh kenaikan emiten big caps perbankan dan sektor energi terbarukan.',
        url: 'https://idx.co.id',
        source: 'CNBC Indonesia',
        publishedAt: now.subtract(const Duration(hours: 1, minutes: 10)),
        isLocal: true,
        category: EconomyNewsCategory.stocks,
        sentiment: MarketSentiment.bullish,
        impactTags: const ['Affects Equities & Stocks', 'Affects USD/IDR'],
      ),
      EconomyNewsArticle(
        id: 'local_3',
        title: 'BPS Catat Inflasi Pangan Melandai Menjelang Akhir Tahun',
        snippet: 'Badan Pusat Statistik melaporkan inflasi Indeks Harga Konsumen (IHK) terkendali di 2,12% YoY didorong oleh panen raya dan stabilnya harga beras.',
        url: 'https://www.bps.go.id',
        source: 'Antara News',
        publishedAt: now.subtract(const Duration(hours: 2, minutes: 40)),
        isLocal: true,
        category: EconomyNewsCategory.inflation,
        sentiment: MarketSentiment.bullish,
        impactTags: const ['Affects Groceries & Food', 'Affects Household Bills'],
      ),
      EconomyNewsArticle(
        id: 'local_4',
        title: 'OJK dan Bappebti Harmonisasi Regulasi Pengawasan Pasar Kripto Indonesia',
        snippet: 'Transisi pengawasan aset keuangan digital ke OJK memfokuskan perlindungan investor ritel dan mitigasi risiko volatilitas pasar kripto nasional.',
        url: 'https://ojk.go.id',
        source: 'Bisnis.com',
        publishedAt: now.subtract(const Duration(hours: 4)),
        isLocal: true,
        category: EconomyNewsCategory.crypto,
        sentiment: MarketSentiment.neutral,
        impactTags: const ['Affects Crypto & Web3'],
      ),
      EconomyNewsArticle(
        id: 'local_5',
        title: 'Kementerian ESDM Pastikan Skema Penyaluran Subsidi BBM Tepat Sasaran',
        snippet: 'Pemerintah merampungkan revisi aturan penyaluran Pertalite dan Solar guna menjaga defisit anggaran APBN di tengah dinamika harga minyak dunia.',
        url: 'https://esdm.go.id',
        source: 'Detik Finance',
        publishedAt: now.subtract(const Duration(hours: 5, minutes: 20)),
        isLocal: true,
        category: EconomyNewsCategory.oil,
        sentiment: MarketSentiment.neutral,
        impactTags: const ['Affects Oil & BBM', 'Affects Travel & Transport'],
      ),
      EconomyNewsArticle(
        id: 'local_6',
        title: 'Hilirisasi Nikel & Tembaga Catat Ekspor US\$ 32 Miliar, Surplus Neraca Dagang 52 Bulan Beruntun',
        snippet: 'Komoditas turunan nikel dan katoda tembaga mencatatkan rekor kontribusi tertinggi terhadap cadangan devisa nasional.',
        url: 'https://kemenperin.go.id',
        source: 'Kontan',
        publishedAt: now.subtract(const Duration(hours: 7)),
        isLocal: true,
        category: EconomyNewsCategory.oil,
        sentiment: MarketSentiment.bullish,
        impactTags: const ['Affects Gold & Metals', 'Affects USD/IDR'],
      ),
      EconomyNewsArticle(
        id: 'local_7',
        title: 'Kemenkeu Rilis Insentif Pajak PPN DTP Properti untuk Perkuat Daya Beli Kelas Menengah',
        snippet: 'Fasilitas PPN ditanggung pemerintah diperpanjang hingga akhir tahun guna menggairahkan sektor riil dan konsumsi rumah tangga domestik.',
        url: 'https://kemenkeu.go.id',
        source: 'Investor Daily',
        publishedAt: now.subtract(const Duration(hours: 9)),
        isLocal: true,
        category: EconomyNewsCategory.macro,
        sentiment: MarketSentiment.bullish,
        impactTags: const ['Affects Household Bills', 'Affects Bank Loan Rates'],
      ),
      EconomyNewsArticle(
        id: 'local_8',
        title: 'Antisipasi Dampak Geopolitik Timur Tengah, Pertamina Perkuat Cadangan Penyangga Minyak Nasional',
        snippet: 'Stok BBM nasional dipastikan aman berada di level 22-25 hari operasional meskipun eskalasi jalur pelayaran internasional meningkat.',
        url: 'https://pertamina.com',
        source: 'Kompas Bisnis',
        publishedAt: now.subtract(const Duration(hours: 12)),
        isLocal: true,
        category: EconomyNewsCategory.war,
        sentiment: MarketSentiment.neutral,
        impactTags: const ['Affects Oil & BBM', 'Affects Travel & Transport'],
      ),
    ];
  }

  List<EconomyNewsArticle> _getInternationalBaseline() {
    final now = DateTime.now();
    return [
      EconomyNewsArticle(
        id: 'intl_1',
        title: 'Federal Reserve Signals Measured Interest Rate Reductions Amid Steady US Labor Market',
        snippet: 'Fed officials emphasized a data-dependent strategy, balancing persistent core inflation pressures with cooling employment growth trends.',
        url: 'https://www.bloomberg.com',
        source: 'Bloomberg',
        publishedAt: now.subtract(const Duration(minutes: 18)),
        isLocal: false,
        category: EconomyNewsCategory.inflation,
        sentiment: MarketSentiment.neutral,
        impactTags: const ['Affects USD/IDR', 'Affects Equities & Stocks', 'Affects Bank Loan Rates'],
      ),
      EconomyNewsArticle(
        id: 'intl_2',
        title: 'Crude Oil Surges Past \$85 per Barrel as Escalating Middle East Tensions Threaten Supply Routes',
        snippet: 'Brent and WTI crude contracts climbed over 3% following military strikes near maritime shipping corridors, sparking supply constraint fears.',
        url: 'https://www.reuters.com',
        source: 'Reuters',
        publishedAt: now.subtract(const Duration(minutes: 45)),
        isLocal: false,
        category: EconomyNewsCategory.oil,
        sentiment: MarketSentiment.bearish,
        impactTags: const ['Affects Oil & BBM', 'Affects Travel & Transport'],
      ),
      EconomyNewsArticle(
        id: 'intl_3',
        title: 'Bitcoin Rallies Toward All-Time High Led by Surge in Spot ETF Institutional Capital Inflows',
        snippet: 'Net weekly inflows into digital asset funds surpassed \$2.2 billion as institutional adoption continues to accelerate across global wealth managers.',
        url: 'https://www.coindesk.com',
        source: 'CoinDesk',
        publishedAt: now.subtract(const Duration(hours: 1, minutes: 30)),
        isLocal: false,
        category: EconomyNewsCategory.crypto,
        sentiment: MarketSentiment.bullish,
        impactTags: const ['Affects Crypto & Web3', 'Affects Equities & Stocks'],
      ),
      EconomyNewsArticle(
        id: 'intl_4',
        title: 'S&P 500 and Nasdaq Hit Record Highs as Semiconductor & AI Earnings Outperform Wall St Estimates',
        snippet: 'Tech bellwethers propelled US equity indices upward after robust data center capital expenditure guidance eased fears of an AI spending slowdown.',
        url: 'https://www.cnbc.com',
        source: 'CNBC',
        publishedAt: now.subtract(const Duration(hours: 2, minutes: 15)),
        isLocal: false,
        category: EconomyNewsCategory.stocks,
        sentiment: MarketSentiment.bullish,
        impactTags: const ['Affects Equities & Stocks'],
      ),
      EconomyNewsArticle(
        id: 'intl_5',
        title: 'Gold Soars to Historic Peak as Central Banks & Investors Seek Geopolitical Safe Havens',
        snippet: 'Spot gold crossed \$2,680 per ounce driven by persistent central bank reserve diversification and heightened risk aversion in global financial markets.',
        url: 'https://www.ft.com',
        source: 'Financial Times',
        publishedAt: now.subtract(const Duration(hours: 3, minutes: 45)),
        isLocal: false,
        category: EconomyNewsCategory.oil,
        sentiment: MarketSentiment.bullish,
        impactTags: const ['Affects Gold & Metals', 'Affects USD/IDR'],
      ),
      EconomyNewsArticle(
        id: 'intl_6',
        title: 'Geopolitical Conflict Shipping Disruption Adds Pressure to Global Freight Rates & Supply Chains',
        snippet: 'Vessel re-routing around the Cape of Good Hope has increased transit times by 14 days, impacting container freight rates between Asia and Europe.',
        url: 'https://www.wsj.com',
        source: 'Wall Street Journal',
        publishedAt: now.subtract(const Duration(hours: 5)),
        isLocal: false,
        category: EconomyNewsCategory.war,
        sentiment: MarketSentiment.bearish,
        impactTags: const ['Affects Travel & Transport', 'Affects Groceries & Food'],
      ),
      EconomyNewsArticle(
        id: 'intl_7',
        title: 'OPEC+ Confirms Extension of Voluntary 2.2 Million Barrel per Day Oil Production Reductions',
        snippet: 'The oil cartel reaffirmed its commitment to market stability, adjusting output quotas in response to seasonal demand variations.',
        url: 'https://www.reuters.com',
        source: 'Reuters',
        publishedAt: now.subtract(const Duration(hours: 8)),
        isLocal: false,
        category: EconomyNewsCategory.oil,
        sentiment: MarketSentiment.neutral,
        impactTags: const ['Affects Oil & BBM'],
      ),
      EconomyNewsArticle(
        id: 'intl_8',
        title: 'European Central Bank Weighs Accelerated Rate Cuts as Eurozone Manufacturing Remains Subdued',
        snippet: 'Policymakers signal openness to lowering benchmark rates below 3.0% to revive sluggish industrial activity across Germany and France.',
        url: 'https://www.economist.com',
        source: 'The Economist',
        publishedAt: now.subtract(const Duration(hours: 11)),
        isLocal: false,
        category: EconomyNewsCategory.macro,
        sentiment: MarketSentiment.neutral,
        impactTags: const ['Affects Equities & Stocks', 'Affects Bank Loan Rates'],
      ),
    ];
  }
}
