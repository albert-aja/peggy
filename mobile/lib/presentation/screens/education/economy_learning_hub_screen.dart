import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/domain/education/models/course_model.dart';
import 'package:peggy/domain/education/models/economy_concept_model.dart';
import 'package:peggy/domain/education/models/economy_event_model.dart';
import 'package:peggy/domain/education/services/economy_encyclopedia_service.dart';
import 'package:peggy/domain/education/services/economy_events_service.dart';
import 'package:peggy/domain/education/services/learning_courses_service.dart';
import 'package:peggy/domain/education/services/learning_progress_service.dart';
import 'package:peggy/core/services/tts_service.dart';
import 'package:peggy/domain/education/services/personal_financial_notes_service.dart';
import 'package:peggy/presentation/screens/education/personal_financial_notes_screen.dart';
import 'package:peggy/presentation/screens/education/concept_detail_screen.dart';
import 'package:peggy/presentation/screens/education/event_detail_screen.dart';
import 'package:peggy/presentation/screens/education/interactive_lesson_player_screen.dart';
import 'package:peggy/presentation/screens/economy_news_screen.dart';
import 'package:peggy/presentation/screens/achievements_screen.dart';

class EconomyLearningHubScreen extends StatefulWidget {
  final VoidCallback onOpenDlcManager;

  const EconomyLearningHubScreen({super.key, required this.onOpenDlcManager});

  @override
  State<EconomyLearningHubScreen> createState() => _EconomyLearningHubScreenState();
}

class _EconomyLearningHubScreenState extends State<EconomyLearningHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _encyclopediaSearch = '';
  String _selectedCategory = 'All';
  String _eventSearch = '';
  final _notesService = PersonalFinancialNotesService();
  final _ttsService = TtsService();

  @override
  void initState() {
    super.initState();
    _notesService.init();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LearningProgressService(),
      builder: (context, _) {
        final progress = LearningProgressService();

        return Scaffold(
          backgroundColor: const Color(0xFF0C131F),
          appBar: AppBar(
            backgroundColor: const Color(0xFF101926),
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              'Economy Learning System',
              style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            actions: [
              // Streak & XP tappable
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AchievementsScreen()),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.local_fire_department, color: Colors.orange, size: 20),
                      const SizedBox(width: 3),
                      Text(
                        '${progress.streakDays}',
                        style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(width: 10),
                      // XP
                      const Icon(Icons.diamond, color: Colors.lightBlueAccent, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '${progress.userXp} XP',
                        style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.emoji_events_rounded, color: Colors.amberAccent, size: 20),
                tooltip: 'Achievements & Badges',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AchievementsScreen()),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.newspaper_rounded, color: Colors.tealAccent, size: 20),
                tooltip: 'Live Economy News',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const EconomyNewsScreen()),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.bookmarks_rounded, color: Colors.amberAccent, size: 20),
                tooltip: 'Personal Financial Notes & Bookmarks',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PersonalFinancialNotesScreen()),
                  );
                },
              ),
              // DLC settings button
              IconButton(
                icon: const Icon(Icons.tune, color: Colors.white70, size: 20),
                tooltip: 'DLC Manager',
                onPressed: widget.onOpenDlcManager,
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.tealAccent,
              indicatorWeight: 3,
              labelColor: Colors.tealAccent,
              unselectedLabelColor: Colors.white54,
              labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold),
              tabs: const [
                Tab(icon: Icon(Icons.school, size: 20), text: 'Courses'),
                Tab(icon: Icon(Icons.menu_book, size: 20), text: 'Encyclopedia'),
                Tab(icon: Icon(Icons.history_edu, size: 20), text: 'Events'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildCoursesTab(progress),
              _buildEncyclopediaTab(),
              _buildEventsTab(),
            ],
          ),
        );
      },
    );
  }

  // ===========================================================================
  // TAB 1: DUOLINGO-STYLE COURSES & PATH
  // ===========================================================================
  Widget _buildCoursesTab(LearningProgressService progress) {
    final courses = LearningCoursesService.allCourses;
    final primaryCourse = courses.first;

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: primaryCourse.units.length,
      itemBuilder: (context, uIdx) {
        final unit = primaryCourse.units[uIdx];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Unit Banner
            Container(
              margin: const EdgeInsets.only(bottom: 24),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: unit.themeColor,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: unit.themeColor.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.school, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          unit.title,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          unit.description,
                          style: GoogleFonts.inter(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Duolingo-style Path Nodes
            Center(
              child: Column(
                children: List.generate(unit.lessons.length, (lIdx) {
                  final lesson = unit.lessons[lIdx];
                  final isCompleted = progress.isLessonCompleted(lesson.id);
                  final isPreviousCompleted = lIdx == 0 || progress.isLessonCompleted(unit.lessons[lIdx - 1].id);
                  final isLocked = !isPreviousCompleted && !isCompleted;

                  Color nodeColor = const Color(0xFF263238);
                  if (isCompleted) {
                    nodeColor = Colors.amber;
                  } else if (!isLocked) {
                    nodeColor = unit.themeColor;
                  }

                  IconData nodeIcon = lesson.type == 'quiz' ? Icons.emoji_events : Icons.play_arrow;
                  if (isCompleted) nodeIcon = Icons.check;
                  else if (isLocked) nodeIcon = Icons.lock;

                  return Column(
                    children: [
                      GestureDetector(
                        onTap: isLocked
                            ? () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Complete previous lesson to unlock!')),
                                );
                              }
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => InteractiveLessonPlayerScreen(lesson: lesson),
                                  ),
                                );
                              },
                        child: Column(
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                color: nodeColor,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: nodeColor.withValues(alpha: 0.45),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Icon(nodeIcon, color: Colors.white, size: 30),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              lesson.title,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isLocked ? Colors.white38 : Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '+${lesson.xpReward} XP',
                              style: GoogleFonts.inter(fontSize: 10, color: Colors.amberAccent),
                            ),
                          ],
                        ),
                      ),
                      if (lIdx < unit.lessons.length - 1)
                        Container(
                          width: 5,
                          height: 32,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: isCompleted ? Colors.amber : Colors.white12,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                    ],
                  );
                }),
              ),
            ),

            const SizedBox(height: 34),
          ],
        );
      },
    );
  }

  // ===========================================================================
  // TAB 2: ECONOMIC ENCYCLOPEDIA (SEARCHABLE REFERENCE)
  // ===========================================================================
  Widget _buildEncyclopediaTab() {
    final filteredConcepts = EconomyEncyclopediaService.search(
      _encyclopediaSearch,
      category: _selectedCategory,
    );

    return Column(
      children: [
        // Search Box
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            style: GoogleFonts.inter(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search concepts, terms & definitions...',
              hintStyle: GoogleFonts.inter(color: Colors.white38, fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: Colors.tealAccent, size: 20),
              filled: true,
              fillColor: const Color(0xFF131D2B),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (val) => setState(() => _encyclopediaSearch = val),
          ),
        ),

        // Category Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: EconomyEncyclopediaService.categories.map((cat) {
              final isSelected = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(cat),
                  selected: isSelected,
                  selectedColor: Colors.tealAccent,
                  backgroundColor: const Color(0xFF14202F),
                  labelStyle: GoogleFonts.inter(
                    color: isSelected ? Colors.black87 : Colors.white70,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                ),
              );
            }).toList(),
          ),
        ),

        // Personal Notes Access Banner
        ListenableBuilder(
          listenable: _notesService,
          builder: (context, _) {
            final count = _notesService.notes.length;
            return Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF142236),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.25)),
              ),
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PersonalFinancialNotesScreen(),
                    ),
                  );
                },
                child: Row(
                  children: [
                    const Icon(Icons.bookmark_added_rounded, color: Colors.amberAccent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        count > 0
                            ? '$count Concepts Bookmarked to Financial Notes'
                            : 'Personal Financial Notes (0 Bookmarks)',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 12),
                  ],
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 6),

        // Concept List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: filteredConcepts.length,
            itemBuilder: (context, idx) {
              final c = filteredConcepts[idx];

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF121B28),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.title,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.blueAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          c.category,
                          style: GoogleFonts.inter(
                            color: Colors.lightBlueAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      c.shortDescription,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(color: Colors.white70, fontSize: 12.5, height: 1.35),
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 1-tap TTS Audio Pronunciation
                      ListenableBuilder(
                        listenable: _ttsService,
                        builder: (context, _) {
                          final isSpeaking = _ttsService.isPlayingId('hub_${c.id}');
                          return IconButton(
                            icon: Icon(
                              isSpeaking ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
                              color: isSpeaking ? Colors.amberAccent : Colors.lightBlueAccent,
                              size: 20,
                            ),
                            tooltip: 'Pronounce Term',
                            onPressed: () {
                              _ttsService.pronounceTerm(
                                id: 'hub_${c.id}',
                                term: c.title,
                                definition: c.shortDescription,
                                locale: 'en',
                              );
                            },
                          );
                        },
                      ),
                      // Bookmark toggle
                      ListenableBuilder(
                        listenable: _notesService,
                        builder: (context, _) {
                          final isBookmarked = _notesService.isBookmarked(c.id);
                          return IconButton(
                            icon: Icon(
                              isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                              color: isBookmarked ? Colors.amberAccent : Colors.white38,
                              size: 20,
                            ),
                            tooltip: 'Bookmark Concept',
                            onPressed: () {
                              _notesService.toggleBookmark(
                                conceptId: c.id,
                                conceptTitle: c.title,
                                category: c.category,
                              );
                            },
                          );
                        },
                      ),
                      const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 12),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ConceptDetailScreen(concept: c)),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // TAB 3: HISTORICAL ECONOMIC EVENTS
  // ===========================================================================
  Widget _buildEventsTab() {
    final filteredEvents = EconomyEventsService.search(_eventSearch);

    return Column(
      children: [
        // Search Box
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            style: GoogleFonts.inter(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search historical crises, bubbles, and shocks...',
              hintStyle: GoogleFonts.inter(color: Colors.white38, fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: Colors.purpleAccent, size: 20),
              filled: true,
              fillColor: const Color(0xFF131D2B),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (val) => setState(() => _eventSearch = val),
          ),
        ),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: filteredEvents.length,
            itemBuilder: (context, idx) {
              final e = filteredEvents[idx];

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF121B28),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.amberAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      e.timeSpanText,
                      style: GoogleFonts.inter(
                        color: Colors.amberAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  title: Text(
                    e.title,
                    style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${e.category} • ${e.geographicScope}',
                      style: GoogleFonts.inter(color: Colors.white54, fontSize: 12),
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 14),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => EventDetailScreen(event: e)),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
