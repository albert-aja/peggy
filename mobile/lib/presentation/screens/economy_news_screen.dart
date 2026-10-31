import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/economy_news_article.dart';
import 'package:peggy/data/models/economic_calendar_event.dart';
import 'package:peggy/domain/education/services/economy_glossary_matcher.dart';
import 'package:peggy/domain/services/economy_news_service.dart';
import 'package:peggy/core/services/tts_service.dart';
import 'package:peggy/domain/education/services/personal_financial_notes_service.dart';
import 'package:peggy/presentation/screens/education/personal_financial_notes_screen.dart';
import 'package:peggy/presentation/screens/education/concept_detail_screen.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';

class EconomyNewsScreen extends StatefulWidget {
  final bool initialIsLocal;
  final int initialTabIndex;

  const EconomyNewsScreen({
    super.key,
    this.initialIsLocal = true,
    this.initialTabIndex = 0,
  });

  @override
  State<EconomyNewsScreen> createState() => _EconomyNewsScreenState();
}

class _EconomyNewsScreenState extends State<EconomyNewsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final EconomyNewsService _newsService = EconomyNewsService();
  final TtsService _ttsService = TtsService();
  final PersonalFinancialNotesService _notesService = PersonalFinancialNotesService();

  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  EconomyNewsCategory _selectedCategory = EconomyNewsCategory.all;
  String? _selectedImpactTag;
  bool _onlyBookmarks = false;

  bool _isLoadingLocal = true;
  bool _isLoadingIntl = true;
  bool _isLoadingPersonalized = true;

  List<EconomyNewsArticle> _localArticles = [];
  List<EconomyNewsArticle> _intlArticles = [];
  List<EconomyNewsArticle> _personalizedArticles = [];

  List<String> _userCurrencies = ['IDR', 'USD'];
  List<String> _userCategories = [
    'Food & Dining',
    'Transportation',
    'Bills & Utilities',
  ];

  // Event Timeline State
  List<EconomicCalendarEvent> _calendarEvents = [];
  String _selectedEventCountry = 'ALL';
  EventImpactLevel? _selectedEventImpact;
  String _selectedEventStatus = 'ALL'; // 'ALL', 'UPCOMING', 'COMPLETED'

  static const List<String> _commonImpactTags = [
    'Affects USD/IDR',
    'Affects Oil & BBM',
    'Affects Groceries & Food',
    'Affects Bank Loan Rates',
    'Affects Equities & Stocks',
    'Affects Crypto & Web3',
    'Affects Gold & Metals',
    'Affects Household Bills',
    'Affects Travel & Transport',
  ];

  @override
  void initState() {
    super.initState();
    _notesService.init();
    final defaultIndex = widget.initialTabIndex != 0
        ? widget.initialTabIndex
        : (widget.initialIsLocal ? 0 : 1);

    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: defaultIndex.clamp(0, 3),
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
    _ttsService.stop();
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadArticles({bool forceRefresh = false}) async {
    setState(() {
      _isLoadingLocal = true;
      _isLoadingIntl = true;
      _isLoadingPersonalized = true;
    });

    // Detect user profile
    final currencies = await _newsService.detectUserCurrencies();
    final categories = await _newsService.detectUserSpendingCategories();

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

    final personalizedFuture = _newsService.getPersonalizedNews(
      userCurrencies: currencies,
      userSpendingCategories: categories,
      forceRefresh: forceRefresh,
    );

    final events = _newsService.getEconomicEvents();

    final results = await Future.wait([
      localFuture,
      intlFuture,
      personalizedFuture,
    ]);

    if (mounted) {
      setState(() {
        _userCurrencies = currencies;
        _userCategories = categories;
        _localArticles = results[0];
        _intlArticles = results[1];
        _personalizedArticles = results[2];
        _calendarEvents = events;
        _isLoadingLocal = false;
        _isLoadingIntl = false;
        _isLoadingPersonalized = false;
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
      if (_selectedImpactTag != null &&
          !article.impactTags.contains(_selectedImpactTag)) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final inTitle = article.title.toLowerCase().contains(_searchQuery);
        final inSnippet = article.snippet.toLowerCase().contains(_searchQuery);
        final inSource = article.source.toLowerCase().contains(_searchQuery);
        final inTags = article.impactTags.any(
          (t) => t.toLowerCase().contains(_searchQuery),
        );
        if (!inTitle && !inSnippet && !inSource && !inTags) return false;
      }
      return true;
    }).toList();
  }

  List<EconomicCalendarEvent> _filterEvents() {
    return _calendarEvents.where((event) {
      if (_selectedEventCountry != 'ALL' &&
          event.countryCode != _selectedEventCountry) {
        return false;
      }
      if (_selectedEventImpact != null &&
          event.impactLevel != _selectedEventImpact) {
        return false;
      }
      if (_selectedEventStatus == 'UPCOMING' &&
          !event.isUpcoming &&
          !event.isToday) {
        return false;
      }
      if (_selectedEventStatus == 'COMPLETED' && !event.isCompleted) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final inTitle = event.title.toLowerCase().contains(_searchQuery);
        final inDesc = event.description.toLowerCase().contains(_searchQuery);
        final inCountry = event.countryName.toLowerCase().contains(
          _searchQuery,
        );
        final inAssets = event.affectedAssets.any(
          (a) => a.toLowerCase().contains(_searchQuery),
        );
        if (!inTitle && !inDesc && !inCountry && !inAssets) return false;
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
      _personalizedArticles = _personalizedArticles.map((a) {
        return a.id == article.id ? a.copyWith(isBookmarked: newStatus) : a;
      }).toList();
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryNavy,
          content: Text(
            newStatus
                ? 'Article saved to bookmarks'
                : 'Article removed from bookmarks',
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

  Widget _buildGlossaryText(
    String text,
    TextStyle style, {
    int? maxLines,
    TextOverflow? overflow,
  }) {
    final matches = EconomyGlossaryMatcher.findMatches(text);
    if (matches.isEmpty) {
      return Text(text, style: style, maxLines: maxLines, overflow: overflow);
    }

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Semantics(
            button: true,
            label: 'Explain ${match.text}',
            child: GestureDetector(
              onTap: () => _showGlossaryDefinition(match),
              child: Text(
                text.substring(match.start, match.end),
                style: style.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.accent.withValues(alpha: 0.8),
                  decorationStyle: TextDecorationStyle.dotted,
                ),
              ),
            ),
          ),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));

    return Text.rich(
      TextSpan(children: spans),
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  void _showGlossaryDefinition(EconomyGlossaryMatch match) {
    final concept = match.concept;
    String selectedLocale = ThemeProvider().locale;
    if (selectedLocale != 'id' && selectedLocale != 'en') {
      selectedLocale = 'en';
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => StatefulBuilder(
        builder: (modalContext, setModalState) {
          final isIndonesian = selectedLocale == 'id';

          return SafeArea(
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(modalContext).size.height * 0.72,
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Top row: Matched Term Badge & Action Buttons & Language Switcher [ ID | EN ]
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryNavy.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.2)),
                          ),
                          child: Text(
                            match.text,
                            style: GoogleFonts.inter(
                              color: AppColors.primaryNavy,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Spacer(),

                        // 1-tap TTS Audio Pronunciation button
                        ListenableBuilder(
                          listenable: _ttsService,
                          builder: (context, _) {
                            final isSpeaking = _ttsService.isPlayingId('glossary_${concept.id}_$selectedLocale');
                            return IconButton(
                              icon: Icon(
                                isSpeaking ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
                                color: isSpeaking ? Colors.amber.shade700 : AppColors.primaryNavy,
                                size: 21,
                              ),
                              tooltip: isIndonesian ? 'Dengarkan Pengucapan' : 'Audio Pronunciation',
                              onPressed: () {
                                _ttsService.pronounceTerm(
                                  id: 'glossary_${concept.id}_$selectedLocale',
                                  term: concept.getTitle(selectedLocale),
                                  definition: concept.getDefinition(selectedLocale),
                                  locale: selectedLocale,
                                );
                              },
                            );
                          },
                        ),

                        // Direct Bookmark to Personal Financial Notes button
                        ListenableBuilder(
                          listenable: _notesService,
                          builder: (context, _) {
                            final isBookmarked = _notesService.isBookmarked(concept.id);
                            return IconButton(
                              icon: Icon(
                                isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                color: isBookmarked ? Colors.amber.shade700 : const Color(0xFF64748B),
                                size: 21,
                              ),
                              tooltip: isIndonesian ? 'Simpan ke Catatan Finansial' : 'Bookmark to Financial Notes',
                              onPressed: () async {
                                final nowSaved = await _notesService.toggleBookmark(
                                  conceptId: concept.id,
                                  conceptTitle: concept.getTitle(selectedLocale),
                                  category: concept.getCategory(selectedLocale),
                                  preferredLocale: selectedLocale,
                                );
                                setModalState(() {});
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        nowSaved
                                            ? (isIndonesian
                                                ? 'Disimpan ke Catatan Finansial'
                                                : 'Bookmarked to Personal Financial Notes')
                                            : (isIndonesian
                                                ? 'Dihapus dari Catatan Finansial'
                                                : 'Removed from Notes'),
                                      ),
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                }
                              },
                            );
                          },
                        ),

                        // Interactive Bilingual Switcher
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: () => setModalState(() => selectedLocale = 'id'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isIndonesian ? AppColors.accent : Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    'ID',
                                    style: TextStyle(
                                      color: isIndonesian ? Colors.black : Colors.white70,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setModalState(() => selectedLocale = 'en'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: !isIndonesian ? AppColors.accent : Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    'EN',
                                    style: TextStyle(
                                      color: !isIndonesian ? Colors.black : Colors.white70,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Localized Concept Title
                    Text(
                      concept.getTitle(selectedLocale),
                      style: GoogleFonts.inter(
                        color: const Color(0xFF0F172A),
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Category Pill
                    Text(
                      concept.getCategory(selectedLocale),
                      style: GoogleFonts.inter(
                        color: AppColors.primaryNavy,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Localized Short Description
                    Text(
                      concept.getShortDescription(selectedLocale),
                      style: GoogleFonts.inter(
                        color: const Color(0xFF475569),
                        fontSize: 13.5,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Core Definition Box
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.menu_book, color: AppColors.primaryNavy, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                isIndonesian ? 'Definisi Lengkap' : 'Core Definition',
                                style: GoogleFonts.inter(
                                  color: AppColors.primaryNavy,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            concept.getDefinition(selectedLocale),
                            style: GoogleFonts.inter(
                              color: const Color(0xFF334155),
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Personal Financial Note Banner if bookmarked
                    ListenableBuilder(
                      listenable: _notesService,
                      builder: (context, _) {
                        final note = _notesService.getNote(concept.id);
                        if (note == null) return const SizedBox.shrink();

                        return Container(
                          margin: const EdgeInsets.only(top: 14),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.bookmark_rounded, color: Colors.amber.shade800, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    isIndonesian
                                        ? 'Tersimpan di Catatan Pribadi'
                                        : 'Saved in Personal Financial Notes',
                                    style: GoogleFonts.inter(
                                      color: Colors.amber.shade900,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              if (note.note.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  note.note,
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFF475569),
                                    fontSize: 12,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    // Full Entry Navigation Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const ValueKey('glossary_read_full_entry_button'),
                        onPressed: concept.definition.trim().isEmpty
                            ? null
                            : () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ConceptDetailScreen(
                                      concept: concept,
                                      initialLocale: selectedLocale,
                                    ),
                                  ),
                                );
                              },
                        icon: const Icon(Icons.arrow_forward, size: 16),
                        label: Text(
                          isIndonesian ? 'Buka Penjelasan Lengkap di Ensiklopedia' : 'Read full entry',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryNavy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // 🏷️ MODAL: ARTICLE DETAIL & IMPACT
  // ==========================================

  void _showArticleDetail(EconomyNewsArticle article) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(context).viewInsets.bottom + 28,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                // Category, Sentiment & Source Row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryNavy.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${article.category.iconEmoji} ${article.category.label}',
                        style: const TextStyle(
                          color: AppColors.primaryNavy,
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
                        article.isBookmarked
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                        color: article.isBookmarked
                            ? Colors.amber.shade700
                            : const Color(0xFF64748B),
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
                _buildGlossaryText(
                  article.title,
                  GoogleFonts.inter(
                    color: const Color(0xFF0F172A),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                // Source & Time
                Row(
                  children: [
                    const Icon(
                      Icons.source_outlined,
                      color: Color(0xFF64748B),
                      size: 14,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      article.source,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('•', style: TextStyle(color: Color(0xFFCBD5E1))),
                    const SizedBox(width: 8),
                    Text(
                      article.timeAgo,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: article.isLocal
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: article.isLocal
                              ? const Color(0xFFA7F3D0)
                              : const Color(0xFFBFDBFE),
                        ),
                      ),
                      child: Text(
                        article.isLocal ? '🇮🇩 Local' : '🌐 Global',
                        style: TextStyle(
                          color: article.isLocal
                              ? const Color(0xFF065F46)
                              : const Color(0xFF1D4ED8),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 1-Tap Offline TTS News Audio Reader
                ListenableBuilder(
                  listenable: _ttsService,
                  builder: (context, _) {
                    final isPlaying = _ttsService.isPlayingId('news_${article.id}');
                    final isLocal = article.isLocal;

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isPlaying
                            ? const Color(0xFFEFF6FF)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isPlaying
                              ? AppColors.primaryBlue
                              : AppColors.cardBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: isPlaying ? AppColors.primaryBlue : AppColors.primaryNavy,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.volume_up_rounded,
                              color: Colors.white,
                              size: 17,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isPlaying
                                      ? 'Memutar Audio Berita (TTS)...'
                                      : 'Dengarkan Berita Ini (Audio TTS)',
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFF0F172A),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  isLocal
                                      ? 'Bahasa Indonesia (Lokal) • 1-Tap'
                                      : 'English (Global Market) • 1-Tap',
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFF64748B),
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              final textToRead =
                                  '${article.title}. ${article.snippet}';
                              _ttsService.speak(
                                id: 'news_${article.id}',
                                text: textToRead,
                                locale: isLocal ? 'id' : 'en',
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryNavy,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              isPlaying ? 'Stop' : 'Listen',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                const Divider(color: AppColors.cardBorder, height: 1),
                const SizedBox(height: 14),

                // Impact Tagging Section
                if (article.impactTags.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        color: Colors.amber.shade800,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'MARKET & COST OF LIVING IMPACT',
                        style: GoogleFonts.inter(
                          color: Colors.amber.shade900,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: article.impactTags.map((tag) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFFFDE68A),
                          ),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            color: Color(0xFFB45309),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                ],

                // Personal Relevance Highlight
                if (article.personalizationReason != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFBFDBFE),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          color: AppColors.primaryNavy,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'WHY THIS MATTERS TO YOU',
                                style: GoogleFonts.inter(
                                  color: AppColors.primaryNavy,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                article.personalizationReason!,
                                style: const TextStyle(
                                  color: Color(0xFF1E3A8A),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Snippet & Context
                _buildGlossaryText(
                  article.snippet,
                  GoogleFonts.inter(
                    color: const Color(0xFF334155),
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
                      backgroundColor: AppColors.primaryNavy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // 📅 MODAL: ECONOMIC EVENT DETAIL
  // ==========================================

  void _showEventDetail(EconomicCalendarEvent event) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(context).viewInsets.bottom + 28,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(event.flagEmoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Text(
                      event.countryName,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: event.impactLevel == EventImpactLevel.high
                            ? const Color(0xFFFEF2F2)
                            : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: event.impactLevel == EventImpactLevel.high
                              ? const Color(0xFFFECACA)
                              : const Color(0xFFFDE68A),
                        ),
                      ),
                      child: Text(
                        '${event.impactLevel.badgeEmoji} ${event.impactLevel.label}',
                        style: TextStyle(
                          color: event.impactLevel == EventImpactLevel.high
                              ? const Color(0xFFDC2626)
                              : const Color(0xFFD97706),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: event.isCompleted
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: event.isCompleted
                              ? const Color(0xFFA7F3D0)
                              : const Color(0xFFBFDBFE),
                        ),
                      ),
                      child: Text(
                        event.relativeTimeStatus,
                        style: TextStyle(
                          color: event.isCompleted
                              ? const Color(0xFF059669)
                              : const Color(0xFF2563EB),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  event.title,
                  style: GoogleFonts.inter(
                    color: const Color(0xFF0F172A),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Category: ${event.category}',
                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                ),
                const SizedBox(height: 16),
                const Divider(color: AppColors.cardBorder, height: 1),
                const SizedBox(height: 16),

                // Numbers Grid
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      _buildMetricCol('Previous', event.previousValue ?? '-'),
                      Container(width: 1, height: 32, color: AppColors.cardBorder),
                      _buildMetricCol('Forecast', event.forecastValue ?? '-'),
                      Container(width: 1, height: 32, color: AppColors.cardBorder),
                      _buildMetricCol(
                        'Actual',
                        event.actualValue ?? 'Pending',
                        isHighlight: event.actualValue != null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // How it affects you box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet,
                            color: Colors.amber.shade800,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'HOW THIS AFFECTS YOUR WALLET',
                            style: GoogleFonts.inter(
                              color: Colors.amber.shade900,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        event.howItAffectsYou,
                        style: const TextStyle(
                          color: Color(0xFF334155),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Description
                Text(
                  event.description,
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),

                // Affected assets
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: event.affectedAssets.map((asset) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        asset,
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 11,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMetricCol(
    String label,
    String value, {
    bool isHighlight = false,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white38, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: isHighlight ? AppColors.accent : Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // ⚙️ MODAL: CUSTOMIZE PERSONALIZATION
  // ==========================================

  void _showPersonalizationTuning() {
    final availableCurrencies = ['IDR', 'USD', 'EUR', 'SGD', 'JPY', 'GBP'];
    final availableCategories = [
      'Food & Dining',
      'Transportation',
      'Bills & Utilities',
      'Groceries',
      'Shopping',
      'Investments',
      'Travel',
    ];

    final tempCurrencies = List<String>.from(_userCurrencies);
    final tempCategories = List<String>.from(_userCategories);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 28,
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
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Personalize Your News Feed',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF0F172A),
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Select which currencies you hold and your priority spending categories to curate news specifically for you.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Currencies Tracked',
                    style: TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: availableCurrencies.map((c) {
                      final isSelected = tempCurrencies.contains(c);
                      return FilterChip(
                        label: Text(c),
                        selected: isSelected,
                        onSelected: (val) {
                          setModalState(() {
                            if (val) {
                              tempCurrencies.add(c);
                            } else {
                              if (tempCurrencies.length > 1)
                                tempCurrencies.remove(c);
                            }
                          });
                        },
                        backgroundColor: Colors.white,
                        selectedColor: AppColors.primaryNavy,
                        checkmarkColor: Colors.white,
                        side: BorderSide(
                          color: isSelected ? AppColors.primaryNavy : AppColors.cardBorder,
                        ),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : const Color(0xFF475569),
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Priority Spending Habits',
                    style: TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: availableCategories.map((cat) {
                      final isSelected = tempCategories.contains(cat);
                      return FilterChip(
                        label: Text(cat),
                        selected: isSelected,
                        onSelected: (val) {
                          setModalState(() {
                            if (val) {
                              tempCategories.add(cat);
                            } else {
                              if (tempCategories.length > 1)
                                tempCategories.remove(cat);
                            }
                          });
                        },
                        backgroundColor: Colors.white,
                        selectedColor: AppColors.primaryNavy,
                        checkmarkColor: Colors.white,
                        side: BorderSide(
                          color: isSelected ? AppColors.primaryNavy : AppColors.cardBorder,
                        ),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : const Color(0xFF475569),
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            await _newsService
                                .resetPersonalizationPreferences();
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) _loadArticles();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF475569),
                            side: const BorderSide(color: AppColors.cardBorder),
                          ),
                          child: const Text('Reset Auto'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            await _newsService.savePersonalizationPreferences(
                              currencies: tempCurrencies,
                              categories: tempCategories,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) _loadArticles();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryNavy,
                            foregroundColor: Colors.white,
                            elevation: 0,
                          ),
                          child: const Text(
                            'Save & Apply',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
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
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceSoft,
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white,
            size: 18,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: const InputDecoration(
                  hintText: 'Search headlines, USD, oil, inflation...',
                  hintStyle: TextStyle(color: Colors.white60, fontSize: 13),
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
              color: Colors.white,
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
              color: _onlyBookmarks ? Colors.amberAccent : Colors.white,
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
            icon: const Icon(Icons.note_alt_outlined, color: Colors.white, size: 20),
            tooltip: 'Personal Financial Notes & Bookmarks',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const PersonalFinancialNotesScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white, size: 20),
            tooltip: 'Refresh Feeds',
            onPressed: () => _loadArticles(forceRefresh: true),
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: AppColors.primaryNavy,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
              tabs: const [
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('🇮🇩', style: TextStyle(fontSize: 14)),
                      SizedBox(width: 6),
                      Text('Local Economy'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('🌐', style: TextStyle(fontSize: 14)),
                      SizedBox(width: 6),
                      Text('International'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('⭐', style: TextStyle(fontSize: 14)),
                      SizedBox(width: 6),
                      Text('For You'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('📅', style: TextStyle(fontSize: 14)),
                      SizedBox(width: 6),
                      Text('Event Timeline'),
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
          // Filter Chips Carousel (for News tabs)
          if (_tabController.index < 3) ...[
            _buildFilterChips(),
            _buildImpactFilterChips(),
          ],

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
                _buildPersonalizedTab(),
                _buildEventTimelineTab(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildAudioPlayerBar(),
    );
  }

  Widget _buildAudioPlayerBar() {
    return ListenableBuilder(
      listenable: _ttsService,
      builder: (context, _) {
        final state = _ttsService.state;
        if (state.activeId == null && !state.isPlaying) {
          return const SizedBox.shrink();
        }
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            border: const Border(
              top: BorderSide(color: AppColors.cardBorder, width: 1),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryNavy.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    color: AppColors.primaryNavy,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.isPlaying ? 'Reading Audio...' : 'Audio Paused',
                        style: const TextStyle(
                          color: AppColors.primaryNavy,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        state.text ?? 'Economic Audio',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    state.isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_filled_rounded,
                    color: AppColors.primaryNavy,
                    size: 26,
                  ),
                  tooltip: state.isPlaying ? 'Pause' : 'Resume',
                  onPressed: () {
                    if (state.isPlaying) {
                      _ttsService.pause();
                    } else {
                      _ttsService.resume();
                    }
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.stop_circle_outlined, color: Color(0xFF94A3B8), size: 24),
                  tooltip: 'Stop & Dismiss',
                  onPressed: () => _ttsService.stop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        color: Colors.white,
      ),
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
                backgroundColor: Colors.white,
                selectedColor: AppColors.primaryNavy,
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFF475569),
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                side: BorderSide(
                  color: isSelected ? AppColors.primaryNavy : AppColors.cardBorder,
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

  Widget _buildImpactFilterChips() {
    return Container(
      padding: const EdgeInsets.only(bottom: 6),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                label: const Text('⚡ All Impacts'),
                selected: _selectedImpactTag == null,
                onSelected: (val) {
                  setState(() {
                    _selectedImpactTag = null;
                  });
                },
                backgroundColor: Colors.white,
                selectedColor: const Color(0xFFFFFBEB),
                checkmarkColor: const Color(0xFFB45309),
                labelStyle: TextStyle(
                  color: _selectedImpactTag == null
                      ? const Color(0xFFB45309)
                      : const Color(0xFF64748B),
                  fontSize: 11,
                  fontWeight: _selectedImpactTag == null
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
                side: BorderSide(
                  color: _selectedImpactTag == null
                      ? const Color(0xFFFDE68A)
                      : AppColors.cardBorder,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            ..._commonImpactTags.map((tag) {
              final isSelected = _selectedImpactTag == tag;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: Text(tag),
                  selected: isSelected,
                  onSelected: (val) {
                    setState(() {
                      _selectedImpactTag = isSelected ? null : tag;
                    });
                  },
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0xFFFFFBEB),
                  checkmarkColor: const Color(0xFFB45309),
                  labelStyle: TextStyle(
                    color: isSelected ? const Color(0xFFB45309) : const Color(0xFF64748B),
                    fontSize: 11,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                  side: BorderSide(
                    color: isSelected ? const Color(0xFFFDE68A) : AppColors.cardBorder,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              );
            }),
          ],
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
      return _buildEmptyState();
    }

    final topArticle = articles.first;
    final otherArticles = articles.skip(1).toList();

    return RefreshIndicator(
      color: AppColors.primaryNavy,
      backgroundColor: Colors.white,
      onRefresh: () => _loadArticles(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          _buildHeroCard(topArticle),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.flash_on, color: AppColors.primaryNavy, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Latest Updates (${articles.length})',
                  style: GoogleFonts.inter(
                    color: const Color(0xFF0F172A),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ...otherArticles.map((article) => _buildArticleCard(article)),
        ],
      ),
    );
  }

  // ==========================================
  // ⭐ FOR YOU (PERSONALIZED TAB)
  // ==========================================

  Widget _buildPersonalizedTab() {
    if (_isLoadingPersonalized) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    final articles = _filterArticles(_personalizedArticles);

    return RefreshIndicator(
      color: AppColors.primaryNavy,
      backgroundColor: Colors.white,
      onRefresh: () => _loadArticles(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          // Personalization Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFEFF6FF),
                  Color(0xFFF8FAFC),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFBFDBFE),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      color: AppColors.primaryNavy,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'TAILORED FOR YOUR FINANCIAL PROFILE',
                      style: GoogleFonts.inter(
                        color: AppColors.primaryNavy,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: _showPersonalizationTuning,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.tune, color: AppColors.primaryNavy, size: 12),
                            SizedBox(width: 4),
                            Text(
                              'Tune',
                              style: TextStyle(
                                color: AppColors.primaryNavy,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Curated from your active currencies (${_userCurrencies.join(', ')}) & top expense habits (${_userCategories.take(2).join(', ')}).',
                  style: const TextStyle(color: Color(0xFF475569), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (articles.isEmpty)
            _buildEmptyState()
          else ...[
            ...articles.map(
              (article) => _buildArticleCard(article, isPersonalizedView: true),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // 📅 EVENT TIMELINE TAB
  // ==========================================

  Widget _buildEventTimelineTab() {
    final events = _filterEvents();

    return Column(
      children: [
        // Event Country & Status Filter Bar
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
          ),
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildEventCountryChip('ALL', '🌐 All Markets'),
                    _buildEventCountryChip('ID', '🇮🇩 Indonesia'),
                    _buildEventCountryChip('US', '🇺🇸 United States'),
                    _buildEventCountryChip('EU', '🇪🇺 Eurozone'),
                    _buildEventCountryChip('GLOBAL', '🛢️ OPEC+ / Global'),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildEventImpactToggle('ALL', 'All Events'),
                    _buildEventImpactToggle('HIGH', '🔥 High Impact Only'),
                    _buildEventStatusToggle('UPCOMING', '⏳ Upcoming'),
                    _buildEventStatusToggle('COMPLETED', '✅ Past Results'),
                  ],
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: events.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.event_busy,
                          size: 50,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No scheduled economic events match filter',
                          style: TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedEventCountry = 'ALL';
                              _selectedEventImpact = null;
                              _selectedEventStatus = 'ALL';
                            });
                          },
                          child: const Text(
                            'Reset Timeline Filters',
                            style: TextStyle(color: AppColors.primaryNavy, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                  itemCount: events.length,
                  itemBuilder: (context, idx) {
                    final event = events[idx];
                    return _buildTimelineEventCard(event);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEventCountryChip(String code, String label) {
    final isSelected = _selectedEventCountry == code;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (val) {
          setState(() {
            _selectedEventCountry = code;
          });
        },
        backgroundColor: Colors.white,
        selectedColor: AppColors.primaryNavy,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : const Color(0xFF475569),
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        side: BorderSide(color: isSelected ? AppColors.primaryNavy : AppColors.cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildEventImpactToggle(String key, String label) {
    final isSelected = key == 'ALL'
        ? _selectedEventImpact == null
        : _selectedEventImpact == EventImpactLevel.high;

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (val) {
          setState(() {
            _selectedEventImpact = key == 'ALL' ? null : EventImpactLevel.high;
          });
        },
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFFFEF2F2),
        checkmarkColor: const Color(0xFFDC2626),
        labelStyle: TextStyle(
          color: isSelected ? const Color(0xFFDC2626) : const Color(0xFF64748B),
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        side: BorderSide(color: isSelected ? const Color(0xFFFECACA) : AppColors.cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildEventStatusToggle(String status, String label) {
    final isSelected = _selectedEventStatus == status;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (val) {
          setState(() {
            _selectedEventStatus = isSelected ? 'ALL' : status;
          });
        },
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFFEFF6FF),
        checkmarkColor: const Color(0xFF2563EB),
        labelStyle: TextStyle(
          color: isSelected ? const Color(0xFF2563EB) : const Color(0xFF64748B),
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        side: BorderSide(
          color: isSelected ? const Color(0xFFBFDBFE) : AppColors.cardBorder,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildTimelineEventCard(EconomicCalendarEvent event) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: event.isToday
              ? AppColors.primaryNavy
              : AppColors.cardBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _showEventDetail(event),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(event.flagEmoji, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 6),
                    Text(
                      event.countryName,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: event.impactLevel == EventImpactLevel.high
                            ? const Color(0xFFFEF2F2)
                            : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: event.impactLevel == EventImpactLevel.high
                              ? const Color(0xFFFECACA)
                              : const Color(0xFFFDE68A),
                        ),
                      ),
                      child: Text(
                        '${event.impactLevel.badgeEmoji} ${event.impactLevel.label}',
                        style: TextStyle(
                          color: event.impactLevel == EventImpactLevel.high
                              ? const Color(0xFFDC2626)
                              : const Color(0xFFD97706),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: event.isCompleted
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: event.isCompleted
                              ? const Color(0xFFA7F3D0)
                              : const Color(0xFFBFDBFE),
                        ),
                      ),
                      child: Text(
                        event.relativeTimeStatus,
                        style: TextStyle(
                          color: event.isCompleted
                              ? const Color(0xFF059669)
                              : const Color(0xFF2563EB),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  event.title,
                  style: GoogleFonts.inter(
                    color: const Color(0xFF0F172A),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),

                // Metrics row: Previous / Forecast / Actual
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Prev: ${event.previousValue ?? '-'}',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        'Forecast: ${event.forecastValue ?? '-'}',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        'Actual: ${event.actualValue ?? 'Pending'}',
                        style: TextStyle(
                          color: event.actualValue != null
                              ? AppColors.primaryNavy
                              : const Color(0xFF94A3B8),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Affected assets tags
                Wrap(
                  spacing: 4,
                  children: event.affectedAssets.map((asset) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        asset,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 10,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // 📰 ARTICLE CARDS & UI PIECES
  // ==========================================

  Widget _buildHeroCard(EconomyNewsArticle article) {
    return GestureDetector(
      onTap: () => _showArticleDetail(article),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primaryNavy, AppColors.primaryBlue],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryNavy.withValues(alpha: 0.25),
              blurRadius: 12,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.fiber_manual_record,
                        color: Colors.amber,
                        size: 8,
                      ),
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
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  article.timeAgo,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
                const SizedBox(width: 6),
                ListenableBuilder(
                  listenable: _ttsService,
                  builder: (context, _) {
                    final isSpeaking = _ttsService.isPlayingId('article_${article.id}');
                    return IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(
                        isSpeaking ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
                        color: isSpeaking ? Colors.amberAccent : Colors.white,
                        size: 20,
                      ),
                      tooltip: 'Listen to Summary',
                      onPressed: () {
                        _ttsService.speak(
                          id: 'article_${article.id}',
                          text: '${article.title}. ${article.snippet}',
                          locale: article.isLocal ? 'id' : 'en',
                        );
                      },
                    );
                  },
                ),
                const SizedBox(width: 6),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    article.isBookmarked
                        ? Icons.bookmark
                        : Icons.bookmark_border,
                    color: article.isBookmarked
                        ? Colors.amberAccent
                        : Colors.white70,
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
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),

            // Impact tags row
            if (article.impactTags.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                children: article.impactTags.take(2).map((tag) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '⚡ $tag',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
            ],

            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${article.category.iconEmoji} ${article.category.label}',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
                const SizedBox(width: 8),
                _buildSentimentBadge(article.sentiment),
                const Spacer(),
                const Text(
                  'Tap for insight →',
                  style: TextStyle(
                    color: Colors.white,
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

  Widget _buildArticleCard(
    EconomyNewsArticle article, {
    bool isPersonalizedView = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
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
                // Personalized match reason header
                if (isPersonalizedView &&
                    article.personalizationReason != null) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        color: AppColors.primaryNavy,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          article.personalizationReason!,
                          style: const TextStyle(
                            color: AppColors.primaryNavy,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                ],

                Row(
                  children: [
                    CircleAvatar(
                      radius: 9,
                      backgroundColor: AppColors.primaryNavy.withValues(alpha: 0.08),
                      child: Text(
                        article.source.isNotEmpty ? article.source[0] : 'N',
                        style: const TextStyle(
                          color: AppColors.primaryNavy,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        article.source,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      article.timeAgo,
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ListenableBuilder(
                      listenable: _ttsService,
                      builder: (context, _) {
                        final isSpeaking = _ttsService.isPlayingId('article_${article.id}');
                        return GestureDetector(
                          onTap: () {
                            _ttsService.speak(
                              id: 'article_${article.id}',
                              text: '${article.title}. ${article.snippet}',
                              locale: article.isLocal ? 'id' : 'en',
                            );
                          },
                          child: Icon(
                            isSpeaking ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
                            color: isSpeaking ? Colors.amber.shade700 : const Color(0xFF64748B),
                            size: 18,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _toggleBookmark(article),
                      child: Icon(
                        article.isBookmarked
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                        color: article.isBookmarked
                            ? Colors.amber.shade700
                            : const Color(0xFF94A3B8),
                        size: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  article.title,
                  style: GoogleFonts.inter(
                    color: const Color(0xFF0F172A),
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
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),

                // Impact Tags Badges
                if (article.impactTags.isNotEmpty) ...[
                  Wrap(
                    spacing: 4,
                    children: article.impactTags.take(2).map((tag) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Text(
                          '⚡ $tag',
                          style: const TextStyle(
                            color: Color(0xFFB45309),
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                ],

                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${article.category.iconEmoji} ${article.category.label}',
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildSentimentBadge(article.sentiment),
                    const Spacer(),
                    const Icon(
                      Icons.arrow_forward_ios,
                      color: Color(0xFFCBD5E1),
                      size: 12,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _onlyBookmarks ? Icons.bookmark_border : Icons.newspaper_outlined,
              size: 54,
              color: const Color(0xFF94A3B8),
            ),
            const SizedBox(height: 16),
            Text(
              _onlyBookmarks
                  ? 'No saved articles yet'
                  : 'No economic news found for this topic',
              style: const TextStyle(
                color: Color(0xFF0F172A),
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
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
              textAlign: TextAlign.center,
            ),
            if (_selectedCategory != EconomyNewsCategory.all ||
                _searchQuery.isNotEmpty ||
                _onlyBookmarks ||
                _selectedImpactTag != null) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedCategory = EconomyNewsCategory.all;
                    _selectedImpactTag = null;
                    _onlyBookmarks = false;
                    _searchController.clear();
                  });
                },
                child: const Text(
                  'Reset Filters',
                  style: TextStyle(color: AppColors.primaryNavy, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}