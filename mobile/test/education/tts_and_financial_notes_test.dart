import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/core/services/tts_service.dart';
import 'package:peggy/domain/education/models/educational_financial_note_model.dart';
import 'package:peggy/domain/education/services/personal_financial_notes_service.dart';
import 'package:peggy/presentation/screens/education/personal_financial_notes_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('EducationalFinancialNote Model Tests', () {
    test('toJson and fromJson work correctly', () {
      final now = DateTime(2026, 10, 29, 12, 0);
      final item = EducationalFinancialNote(
        id: 'note_123',
        conceptId: 'inflation_basics',
        conceptTitle: 'Inflasi & Daya Beli',
        category: 'Macroeconomics',
        note: 'Must allocate 10% more into inflation hedges',
        tags: const ['hedge', 'gold'],
        preferredLocale: 'id',
        createdAt: now,
        updatedAt: now,
        isPinned: true,
      );

      final json = item.toMap();
      expect(json['id'], 'note_123');
      expect(json['conceptId'], 'inflation_basics');
      expect(json['conceptTitle'], 'Inflasi & Daya Beli');
      expect(json['category'], 'Macroeconomics');
      expect(json['note'], 'Must allocate 10% more into inflation hedges');
      expect(json['tags'], ['hedge', 'gold']);
      expect(json['preferredLocale'], 'id');
      expect(json['isPinned'], 1);

      final reconstructed = EducationalFinancialNote.fromMap(json);
      expect(reconstructed.id, item.id);
      expect(reconstructed.conceptId, item.conceptId);
      expect(reconstructed.conceptTitle, item.conceptTitle);
      expect(reconstructed.note, item.note);
      expect(reconstructed.tags, item.tags);
      expect(reconstructed.isPinned, true);
    });

    test('copyWith updates specific fields correctly', () {
      final item = EducationalFinancialNote(
        id: 'note_1',
        conceptId: 'bi_rate',
        conceptTitle: 'BI-Rate',
        category: 'Monetary Policy',
        note: 'Old reflection',
        tags: const ['rate'],
        preferredLocale: 'id',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isPinned: false,
      );

      final updated = item.copyWith(
        note: 'New reflection for loan prep',
        isPinned: true,
        tags: const ['rate', 'mortgage'],
      );

      expect(updated.note, 'New reflection for loan prep');
      expect(updated.isPinned, true);
      expect(updated.tags, ['rate', 'mortgage']);
      expect(updated.conceptId, 'bi_rate');
    });
  });

  group('PersonalFinancialNotesService Unit Tests', () {
    late PersonalFinancialNotesService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      service = PersonalFinancialNotesService();
      await service.init();
      // Clear notes in memory
      for (final n in List.of(service.notes)) {
        await service.deleteNote(n.id);
      }
    });

    test('Initial notes list is empty', () {
      expect(service.notes, isEmpty);
      expect(service.notes.length, 0);
    });

    test('toggleBookmark creates note and toggling again removes it', () async {
      final isSaved = await service.toggleBookmark(
        conceptId: 'gdp_growth',
        conceptTitle: 'Pertumbuhan PDB',
        category: 'Macroeconomics',
        preferredLocale: 'id',
      );

      expect(isSaved, isTrue);
      expect(service.isBookmarked('gdp_growth'), isTrue);
      expect(service.notes.length, 1);
      expect(service.notes.first.conceptTitle, 'Pertumbuhan PDB');

      final isRemoved = await service.toggleBookmark(
        conceptId: 'gdp_growth',
        conceptTitle: 'Pertumbuhan PDB',
        category: 'Macroeconomics',
        preferredLocale: 'id',
      );

      expect(isRemoved, isFalse);
      expect(service.isBookmarked('gdp_growth'), isFalse);
      expect(service.notes, isEmpty);
    });

    test('saveNote creates and updates personal reflection and tags', () async {
      final saved = await service.saveNote(
        conceptId: 'hawkish_stance',
        conceptTitle: 'Hawkish Policy',
        category: 'Central Banking',
        note: 'Central bank increases interest rates to curb inflation',
        tags: ['rates', 'macro'],
        preferredLocale: 'en',
      );

      expect(saved.conceptId, 'hawkish_stance');
      expect(saved.note, contains('curb inflation'));
      expect(service.isBookmarked('hawkish_stance'), isTrue);

      // Update existing note
      final updated = await service.saveNote(
        conceptId: 'hawkish_stance',
        conceptTitle: 'Hawkish Policy',
        category: 'Central Banking',
        note: 'Updated plan: pay off variable interest debts first',
        tags: ['debt', 'rates'],
        preferredLocale: 'en',
      );

      expect(service.notes.length, 1);
      expect(updated.note, contains('pay off variable interest debts'));
      expect(updated.tags, contains('debt'));
    });

    test('togglePin toggles pinned status and pinned items sort first', () async {
      final n1 = await service.saveNote(
        conceptId: 'item1',
        conceptTitle: 'Item 1',
        category: 'Category 1',
        note: 'Note 1',
      );
      final n2 = await service.saveNote(
        conceptId: 'item2',
        conceptTitle: 'Item 2',
        category: 'Category 2',
        note: 'Note 2',
      );

      expect(n1.isPinned, isFalse);
      expect(n2.isPinned, isFalse);

      await service.togglePin(n1.id);
      expect(service.getNote('item1')?.isPinned, isTrue);
      expect(service.notes.first.conceptId, 'item1');

      await service.togglePin(n1.id);
      expect(service.getNote('item1')?.isPinned, isFalse);
    });

    test('searchNotes matches title, personal reflection, and tags', () async {
      await service.saveNote(
        conceptId: 'c1',
        conceptTitle: 'Defisit Fiskal',
        category: 'Fiscal Policy',
        note: 'Pengeluaran pemerintah melebihi pendapatan',
        tags: ['pajak', 'anggaran'],
      );
      await service.saveNote(
        conceptId: 'c2',
        conceptTitle: 'Stagflasi',
        category: 'Macroeconomics',
        note: 'Inflasi tinggi dengan pertumbuhan melambat',
        tags: ['resesi'],
      );

      expect(service.searchNotes('defisit').length, 1);
      expect(service.searchNotes('pertumbuhan').length, 1);
      expect(service.searchNotes('pajak').length, 1);
      expect(service.searchNotes('nonexistent'), isEmpty);
    });
  });

  group('TtsService Unit Tests', () {
    late TtsService tts;

    setUp(() {
      tts = TtsService();
      tts.enableMockMode(enabled: true);
    });

    tearDown(() async {
      await tts.stop();
    });

    test('Singleton check', () {
      final tts2 = TtsService();
      expect(identical(tts, tts2), isTrue);
    });

    test('speak updates state and activeId', () async {
      await tts.speak(
        id: 'term_1',
        text: 'Penguatan Rupiah terhadap Dolar AS',
        locale: 'id',
      );

      expect(tts.isPlaying, isTrue);
      expect(tts.activeId, 'term_1');
      expect(tts.isPlayingId('term_1'), isTrue);
      expect(tts.state.text, 'Penguatan Rupiah terhadap Dolar AS');
      expect(tts.state.locale, 'id');
    });

    test('speak on same activeId toggles stop', () async {
      await tts.speak(
        id: 'term_toggle',
        text: 'Testing toggle playback',
      );
      expect(tts.isPlaying, isTrue);

      await tts.speak(
        id: 'term_toggle',
        text: 'Testing toggle playback',
      );
      expect(tts.isPlaying, isFalse);
      expect(tts.activeId, isNull);
    });

    test('pronounceTerm formats speech snippet and sets calm pace', () async {
      await tts.pronounceTerm(
        id: 'glossary_stagflation',
        term: 'Stagflation',
        definition: 'High inflation combined with high unemployment.',
        locale: 'en',
      );

      expect(tts.isPlaying, isTrue);
      expect(tts.activeId, 'glossary_stagflation');
      expect(tts.state.text, contains('Stagflation. High inflation'));
      expect(tts.state.speechRate, 0.45);
    });

    test('pause, resume, and stop flow', () async {
      await tts.speak(id: 'flow_test', text: 'Flow testing speech');
      expect(tts.isPlaying, isTrue);

      await tts.pause();
      expect(tts.state.isPaused, isTrue);
      expect(tts.isPlaying, isFalse);

      await tts.resume();
      expect(tts.isPlaying, isTrue);

      await tts.stop();
      expect(tts.state.isStopped, isTrue);
      expect(tts.activeId, isNull);
    });

    test('setRate updates speech rate', () async {
      await tts.setRate(0.75);
      expect(tts.speechRate, 0.75);
    });
  });

  group('PersonalFinancialNotesScreen Widget Tests', () {
    late PersonalFinancialNotesService notesService;
    late TtsService tts;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      notesService = PersonalFinancialNotesService();
      await notesService.init();
      for (final n in List.of(notesService.notes)) {
        await notesService.deleteNote(n.id);
      }
      tts = TtsService();
      tts.enableMockMode(enabled: true);
    });

    testWidgets('Renders empty state when no notes exist', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PersonalFinancialNotesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Personal Financial Notes'), findsOneWidget);
      expect(find.text('No Bookmarked Terms Yet'), findsOneWidget);
    });

    testWidgets('Renders notes list when bookmarks exist and allows 1-tap TTS', (tester) async {
      await notesService.saveNote(
        conceptId: 'core_inflation',
        conceptTitle: 'Inflasi Inti',
        category: 'Macroeconomics',
        note: 'Fokus pengeluaran primer saat inflasi inti naik',
        tags: ['prioritas', 'belanja'],
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: PersonalFinancialNotesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Inflasi Inti'), findsOneWidget);
      expect(find.text('Fokus pengeluaran primer saat inflasi inti naik'), findsOneWidget);

      // Find and tap audio pronunciation icon button
      final audioBtn = find.byTooltip('Listen to Pronunciation');
      expect(audioBtn, findsOneWidget);

      await tester.tap(audioBtn);
      await tester.pump();

      expect(tts.isPlaying, isTrue);
      expect(tts.activeId, 'note_${notesService.notes.first.id}');
    });
  });
}
