import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/economy_news_article.dart';
import 'package:peggy/domain/services/economy_news_service.dart';
import 'package:peggy/presentation/screens/economy_news_screen.dart';

/// Compact economic pulse widget for the Dashboard.
/// Displays breaking economic news highlights with 1-tap navigation to the News screen.
class EconomicPulseCard extends StatefulWidget {
  const EconomicPulseCard({super.key});

  @override
  State<EconomicPulseCard> createState() => _EconomicPulseCardState();
}

class _EconomicPulseCardState extends State<EconomicPulseCard> {
  final EconomyNewsService _newsService = EconomyNewsService();
  EconomyNewsArticle? _headline;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHeadline();
  }

  Future<void> _loadHeadline() async {
    try {
      final articles = await _newsService.getNews(isLocal: true);
      if (mounted) {
        setState(() {
          _headline = articles.isNotEmpty ? articles.first : null;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox.shrink();
    }

    if (_headline == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EconomyNewsScreen()),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.feed_outlined, color: Colors.teal.shade700, size: 13),
                          const SizedBox(width: 4),
                          Text(
                            'ECONOMIC PULSE',
                            style: TextStyle(
                              color: Colors.teal.shade800,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _headline!.source,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'All News →',
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _headline!.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '${_headline!.category.iconEmoji} ${_headline!.category.label}',
                      style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '• ${_headline!.timeAgo}',
                      style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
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
}
