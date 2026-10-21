import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/domain/education/models/economy_concept_model.dart';
import 'package:peggy/domain/education/services/economy_encyclopedia_service.dart';
import 'package:peggy/domain/education/services/economy_events_service.dart';
import 'package:peggy/domain/education/services/learning_courses_service.dart';
import 'package:peggy/presentation/screens/education/event_detail_screen.dart';
import 'package:peggy/presentation/screens/education/interactive_lesson_player_screen.dart';

class ConceptDetailScreen extends StatelessWidget {
  final EconomyConcept concept;

  const ConceptDetailScreen({super.key, required this.concept});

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
          'Encyclopedia Concept',
          style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white70),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category & Read Time
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    concept.category.toUpperCase(),
                    style: GoogleFonts.inter(
                      color: Colors.lightBlueAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const Spacer(),
                const Icon(Icons.schedule, color: Colors.white38, size: 14),
                const SizedBox(width: 4),
                Text(
                  '${concept.readTimeMinutes} min read',
                  style: GoogleFonts.inter(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Title
            Text(
              concept.title,
              style: GoogleFonts.inter(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),

            // Short Description
            Text(
              concept.shortDescription,
              style: GoogleFonts.inter(
                fontSize: 14.5,
                color: Colors.white70,
                height: 1.45,
              ),
            ),

            const SizedBox(height: 20),

            // Core Definition Callout
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF142236),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.lightBlueAccent.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.menu_book, color: Colors.lightBlueAccent, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Core Definition',
                        style: GoogleFonts.inter(
                          color: Colors.lightBlueAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    concept.definition,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.white,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Structured Sections
            ...concept.sections.map((section) => Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111B29),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.heading,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        section.content,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          color: Colors.white70,
                          height: 1.5,
                        ),
                      ),
                      if (section.bulletPoints.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ...section.bulletPoints.map((bp) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 5),
                                    child: Icon(Icons.circle, size: 6, color: Colors.lightBlueAccent),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      bp,
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        color: Colors.white70,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ],
                  ),
                )),

            // Related Concepts Cross-links
            if (concept.relatedConceptIds.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Related Concepts',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: concept.relatedConceptIds.map((relId) {
                  final rel = EconomyEncyclopediaService.findById(relId);
                  if (rel == null) return const SizedBox.shrink();
                  return ActionChip(
                    backgroundColor: const Color(0xFF142335),
                    side: const BorderSide(color: Colors.white24),
                    label: Text(
                      rel.title,
                      style: GoogleFonts.inter(color: Colors.lightBlueAccent, fontSize: 12.5),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ConceptDetailScreen(concept: rel)),
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],

            // Related Historical Events
            if (concept.relatedEventIds.isNotEmpty) ...[
              Text(
                'Historical Events Impacting This',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 10),
              ...concept.relatedEventIds.map((evtId) {
                final evt = EconomyEventsService.findById(evtId);
                if (evt == null) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    tileColor: const Color(0xFF111E2E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Colors.white12),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: Colors.purple.withValues(alpha: 0.2),
                      child: const Icon(Icons.history_edu, color: Colors.purpleAccent, size: 20),
                    ),
                    title: Text(
                      evt.title,
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                    ),
                    subtitle: Text(
                      '${evt.timeSpanText} • ${evt.category}',
                      style: GoogleFonts.inter(color: Colors.white54, fontSize: 12),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white38),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => EventDetailScreen(event: evt)),
                      );
                    },
                  ),
                );
              }),
              const SizedBox(height: 20),
            ],

            // Linked Lesson CTA
            if (concept.linkedLessonIds.isNotEmpty) ...[
              ElevatedButton.icon(
                onPressed: () {
                  final lesson = LearningCoursesService.findLessonById(concept.linkedLessonIds.first);
                  if (lesson != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => InteractiveLessonPlayerScreen(lesson: lesson),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.play_circle_fill, color: Colors.black87),
                label: Text(
                  'Practice in Interactive Lesson',
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.tealAccent,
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
