import 'package:peggy/domain/education/models/economy_concept_model.dart';
import 'package:peggy/domain/education/services/economy_encyclopedia_service.dart';

class EconomyGlossaryMatch {
  final int start;
  final int end;
  final String text;
  final EconomyConcept concept;

  const EconomyGlossaryMatch({
    required this.start,
    required this.end,
    required this.text,
    required this.concept,
  });
}

class EconomyGlossaryMatcher {
  static const Map<String, String> _aliasesByConceptId = {
    'concept_inflation':
        'inflasi|inflation|consumer price index|cpi|indeks harga konsumen|ihk',
    'concept_interest_rates':
        'suku bunga bi|suku bunga|bi-rate|bi rate|interest rates|benchmark rate',
    'concept_sbn':
        'sbn|surat berharga negara|sukuk ritel|sukuk tabungan|obligasi negara|sovereign debt',
    'concept_capital_gain':
        'capital gain|capital gains|keuntungan modal',
    'concept_bonds':
        'obligasi|bonds|fixed income|surat utang',
    'concept_stocks':
        'saham|equities|stocks|ihsg',
    'concept_gdp':
        'pdb|produk domestik bruto|gdp|gross domestic product',
    'concept_monetary_policy':
        'kebijakan moneter|monetary policy',
    'concept_fiscal_policy':
        'kebijakan fiskal|fiscal policy',
    'concept_purchasing_power':
        'daya beli|purchasing power',
    'concept_recession':
        'resesi|recession|resesi ekonomi',
    'concept_liquidity':
        'likuiditas|liquidity',
    'concept_quantitative_easing':
        'pelonggaran kuantitatif|quantitative easing|qe',
    'concept_market_capitalization':
        'kapitalisasi pasar|market cap|market capitalization',
  };

  static final List<_GlossaryTerm> _terms = _buildTerms();

  static List<_GlossaryTerm> _buildTerms() {
    final conceptsById = {
      for (final concept in EconomyEncyclopediaService.all) concept.id: concept,
    };
    final termsByText = <String, EconomyConcept>{};

    void addTerm(String text, EconomyConcept concept) {
      final normalized = text.trim().toLowerCase();
      if (normalized.length >= 2) termsByText[normalized] = concept;
    }

    for (final concept in conceptsById.values) {
      addTerm(concept.title, concept);
      addTerm(concept.getTitle('id'), concept);
      addTerm(concept.slug.replaceAll('-', ' '), concept);

      final acronym = RegExp(
        r'\(([A-Za-z0-9\-]{2,})\)',
      ).firstMatch(concept.title)?.group(1);
      if (acronym != null) addTerm(acronym, concept);

      final acronymId = RegExp(
        r'\(([A-Za-z0-9\-]{2,})\)',
      ).firstMatch(concept.getTitle('id'))?.group(1);
      if (acronymId != null) addTerm(acronymId, concept);
    }

    for (final entry in _aliasesByConceptId.entries) {
      final concept = conceptsById[entry.key];
      if (concept == null) continue;
      for (final alias in entry.value.split('|')) {
        addTerm(alias, concept);
      }
    }

    final terms =
        termsByText.entries
            .map((entry) => _GlossaryTerm(entry.key, entry.value))
            .toList()
          ..sort((a, b) {
            final byLength = b.text.length.compareTo(a.text.length);
            return byLength != 0 ? byLength : a.text.compareTo(b.text);
          });
    return List.unmodifiable(terms);
  }

  static List<EconomyGlossaryMatch> findMatches(String text) {
    if (text.isEmpty || _terms.isEmpty) return [];

    final alternatives = _terms
        .map((term) => RegExp.escape(term.text))
        .join('|');
    final pattern = RegExp(
      '(?=(?<![A-Za-zÀ-ÖØ-öø-ÿ0-9_])($alternatives)(?![A-Za-zÀ-ÖØ-öø-ÿ0-9_]))',
      caseSensitive: false,
    );
    final candidates =
        pattern.allMatches(text).map((match) {
          final matchedText = match.group(1)!;
          final concept = _terms
              .firstWhere((term) => term.text == matchedText.toLowerCase())
              .concept;
          return EconomyGlossaryMatch(
            start: match.start,
            end: match.start + matchedText.length,
            text: matchedText,
            concept: concept,
          );
        }).toList()..sort((a, b) {
          final byLength = (b.end - b.start).compareTo(a.end - a.start);
          return byLength != 0 ? byLength : a.start.compareTo(b.start);
        });

    final selected = <EconomyGlossaryMatch>[];
    for (final candidate in candidates) {
      final overlaps = selected.any(
        (match) => candidate.start < match.end && match.start < candidate.end,
      );
      if (!overlaps) selected.add(candidate);
    }
    selected.sort((a, b) => a.start.compareTo(b.start));
    return selected;
  }
}

class _GlossaryTerm {
  final String text;
  final EconomyConcept concept;

  const _GlossaryTerm(this.text, this.concept);
}
