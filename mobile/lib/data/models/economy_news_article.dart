/// Categories of economic and financial news.
enum EconomyNewsCategory {
  all,
  inflation,
  stocks,
  crypto,
  oil,
  war,
  macro;

  String get label {
    switch (this) {
      case EconomyNewsCategory.all:
        return 'All';
      case EconomyNewsCategory.inflation:
        return 'Inflation & Rates';
      case EconomyNewsCategory.stocks:
        return 'Stocks & Markets';
      case EconomyNewsCategory.crypto:
        return 'Crypto';
      case EconomyNewsCategory.oil:
        return 'Oil & Commodities';
      case EconomyNewsCategory.war:
        return 'War & Geopolitics';
      case EconomyNewsCategory.macro:
        return 'Macro Economy';
    }
  }

  String get iconEmoji {
    switch (this) {
      case EconomyNewsCategory.all:
        return '🌐';
      case EconomyNewsCategory.inflation:
        return '📈';
      case EconomyNewsCategory.stocks:
        return '📊';
      case EconomyNewsCategory.crypto:
        return '🪙';
      case EconomyNewsCategory.oil:
        return '🛢️';
      case EconomyNewsCategory.war:
        return '⚔️';
      case EconomyNewsCategory.macro:
        return '🏛️';
    }
  }
}

/// Market sentiment indication derived from headline & context.
enum MarketSentiment {
  bullish,
  bearish,
  neutral;

  String get label {
    switch (this) {
      case MarketSentiment.bullish:
        return 'Bullish';
      case MarketSentiment.bearish:
        return 'Bearish';
      case MarketSentiment.neutral:
        return 'Neutral';
    }
  }
}

/// Represents an economic or financial news article item.
class EconomyNewsArticle {
  final String id;
  final String title;
  final String snippet;
  final String url;
  final String source;
  final DateTime publishedAt;
  final bool isLocal; // true for domestic/local (e.g. Indonesia), false for International/Global
  final EconomyNewsCategory category;
  final MarketSentiment sentiment;
  final bool isBookmarked;
  final String? imageUrl;

  final List<String> impactTags;
  final String? personalizationReason;
  final double relevanceScore;

  const EconomyNewsArticle({
    required this.id,
    required this.title,
    required this.snippet,
    required this.url,
    required this.source,
    required this.publishedAt,
    required this.isLocal,
    required this.category,
    required this.sentiment,
    this.isBookmarked = false,
    this.imageUrl,
    this.impactTags = const [],
    this.personalizationReason,
    this.relevanceScore = 0.0,
  });

  /// Approximate human-readable relative time string.
  String get timeAgo {
    final diff = DateTime.now().difference(publishedAt);
    if (diff.inDays > 7) {
      return '${(diff.inDays / 7).floor()}w ago';
    } else if (diff.inDays >= 1) {
      return '${diff.inDays}d ago';
    } else if (diff.inHours >= 1) {
      return '${diff.inHours}h ago';
    } else if (diff.inMinutes >= 1) {
      return '${diff.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  EconomyNewsArticle copyWith({
    String? id,
    String? title,
    String? snippet,
    String? url,
    String? source,
    DateTime? publishedAt,
    bool? isLocal,
    EconomyNewsCategory? category,
    MarketSentiment? sentiment,
    bool? isBookmarked,
    String? imageUrl,
    List<String>? impactTags,
    String? personalizationReason,
    double? relevanceScore,
  }) {
    return EconomyNewsArticle(
      id: id ?? this.id,
      title: title ?? this.title,
      snippet: snippet ?? this.snippet,
      url: url ?? this.url,
      source: source ?? this.source,
      publishedAt: publishedAt ?? this.publishedAt,
      isLocal: isLocal ?? this.isLocal,
      category: category ?? this.category,
      sentiment: sentiment ?? this.sentiment,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      imageUrl: imageUrl ?? this.imageUrl,
      impactTags: impactTags ?? this.impactTags,
      personalizationReason: personalizationReason ?? this.personalizationReason,
      relevanceScore: relevanceScore ?? this.relevanceScore,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'snippet': snippet,
      'url': url,
      'source': source,
      'publishedAt': publishedAt.toIso8601String(),
      'isLocal': isLocal,
      'category': category.name,
      'sentiment': sentiment.name,
      'isBookmarked': isBookmarked,
      'imageUrl': imageUrl,
      'impactTags': impactTags,
      'personalizationReason': personalizationReason,
      'relevanceScore': relevanceScore,
    };
  }

  factory EconomyNewsArticle.fromJson(Map<String, dynamic> json) {
    return EconomyNewsArticle(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      snippet: json['snippet'] as String? ?? '',
      url: json['url'] as String? ?? '',
      source: json['source'] as String? ?? 'Financial News',
      publishedAt: json['publishedAt'] != null
          ? DateTime.tryParse(json['publishedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      isLocal: json['isLocal'] as bool? ?? false,
      category: EconomyNewsCategory.values.firstWhere(
        (c) => c.name == json['category'],
        orElse: () => EconomyNewsCategory.macro,
      ),
      sentiment: MarketSentiment.values.firstWhere(
        (s) => s.name == json['sentiment'],
        orElse: () => MarketSentiment.neutral,
      ),
      isBookmarked: json['isBookmarked'] as bool? ?? false,
      imageUrl: json['imageUrl'] as String?,
      impactTags: (json['impactTags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      personalizationReason: json['personalizationReason'] as String?,
      relevanceScore: (json['relevanceScore'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
