import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/core/services/tts_service.dart';
import 'package:peggy/domain/education/models/educational_financial_note_model.dart';
import 'package:peggy/domain/education/services/economy_encyclopedia_service.dart';
import 'package:peggy/domain/education/services/personal_financial_notes_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/education/concept_detail_screen.dart';

class PersonalFinancialNotesScreen extends StatefulWidget {
  const PersonalFinancialNotesScreen({super.key});

  @override
  State<PersonalFinancialNotesScreen> createState() =>
      _PersonalFinancialNotesScreenState();
}

class _PersonalFinancialNotesScreenState
    extends State<PersonalFinancialNotesScreen> {
  final _searchController = TextEditingController();
  final _notesService = PersonalFinancialNotesService();
  final _ttsService = TtsService();

  String _searchQuery = '';
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _notesService.init();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showEditNoteModal(EducationalFinancialNote note) {
    final noteController = TextEditingController(text: note.note);
    bool isPinned = note.isPinned;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          final isId = ThemeProvider().locale == 'id';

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
                          note.conceptTitle,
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
                    note.category,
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
                          ? 'Tuliskan refleksi atau strategi portofolio Anda untuk konsep ini...'
                          : 'Write down your personal reflections or investment strategy...',
                      hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 13),
                      filled: true,
                      fillColor: AppColors.surfaceSoft,
                      border: OutlineInputBorder(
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
                              conceptId: note.conceptId,
                              conceptTitle: note.conceptTitle,
                              category: note.category,
                              note: noteController.text.trim(),
                              preferredLocale: note.preferredLocale,
                              isPinned: isPinned,
                            );
                            if (mounted) {
                              Navigator.pop(modalCtx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isId
                                        ? 'Catatan berhasil diperbarui'
                                        : 'Note saved successfully',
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

  void _confirmDelete(EducationalFinancialNote note) {
    final isId = ThemeProvider().locale == 'id';

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(
          isId ? 'Hapus Bookmark & Catatan?' : 'Remove Bookmark & Note?',
          style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold),
        ),
        content: Text(
          isId
              ? 'Konsep "${note.conceptTitle}" akan dihapus dari catatan pribadi Anda.'
              : 'Concept "${note.conceptTitle}" will be removed from your personal notes.',
          style: GoogleFonts.inter(color: const Color(0xFF475569), fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(isId ? 'Batal' : 'Cancel', style: const TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () async {
              await _notesService.deleteNote(note.id);
              if (mounted) {
                Navigator.pop(dialogCtx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isId ? 'Catatan dihapus' : 'Note removed',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expenseRed,
              foregroundColor: Colors.white,
            ),
            child: Text(isId ? 'Hapus' : 'Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isId = ThemeProvider().locale == 'id';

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
          isId ? 'Catatan Edukasi Finansial' : 'Personal Financial Notes',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _notesService,
        builder: (context, _) {
          var allNotes = _notesService.notes;

          if (_searchQuery.isNotEmpty) {
            allNotes = _notesService.searchNotes(_searchQuery);
          }

          if (_selectedCategory != 'All') {
            allNotes = allNotes
                .where((n) => n.category.toLowerCase() == _selectedCategory.toLowerCase())
                .toList();
          }

          final categories = <String>{'All'};
          for (final n in _notesService.notes) {
            if (n.category.isNotEmpty) categories.add(n.category);
          }

          return Column(
            children: [
              // Search & Filter Header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                color: Colors.white,
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 14),
                      decoration: InputDecoration(
                        hintText: isId
                            ? 'Cari istilah, catatan, atau kategori...'
                            : 'Search terms, notes, or tags...',
                        hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 13),
                        prefixIcon: const Icon(Icons.search, color: AppColors.primaryNavy, size: 20),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, color: Color(0xFF94A3B8), size: 18),
                                onPressed: () => _searchController.clear(),
                              )
                            : null,
                        filled: true,
                        fillColor: AppColors.surfaceSoft,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.cardBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.cardBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.primaryNavy),
                        ),
                      ),
                    ),
                    if (categories.length > 1) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: categories.map((cat) {
                            final isSel = _selectedCategory == cat;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(cat),
                                selected: isSel,
                                onSelected: (sel) {
                                  if (sel) setState(() => _selectedCategory = cat);
                                },
                                selectedColor: AppColors.primaryNavy,
                                backgroundColor: Colors.white,
                                side: BorderSide(
                                  color: isSel ? AppColors.primaryNavy : AppColors.cardBorder,
                                ),
                                labelStyle: GoogleFonts.inter(
                                  color: isSel ? Colors.white : const Color(0xFF475569),
                                  fontSize: 12,
                                  fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Notes List or Empty State
              Expanded(
                child: allNotes.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.bookmark_border_rounded,
                                size: 56,
                                color: const Color(0xFF94A3B8),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                isId
                                    ? 'Belum Ada Istilah yang Ditandai'
                                    : 'No Bookmarked Terms Yet',
                                style: GoogleFonts.inter(
                                  color: const Color(0xFF0F172A),
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isId
                                    ? 'Buka ensiklopedia atau baca berita ekonomi untuk menandai konsep penting dan menyimpan catatan pribadi Anda.'
                                    : 'Explore the encyclopedia or economic news to bookmark macroeconomic terms and store personal takeaways.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(
                                  color: const Color(0xFF64748B),
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        itemCount: allNotes.length,
                        itemBuilder: (context, index) {
                          final note = allNotes[index];
                          final concept = EconomyEncyclopediaService.findById(note.conceptId);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: note.isPinned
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
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Top row: Title, Pin, Audio & Delete
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (note.isPinned)
                                        const Padding(
                                          padding: EdgeInsets.only(right: 6, top: 2),
                                          child: Icon(
                                            Icons.push_pin,
                                            size: 15,
                                            color: Color(0xFFD97706),
                                          ),
                                        ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              note.conceptTitle,
                                              style: GoogleFonts.inter(
                                                color: const Color(0xFF0F172A),
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              note.category,
                                              style: GoogleFonts.inter(
                                                color: AppColors.primaryBlue,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // 1-tap TTS Audio Pronunciation button
                                      ListenableBuilder(
                                        listenable: _ttsService,
                                        builder: (context, _) {
                                          final isSpeakingThis =
                                              _ttsService.isPlayingId('note_${note.id}');

                                          return IconButton(
                                            icon: Icon(
                                              isSpeakingThis
                                                  ? Icons.stop_circle_rounded
                                                  : Icons.volume_up_rounded,
                                              color: isSpeakingThis
                                                  ? const Color(0xFFD97706)
                                                  : AppColors.primaryBlue,
                                              size: 22,
                                            ),
                                            tooltip: isId
                                                ? 'Dengarkan Pengucapan'
                                                : 'Listen to Pronunciation',
                                            onPressed: () {
                                              final textToPronounce = concept != null
                                                  ? concept.getTitle(note.preferredLocale)
                                                  : note.conceptTitle;
                                              final definition = concept?.getDefinition(note.preferredLocale);
                                              _ttsService.pronounceTerm(
                                                id: 'note_${note.id}',
                                                term: textToPronounce,
                                                definition: definition,
                                                locale: note.preferredLocale,
                                              );
                                            },
                                          );
                                        },
                                      ),
                                      // Edit note icon
                                      IconButton(
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: Color(0xFF64748B),
                                          size: 19,
                                        ),
                                        onPressed: () => _showEditNoteModal(note),
                                      ),
                                      // Delete icon
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.redAccent,
                                          size: 19,
                                        ),
                                        onPressed: () => _confirmDelete(note),
                                      ),
                                    ],
                                  ),
                                  if (note.note.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceSoft,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: AppColors.cardBorder),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            isId ? 'Catatan Pribadi:' : 'Personal Note:',
                                            style: GoogleFonts.inter(
                                              color: const Color(0xFF64748B),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            note.note,
                                            style: GoogleFonts.inter(
                                              color: const Color(0xFF0F172A),
                                              fontSize: 13,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  // Footer: Open in Encyclopedia link
                                  if (concept != null)
                                    InkWell(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => ConceptDetailScreen(
                                              concept: concept,
                                              initialLocale: note.preferredLocale,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            isId
                                                ? 'Buka di Ensiklopedia'
                                                : 'Open in Encyclopedia',
                                            style: GoogleFonts.inter(
                                              color: Colors.lightBlueAccent,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(
                                            Icons.arrow_forward,
                                            size: 13,
                                            color: Colors.lightBlueAccent,
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}