import 'package:flutter/material.dart';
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
      backgroundColor: const Color(0xFF0C131F),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Historical Economic Event',
          style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white70),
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
                const Icon(Icons.calendar_today, color: Colors.amberAccent, size: 14),
                const SizedBox(width: 5),
                Text(
                  event.timeSpanText,
                  style: GoogleFonts.inter(
                    color: Colors.amberAccent,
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
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),

            // Scope
            Row(
              children: [
                const Icon(Icons.public, color: Colors.white38, size: 15),
                const SizedBox(width: 6),
                Text(
                  event.geographicScope,
                  style: GoogleFonts.inter(color: Colors.white54, fontSize: 13),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Summary Callout
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF161F2E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Historical Overview',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.summary,
                    style: GoogleFonts.inter(fontSize: 13.5, color: Colors.white70, height: 1.5),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Causes
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1722),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.redAccent.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Causes & Contributing Factors',
                        style: GoogleFonts.inter(
                          color: Colors.redAccent.shade100,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    event.causes,
                    style: GoogleFonts.inter(fontSize: 13.5, color: Colors.white70, height: 1.5),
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
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            ...event.milestones.map((m) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111C2B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amberAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          m.dateLabel,
                          style: GoogleFonts.inter(
                            color: Colors.amberAccent,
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
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              m.description,
                              style: GoogleFonts.inter(
                                color: Colors.white70,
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
                color: const Color(0xFF122325),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.insights, color: Colors.tealAccent, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Economic & Financial Consequences',
                        style: GoogleFonts.inter(
                          color: Colors.tealAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    event.consequences,
                    style: GoogleFonts.inter(fontSize: 13.5, color: Colors.white70, height: 1.5),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Associated Concepts
            if (event.relatedConceptIds.isNotEmpty) ...[
              Text(
                'Related Economic Concepts',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: event.relatedConceptIds.map((cId) {
                  final concept = EconomyEncyclopediaService.findById(cId);
                  if (concept == null) return const SizedBox.shrink();
                  return ActionChip(
                    backgroundColor: const Color(0xFF152538),
                    side: const BorderSide(color: Colors.white24),
                    label: Text(
                      concept.title,
                      style: GoogleFonts.inter(color: Colors.lightBlueAccent, fontSize: 12.5),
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
                icon: const Icon(Icons.school, color: Colors.black87),
                label: Text(
                  'Study Crisis in Guided Lesson',
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.lightBlueAccent,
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
