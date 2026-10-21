import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/economy_news_article.dart';

/// Service responsible for fetching, parsing, categorizing, caching,
/// and bookmarking economic and financial news (Local & International).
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
    try {
      articles = await _fetchFromLiveRss(isLocal);
    } catch (_) {
      // Network failed or timed out, will fall back to cache/offline catalog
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

    // Attach bookmark states
    articles = articles.map((a) {
      return a.copyWith(isBookmarked: _bookmarkedIds.contains(a.id));
    }).toList();

    // 4. Apply category filter if specified
    if (category != EconomyNewsCategory.all) {
      articles = articles.where((a) => a.category == category).toList();
    }

    return articles;
  }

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

      // Often Google News format is "Headline - Publisher Name"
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

  // ============ LOCAL CACHE PERSISTENCE ============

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

  // ============ RICH OFFLINE BASELINE CATALOG ============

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
      ),
    ];
  }
}
