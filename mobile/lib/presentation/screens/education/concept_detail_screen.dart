import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/core/services/tts_service.dart';
import 'package:peggy/domain/education/models/economy_concept_model.dart';
import 'package:peggy/domain/education/models/educational_financial_note_model.dart';
import 'package:peggy/domain/education/services/economy_encyclopedia_service.dart';
import 'package:peggy/domain/education/services/economy_events_service.dart';
import 'package:peggy/domain/education/services/learning_courses_service.dart';
import 'package:peggy/domain/education/services/personal_financial_notes_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/education/event_detail_screen.dart';
import 'package:peggy/presentation/screens/education/interactive_lesson_player_screen.dart';
import 'package:peggy/presentation/screens/education/personal_financial_notes_screen.dart';

class ConceptDetailScreen extends StatefulWidget {
  final EconomyConcept concept;
  final String? initialLocale;

  const ConceptDetailScreen({
    super.key,
    required this.concept,
    this.initialLocale,
  });

  @override
  State<ConceptDetailScreen> createState() => _ConceptDetailScreenState();
}

class _ConceptDetailScreenState extends State<ConceptDetailScreen> {
  late String _currentLocale;
  final _ttsService = TtsService();
  final _notesService = PersonalFinancialNotesService();

  @override
  void initState() {
    super.initState();
    _notesService.init();
    _currentLocale = widget.initialLocale ?? ThemeProvider().locale;
    if (_currentLocale != 'id' && _currentLocale != 'en') {
      _currentLocale = 'en';
    }
  }

  void _setLocale(String locale) {
    setState(() {
      _currentLocale = locale;
    });
  }

  void _toggleAudio() {
    final concept = widget.concept;
    final term = concept.getTitle(_currentLocale);
    final def = concept.getDefinition(_currentLocale);
    final ttsId = 'concept_${concept.id}_$_currentLocale';

    _ttsService.pronounceTerm(
      id: ttsId,
      term: term,
      definition: def,
      locale: _currentLocale,
    );
  }

  void _showNoteModal([EducationalFinancialNote? existingNote]) {
    final isId = _currentLocale == 'id';
    final noteController = TextEditingController(text: existingNote?.note ?? '');
    bool isPinned = existingNote?.isPinned ?? false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(modalCtx).viewInsets.bottom,
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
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
                      Expanded(
                        child: Text(
                          widget.concept.getTitle(_currentLocale),
                          style: GoogleFonts.inter(
                            color: const Color(0xFF0F172A),
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                          color: isPinned ? const Color(0xFFD97706) : const Color(0xFF94A3B8),
                        ),
                        tooltip: isId ? 'Sematkan Catatan' : 'Pin Note',
                        onPressed: () {
                          setModalState(() {
                            isPinned = !isPinned;
                          });
                        },
                      ),
                    ],
                  ),
                  Text(
                    widget.concept.getCategory(_currentLocale),
                    style: GoogleFonts.inter(
                      color: AppColors.primaryBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isId
                        ? 'Catatan Pribadi & Rencana Aksi Finansial:'
                        : 'Personal Takeaway & Financial Action Plan:',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF475569),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: noteController,
                    maxLines: 4,
                    style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 14),
                    decoration: InputDecoration(
                      hintText: isId
                          ? 'Tuliskan strategi atau catatan pribadi Anda terkait konsep ini...'
                          : 'Write down your personal takeaways or investment strategy...',
                      hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 13),
                      filled: true,
                      fillColor: AppColors.surfaceSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.primaryNavy),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(modalCtx),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.cardBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            isId ? 'Batal' : 'Cancel',
                            style: GoogleFonts.inter(color: const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            await _notesService.saveNote(
                              conceptId: widget.concept.id,
                              conceptTitle: widget.concept.getTitle(_currentLocale),
                              category: widget.concept.getCategory(_currentLocale),
                              note: noteController.text.trim(),
                              preferredLocale: _currentLocale,
                              isPinned: isPinned,
                            );
                            if (mounted) {
                              Navigator.pop(modalCtx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isId
                                        ? 'Konsep disimpan ke Catatan Finansial'
                                        : 'Concept bookmarked to Personal Financial Notes',
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryNavy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            isId ? 'Simpan' : 'Save',
                            style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final concept = widget.concept;
    final isIndonesian = _currentLocale == 'id';
    final ttsId = 'concept_${concept.id}_$_currentLocale';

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
          isIndonesian ? 'Ensiklopedia Ekonomi' : 'Encyclopedia Concept',
          style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        actions: [
          // 1-tap TTS Audio Pronunciation Icon in AppBar
          ListenableBuilder(
            listenable: _ttsService,
            builder: (context, _) {
              final isSpeaking = _ttsService.isPlayingId(ttsId);

              return IconButton(
                icon: Icon(
                  isSpeaking ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
                  color: isSpeaking ? Colors.amberAccent : Colors.lightBlueAccent,
                ),
                tooltip: isIndonesian ? 'Dengarkan Pengucapan' : 'Audio Pronunciation',
                onPressed: _toggleAudio,
              );
            },
          ),
          // Bookmark & Personal Note Icon in AppBar
          ListenableBuilder(
            listenable: _notesService,
            builder: (context, _) {
              final isBookmarked = _notesService.isBookmarked(concept.id);
              return IconButton(
                icon: Icon(
                  isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  color: isBookmarked ? Colors.amberAccent : Colors.white70,
                ),
                tooltip: isIndonesian ? 'Tandai ke Catatan' : 'Bookmark to Notes',
                onPressed: () {
                  final existing = _notesService.getNote(concept.id);
                  if (existing != null) {
                    _showNoteModal(existing);
                  } else {
                    _notesService.toggleBookmark(
                      conceptId: concept.id,
                      conceptTitle: concept.getTitle(_currentLocale),
                      category: concept.getCategory(_currentLocale),
                      preferredLocale: _currentLocale,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isIndonesian
                              ? 'Ditambahkan ke Catatan Finansial'
                              : 'Bookmarked to Personal Financial Notes',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              );
            },
          ),
          // Language toggle chip [ ID | EN ]
          Container(
            margin: const EdgeInsets.only(right: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildLangButton('ID', 'id'),
                _buildLangButton('EN', 'en'),
              ],
            ),
          ),
        ],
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
                    concept.getCategory(_currentLocale).toUpperCase(),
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
                  isIndonesian
                      ? '${concept.readTimeMinutes} mnt baca'
                      : '${concept.readTimeMinutes} min read',
                  style: GoogleFonts.inter(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Title
            Text(
              concept.getTitle(_currentLocale),
              style: GoogleFonts.inter(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 10),

            // Short Description
            Text(
              concept.getShortDescription(_currentLocale),
              style: GoogleFonts.inter(
                fontSize: 14.5,
                color: const Color(0xFF475569),
                height: 1.45,
              ),
            ),

            const SizedBox(height: 16),

            // 1-Tap Offline TTS Pronunciation Player Pill
            ListenableBuilder(
              listenable: _ttsService,
              builder: (context, _) {
                final isSpeaking = _ttsService.isPlayingId(ttsId);

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSpeaking
                          ? const Color(0xFFF59E0B)
                          : AppColors.cardBorder,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x06000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSpeaking ? const Color(0xFFFEF3C7) : const Color(0xFFEFF6FF),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isSpeaking ? Icons.pause_rounded : Icons.volume_up_rounded,
                          color: isSpeaking ? const Color(0xFFD97706) : AppColors.primaryBlue,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isSpeaking
                                  ? (isIndonesian
                                      ? 'Memutar audio pengucapan...'
                                      : 'Playing audio pronunciation...')
                                  : (isIndonesian
                                      ? 'Pengucapan Audio Offline (TTS)'
                                      : 'Offline Audio Pronunciation (TTS)'),
                              style: GoogleFonts.inter(
                                color: const Color(0xFF0F172A),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              isIndonesian
                                  ? 'Ketuk untuk mendengarkan lafal & ringkasan'
                                  : 'Tap to listen to speech & core summary',
                              style: GoogleFonts.inter(
                                color: const Color(0xFF64748B),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Play / Stop button
                      ElevatedButton(
                        onPressed: _toggleAudio,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isSpeaking ? const Color(0xFFF59E0B) : AppColors.primaryNavy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          isSpeaking
                              ? (isIndonesian ? 'Berhenti' : 'Stop')
                              : (isIndonesian ? 'Dengar' : 'Listen'),
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 18),

            // Personal Financial Note Card (If bookmarked or to add note)
            ListenableBuilder(
              listenable: _notesService,
              builder: (context, _) {
                final note = _notesService.getNote(concept.id);

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: note != null
                          ? const Color(0xFFFDE68A)
                          : AppColors.cardBorder,
                    ),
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
                          Icon(
                            note != null ? Icons.bookmark : Icons.bookmark_add_outlined,
                            color: note != null ? const Color(0xFFD97706) : const Color(0xFF64748B),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isIndonesian
                                ? 'Catatan Edukasi & Rencana Pribadi'
                                : 'Personal Financial Note & Takeaway',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF0F172A),
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          if (note != null) ...[
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, color: Color(0xFF64748B), size: 16),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => _showNoteModal(note),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 16),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => _notesService.deleteByConceptId(concept.id),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (note != null && note.note.isNotEmpty) ...[
                        Text(
                          note.note,
                          style: GoogleFonts.inter(
                            color: const Color(0xFF334155),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ] else ...[
                        Text(
                          isIndonesian
                              ? 'Tambahkan catatan strategi atau refleksi pengeluaran/investasi Anda untuk konsep ekonomi ini.'
                              : 'Add your strategic reflections, portfolio decisions, or budgeting actions for this concept.',
                          style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _showNoteModal(note),
                            icon: const Icon(Icons.add, size: 16, color: AppColors.primaryNavy),
                            label: Text(
                              isIndonesian
                                  ? 'Tulis Catatan Pribadi'
                                  : 'Write Personal Financial Note',
                              style: GoogleFonts.inter(
                                color: AppColors.primaryNavy,
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            // Core Definition Callout
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.3)),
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
                      const Icon(Icons.menu_book, color: AppColors.primaryNavy, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        isIndonesian ? 'Definisi Lengkap' : 'Core Definition',
                        style: GoogleFonts.inter(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    concept.getDefinition(_currentLocale),
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: const Color(0xFF0F172A),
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
                        section.getHeading(_currentLocale),
                        style: GoogleFonts.inter(
                          color: const Color(0xFF0F172A),
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        section.getContent(_currentLocale),
                        style: GoogleFonts.inter(
                          color: const Color(0xFF334155),
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                      if (section.getBulletPoints(_currentLocale).isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ...section.getBulletPoints(_currentLocale).map(
                              (point) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('• ', style: TextStyle(color: AppColors.primaryNavy, fontSize: 14)),
                                    Expanded(
                                      child: Text(
                                        point,
                                        style: GoogleFonts.inter(color: const Color(0xFF475569), fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    ],
                  ),
                )),

            const SizedBox(height: 10),

            // Related Concepts
            if (concept.relatedConceptIds.isNotEmpty) ...[
              Text(
                isIndonesian ? 'Konsep Terkait' : 'Related Concepts',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: concept.relatedConceptIds.map((rId) {
                  final related = EconomyEncyclopediaService.findById(rId);
                  if (related == null) return const SizedBox.shrink();
                  return ActionChip(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.cardBorder),
                    label: Text(
                      related.getTitle(_currentLocale),
                      style: GoogleFonts.inter(color: AppColors.primaryNavy, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ConceptDetailScreen(
                            concept: related,
                            initialLocale: _currentLocale,
                          ),
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],

            // Linked Historical Events
            if (concept.relatedEventIds.isNotEmpty) ...[
              Text(
                isIndonesian ? 'Peristiwa Sejarah Terkait' : 'Historical Precedents',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
              ),
              const SizedBox(height: 10),
              ...concept.relatedEventIds.map((eId) {
                final event = EconomyEventsService.findById(eId);
                if (event == null) return const SizedBox.shrink();
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history_edu, color: Color(0xFFD97706)),
                  title: Text(event.title, style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text('${event.timeSpanText} • ${event.geographicScope}', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12)),
                  trailing: const Icon(Icons.arrow_forward_ios, color: Color(0xFF94A3B8), size: 12),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EventDetailScreen(event: event),
                      ),
                    );
                  },
                );
              }),
              const SizedBox(height: 20),
            ],

            // Linked Interactive Lessons
            if (concept.linkedLessonIds.isNotEmpty) ...[
              Text(
                isIndonesian ? 'Modul Kursus Interaktif' : 'Interactive Lessons',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
              ),
              const SizedBox(height: 10),
              ...concept.linkedLessonIds.map((lId) {
                final lesson = LearningCoursesService.findLessonById(lId);
                if (lesson == null) return const SizedBox.shrink();
                return Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.cardBorder),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.play_circle_fill, color: Colors.green, size: 28),
                    title: Text(lesson.title, style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 14, fontWeight: FontWeight.bold)),
                    subtitle: Text('${lesson.xpReward} XP • ${lesson.steps.length} steps', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => InteractiveLessonPlayerScreen(lesson: lesson),
                        ),
                      );
                    },
                  ),
                );
              }),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildLangButton(String label, String code) {
    final isSelected = _currentLocale == code;
    return GestureDetector(
      onTap: () => _setLocale(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? Colors.lightBlueAccent : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}