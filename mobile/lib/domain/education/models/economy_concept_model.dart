enum ConceptSectionType {
  definition,
  whyItMatters,
  howItWorks,
  realWorldExample,
  impactOnIndividuals,
  commonMisconceptions,
  peggyTakeaway,
}

class ConceptSection {
  final ConceptSectionType type;
  final String heading;
  final String content;
  final List<String> bulletPoints;

  const ConceptSection({
    required this.type,
    required this.heading,
    required this.content,
    this.bulletPoints = const [],
  });
}

class EconomyConcept {
  final String id;
  final String slug;
  final String title;
  final String category;
  final String shortDescription;
  final String definition;
  final int readTimeMinutes;
  final List<ConceptSection> sections;
  final List<String> tags;
  final List<String> relatedConceptIds;
  final List<String> relatedEventIds;
  final List<int> linkedLessonIds;

  const EconomyConcept({
    required this.id,
    required this.slug,
    required this.title,
    required this.category,
    required this.shortDescription,
    required this.definition,
    this.readTimeMinutes = 3,
    required this.sections,
    this.tags = const [],
    this.relatedConceptIds = const [],
    this.relatedEventIds = const [],
    this.linkedLessonIds = const [],
  });

  String get categoryDisplayName => category;
}
