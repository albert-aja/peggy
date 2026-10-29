import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/education/models/economy_concept_model.dart';
import 'package:peggy/domain/education/services/economy_encyclopedia_service.dart';
import 'package:peggy/domain/education/services/economy_glossary_matcher.dart';
import 'package:peggy/presentation/screens/education/concept_detail_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Multi-Language Economy Encyclopedia Tests', () {
    test('All concepts have valid English and Indonesian translations', () {
      final concepts = EconomyEncyclopediaService.all;
      expect(concepts.length, greaterThanOrEqualTo(14));

      for (final concept in concepts) {
        // English retrieval
        final enTitle = concept.getTitle('en');
        final enCategory = concept.getCategory('en');
        final enShort = concept.getShortDescription('en');
        final enDef = concept.getDefinition('en');

        expect(enTitle.isNotEmpty, true, reason: 'Missing EN title for ${concept.id}');
        expect(enCategory.isNotEmpty, true, reason: 'Missing EN category for ${concept.id}');
        expect(enShort.isNotEmpty, true, reason: 'Missing EN shortDescription for ${concept.id}');
        expect(enDef.isNotEmpty, true, reason: 'Missing EN definition for ${concept.id}');

        // Indonesian retrieval
        final idTitle = concept.getTitle('id');
        final idCategory = concept.getCategory('id');
        final idShort = concept.getShortDescription('id');
        final idDef = concept.getDefinition('id');

        expect(idTitle.isNotEmpty, true, reason: 'Missing ID title for ${concept.id}');
        expect(idCategory.isNotEmpty, true, reason: 'Missing ID category for ${concept.id}');
        expect(idShort.isNotEmpty, true, reason: 'Missing ID shortDescription for ${concept.id}');
        expect(idDef.isNotEmpty, true, reason: 'Missing ID definition for ${concept.id}');

        // Verify sections localization
        for (final section in concept.sections) {
          final enHeading = section.getHeading('en');
          final enContent = section.getContent('en');
          final idHeading = section.getHeading('id');
          final idContent = section.getContent('id');

          expect(enHeading.isNotEmpty, true);
          expect(enContent.isNotEmpty, true);
          expect(idHeading.isNotEmpty, true);
          expect(idContent.isNotEmpty, true);
        }
      }
    });

    test('Dedicated entries for SBN and Capital Gain exist and localize properly', () {
      final sbn = EconomyEncyclopediaService.findById('concept_sbn');
      expect(sbn, isNotNull);
      expect(sbn!.getTitle('en'), contains('SBN'));
      expect(sbn.getTitle('id'), contains('Surat Berharga Negara'));
      expect(sbn.getShortDescription('id'), contains('Pemerintah RI'));

      final capitalGain = EconomyEncyclopediaService.findById('concept_capital_gain');
      expect(capitalGain, isNotNull);
      expect(capitalGain!.getTitle('en'), equals('Capital Gain'));
      expect(capitalGain.getTitle('id'), contains('Keuntungan Modal'));
      expect(capitalGain.getShortDescription('id'), contains('Keuntungan finansial'));
    });

    test('EconomyGlossaryMatcher matches required financial terms', () {
      const text =
          'Pemerintah merilis SBN untuk mitigasi Inflasi dan penyesuaian Suku Bunga BI, sementara investor mencari Capital Gain.';
      final matches = EconomyGlossaryMatcher.findMatches(text);

      final matchedIds = matches.map((m) => m.concept.id).toList();
      expect(matchedIds, contains('concept_sbn'));
      expect(matchedIds, contains('concept_inflation'));
      expect(matchedIds, contains('concept_interest_rates'));
      expect(matchedIds, contains('concept_capital_gain'));
    });

    test('EconomyEncyclopediaService search supports Indonesian queries', () {
      final searchInflasi = EconomyEncyclopediaService.search('inflasi', locale: 'id');
      expect(searchInflasi.any((c) => c.id == 'concept_inflation'), true);

      final searchSbn = EconomyEncyclopediaService.search('surat berharga', locale: 'id');
      expect(searchSbn.any((c) => c.id == 'concept_sbn'), true);

      final searchKeuntungan = EconomyEncyclopediaService.search('keuntungan modal', locale: 'id');
      expect(searchKeuntungan.any((c) => c.id == 'concept_capital_gain'), true);
    });
  });

  group('ConceptDetailScreen Widget Tests', () {
    testWidgets('Toggles language between English and Indonesian seamlessly', (tester) async {
      final sbn = EconomyEncyclopediaService.findById('concept_sbn')!;

      await tester.pumpWidget(
        MaterialApp(
          home: ConceptDetailScreen(
            concept: sbn,
            initialLocale: 'en',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check English initial state
      expect(find.text('Encyclopedia Concept'), findsOneWidget);
      expect(find.text(sbn.getTitle('en')), findsOneWidget);
      expect(find.text('Core Definition'), findsOneWidget);

      // Tap Indonesian (ID) switcher chip
      await tester.tap(find.text('ID'));
      await tester.pumpAndSettle();

      // Check Indonesian state
      expect(find.text('Ensiklopedia Ekonomi'), findsOneWidget);
      expect(find.text(sbn.getTitle('id')), findsOneWidget);
      expect(find.text('Definisi Lengkap'), findsOneWidget);

      // Tap English (EN) switcher chip back
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();

      // Verify back to English
      expect(find.text('Encyclopedia Concept'), findsOneWidget);
      expect(find.text(sbn.getTitle('en')), findsOneWidget);
    });
  });
}
