import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/domain/education/models/economy_event_model.dart';
import 'package:peggy/domain/education/services/economy_encyclopedia_service.dart';
import 'package:peggy/domain/education/services/learning_courses_service.dart';
import 'package:peggy/presentation/screens/education/concept_detail_screen.dart';
import 'package:peggy/presentation/screens/education/interactive_lesson_player_screen.dart';

class EventDetailScreen extends StatelessWidget {
  final EconomyEvent event;

  const EventDetailScreen({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceSoft,
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Historical Economic Event',
          style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Timespan and Category
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.purpleAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    event.category.toUpperCase(),
                    style: GoogleFonts.inter(
                      color: Colors.purpleAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const Spacer(),
                const Icon(Icons.calendar_today, color: Color(0xFFD97706), size: 14),
                const SizedBox(width: 5),
                Text(
                  event.timeSpanText,
                  style: GoogleFonts.inter(
                    color: const Color(0xFFD97706),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Title
            Text(
              event.title,
              style: GoogleFonts.inter(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),

            // Scope
            Row(
              children: [
                const Icon(Icons.public, color: Color(0xFF94A3B8), size: 15),
                const SizedBox(width: 6),
                Text(
                  event.geographicScope,
                  style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 13),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Summary Callout
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x06000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Historical Overview',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF0F172A),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.summary,
                    style: GoogleFonts.inter(fontSize: 13.5, color: const Color(0xFF334155), height: 1.5),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Causes
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFECACA)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x06000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Causes & Contributing Factors',
                        style: GoogleFonts.inter(
                          color: const Color(0xFF991B1B),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    event.causes,
                    style: GoogleFonts.inter(fontSize: 13.5, color: const Color(0xFF334155), height: 1.5),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Chronological Milestones Timeline
            Text(
              'Chronological Timeline',
              style: GoogleFonts.inter(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 12),
            ...event.milestones.map((m) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x06000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Text(
                          m.dateLabel,
                          style: GoogleFonts.inter(
                            color: const Color(0xFFD97706),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.title,
                              style: GoogleFonts.inter(
                                color: const Color(0xFF0F172A),
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              m.description,
                              style: GoogleFonts.inter(
                                color: const Color(0xFF475569),
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),

            const SizedBox(height: 12),

            // Economic Consequences
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x06000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.insights, color: AppColors.primaryNavy, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Economic & Financial Consequences',
                        style: GoogleFonts.inter(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    event.consequences,
                    style: GoogleFonts.inter(fontSize: 13.5, color: const Color(0xFF334155), height: 1.5),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Associated Concepts
            if (event.relatedConceptIds.isNotEmpty) ...[
              Text(
                'Related Economic Concepts',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: event.relatedConceptIds.map((cId) {
                  final concept = EconomyEncyclopediaService.findById(cId);
                  if (concept == null) return const SizedBox.shrink();
                  return ActionChip(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.cardBorder),
                    label: Text(
                      concept.title,
                      style: GoogleFonts.inter(color: AppColors.primaryNavy, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ConceptDetailScreen(concept: concept)),
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
            ],

            // Linked Lessons
            if (event.linkedLessonIds.isNotEmpty) ...[
              ElevatedButton.icon(
                onPressed: () {
                  final lesson = LearningCoursesService.findLessonById(event.linkedLessonIds.first);
                  if (lesson != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => InteractiveLessonPlayerScreen(lesson: lesson),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.school, color: Colors.white),
                label: Text(
                  'Study Crisis in Guided Lesson',
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryNavy,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }
}