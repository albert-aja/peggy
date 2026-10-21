import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/economy_news_article.dart';
import 'package:peggy/domain/services/economy_news_service.dart';

class EconomyNewsScreen extends StatefulWidget {
  final bool initialIsLocal;

  const EconomyNewsScreen({
    super.key,
    this.initialIsLocal = true,
  });

  @override
  State<EconomyNewsScreen> createState() => _EconomyNewsScreenState();
}

class _EconomyNewsScreenState extends State<EconomyNewsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final EconomyNewsService _newsService = EconomyNewsService();

  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  EconomyNewsCategory _selectedCategory = EconomyNewsCategory.all;
  bool _onlyBookmarks = false;

  bool _isLoadingLocal = true;
  bool _isLoadingIntl = true;
  List<EconomyNewsArticle> _localArticles = [];
  List<EconomyNewsArticle> _intlArticles = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialIsLocal ? 0 : 1,
    );
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });

    _loadArticles();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadArticles({bool forceRefresh = false}) async {
    setState(() {
      _isLoadingLocal = true;
      _isLoadingIntl = true;
    });

    final localFuture = _newsService.getNews(
      isLocal: true,
      category: EconomyNewsCategory.all,
      forceRefresh: forceRefresh,
    );

    final intlFuture = _newsService.getNews(
      isLocal: false,
      category: EconomyNewsCategory.all,
      forceRefresh: forceRefresh,
    );

    final results = await Future.wait([localFuture, intlFuture]);

    if (mounted) {
      setState(() {
        _localArticles = results[0];
        _intlArticles = results[1];
        _isLoadingLocal = false;
        _isLoadingIntl = false;
      });
    }
  }

  List<EconomyNewsArticle> _filterArticles(List<EconomyNewsArticle> rawList) {
    return rawList.where((article) {
      if (_onlyBookmarks && !article.isBookmarked) return false;
      if (_selectedCategory != EconomyNewsCategory.all &&
          article.category != _selectedCategory) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final inTitle = article.title.toLowerCase().contains(_searchQuery);
        final inSnippet = article.snippet.toLowerCase().contains(_searchQuery);
        final inSource = article.source.toLowerCase().contains(_searchQuery);
        if (!inTitle && !inSnippet && !inSource) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _toggleBookmark(EconomyNewsArticle article) async {
    final newStatus = await _newsService.toggleBookmark(article);
    setState(() {
      _localArticles = _localArticles.map((a) {
        return a.id == article.id ? a.copyWith(isBookmarked: newStatus) : a;
      }).toList();
      _intlArticles = _intlArticles.map((a) {
        return a.id == article.id ? a.copyWith(isBookmarked: newStatus) : a;
      }).toList();
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.darkBg,
          content: Text(
            newStatus ? 'Article saved to bookmarks' : 'Article removed from bookmarks',
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      );
    }
  }

  Future<void> _launchArticleUrl(String url) async {
    if (url.isEmpty) return;
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  void _showArticleDetail(EconomyNewsArticle article) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF101926),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(context).viewInsets.bottom + 28,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Category, Sentiment & Source Row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${article.category.iconEmoji} ${article.category.label}',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildSentimentBadge(article.sentiment),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      article.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: article.isBookmarked ? AppColors.accent : Colors.white70,
                      size: 22,
                    ),
                    onPressed: () {
                      _toggleBookmark(article);
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Headline
              Text(
                article.title,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              // Source & Time
              Row(
                children: [
                  const Icon(Icons.source_outlined, color: Colors.white54, size: 14),
                  const SizedBox(width: 5),
                  Text(
                    article.source,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('•', style: TextStyle(color: Colors.white38)),
                  const SizedBox(width: 8),
                  Text(
                    article.timeAgo,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: article.isLocal ? Colors.green.shade900 : Colors.blue.shade900,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      article.isLocal ? '🇮🇩 Local' : '🌐 Global',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 16),
              // Snippet & Context
              Text(
                article.snippet,
                style: GoogleFonts.inter(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 14,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 24),
              // Open in browser button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _launchArticleUrl(article.url);
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text('Read Full Story on ${article.source}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.darkBg,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSentimentBadge(MarketSentiment sentiment) {
    Color bg;
    Color fg;
    IconData icon;

    switch (sentiment) {
      case MarketSentiment.bullish:
        bg = Colors.green.withValues(alpha: 0.15);
        fg = Colors.greenAccent;
        icon = Icons.trending_up;
        break;
      case MarketSentiment.bearish:
        bg = Colors.red.withValues(alpha: 0.15);
        fg = Colors.redAccent;
        icon = Icons.trending_down;
        break;
      case MarketSentiment.neutral:
        bg = Colors.blueGrey.withValues(alpha: 0.15);
        fg = Colors.white70;
        icon = Icons.horizontal_rule;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: fg, size: 13),
          const SizedBox(width: 4),
          Text(
            sentiment.label,
            style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C131F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF101926),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: const InputDecoration(
                  hintText: 'Search economic headlines, inflation, oil...',
                  hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
                  border: InputBorder.none,
                ),
              )
            : Text(
                'Economy News',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              color: Colors.white70,
              size: 20,
            ),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _searchController.clear();
                  _isSearching = false;
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
          IconButton(
            icon: Icon(
              _onlyBookmarks ? Icons.bookmark : Icons.bookmark_border,
              color: _onlyBookmarks ? AppColors.accent : Colors.white70,
              size: 20,
            ),
            tooltip: 'Saved Articles',
            onPressed: () {
              setState(() {
                _onlyBookmarks = !_onlyBookmarks;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70, size: 20),
            tooltip: 'Refresh Feeds',
            onPressed: () => _loadArticles(forceRefresh: true),
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.white12, width: 1)),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppColors.accent,
              indicatorWeight: 3,
              labelColor: AppColors.accent,
              unselectedLabelColor: Colors.white54,
              labelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold),
              tabs: const [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('🇮🇩', style: TextStyle(fontSize: 16)),
                      SizedBox(width: 8),
                      Text('Local Economy'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('🌐', style: TextStyle(fontSize: 16)),
                      SizedBox(width: 8),
                      Text('International'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Filter Chips Carousel
          _buildFilterChips(),
          // Tab View Body
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildNewsList(
                  articles: _filterArticles(_localArticles),
                  isLoading: _isLoadingLocal,
                  isLocal: true,
                ),
                _buildNewsList(
                  articles: _filterArticles(_intlArticles),
                  isLoading: _isLoadingIntl,
                  isLocal: false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      color: const Color(0xFF0F1724),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: EconomyNewsCategory.values.map((cat) {
            final isSelected = _selectedCategory == cat;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text('${cat.iconEmoji} ${cat.label}'),
                selected: isSelected,
                onSelected: (val) {
                  setState(() {
                    _selectedCategory = cat;
                  });
                },
                backgroundColor: const Color(0xFF162032),
                selectedColor: AppColors.accent.withValues(alpha: 0.25),
                checkmarkColor: AppColors.accent,
                labelStyle: TextStyle(
                  color: isSelected ? AppColors.accent : Colors.white70,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                side: BorderSide(
                  color: isSelected ? AppColors.accent : Colors.white12,
                  width: 1,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildNewsList({
    required List<EconomyNewsArticle> articles,
    required bool isLoading,
    required bool isLocal,
  }) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    if (articles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _onlyBookmarks ? Icons.bookmark_border : Icons.newspaper_outlined,
                size: 54,
                color: Colors.white24,
              ),
              const SizedBox(height: 16),
              Text(
                _onlyBookmarks
                    ? 'No saved articles yet'
                    : 'No economic news found for this topic',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _onlyBookmarks
                    ? 'Tap the bookmark icon on any article to save it for later reference.'
                    : 'Try selecting "All" or updating your search terms.',
                style: const TextStyle(color: Colors.white38, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              if (_selectedCategory != EconomyNewsCategory.all ||
                  _searchQuery.isNotEmpty ||
                  _onlyBookmarks) ...[
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedCategory = EconomyNewsCategory.all;
                      _onlyBookmarks = false;
                      _searchController.clear();
                    });
                  },
                  child: const Text('Reset Filters', style: TextStyle(color: AppColors.accent)),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // Top trending headline as a hero card, followed by the rest
    final topArticle = articles.first;
    final otherArticles = articles.skip(1).toList();

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: const Color(0xFF101926),
      onRefresh: () => _loadArticles(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          // Hero Top Story
          _buildHeroCard(topArticle),
          const SizedBox(height: 16),
          // Section title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.flash_on, color: AppColors.accent, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Latest Updates (${articles.length})',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // List of other stories
          ...otherArticles.map((article) => _buildArticleCard(article)),
        ],
      ),
    );
  }

  Widget _buildHeroCard(EconomyNewsArticle article) {
    return GestureDetector(
      onTap: () => _showArticleDetail(article),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.35), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.red.shade900.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.fiber_manual_record, color: Colors.redAccent, size: 8),
                      SizedBox(width: 4),
                      Text(
                        'FEATURED',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  article.source,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  article.timeAgo,
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    article.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                    color: article.isBookmarked ? AppColors.accent : Colors.white38,
                    size: 20,
                  ),
                  onPressed: () => _toggleBookmark(article),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              article.title,
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              article.snippet,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${article.category.iconEmoji} ${article.category.label}',
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ),
                const SizedBox(width: 8),
                _buildSentimentBadge(article.sentiment),
                const Spacer(),
                const Text(
                  'Tap for insight →',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArticleCard(EconomyNewsArticle article) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF141D2D),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _showArticleDetail(article),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 9,
                      backgroundColor: Colors.white12,
                      child: Text(
                        article.source.isNotEmpty ? article.source[0] : 'N',
                        style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        article.source,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      article.timeAgo,
                      style: const TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _toggleBookmark(article),
                      child: Icon(
                        article.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                        color: article.isBookmarked ? AppColors.accent : Colors.white38,
                        size: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  article.title,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  article.snippet,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${article.category.iconEmoji} ${article.category.label}',
                        style: const TextStyle(color: Colors.white60, fontSize: 10),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildSentimentBadge(article.sentiment),
                    const Spacer(),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 12),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
