enum ConceptSectionType {
  definition,
  whyItMatters,
  howItWorks,
  realWorldExample,
  impactOnIndividuals,
  commonMisconceptions,
  peggyTakeaway,
}

class LocalizedSectionContent {
  final String heading;
  final String content;
  final List<String> bulletPoints;

  const LocalizedSectionContent({
    required this.heading,
    required this.content,
    this.bulletPoints = const [],
  });
}

class ConceptSection {
  final ConceptSectionType type;
  final String heading;
  final String content;
  final List<String> bulletPoints;
  final Map<String, LocalizedSectionContent> translations;

  const ConceptSection({
    required this.type,
    required this.heading,
    required this.content,
    this.bulletPoints = const [],
    this.translations = const {},
  });

  String getHeading([String? locale]) =>
      (locale != null && translations.containsKey(locale))
          ? translations[locale]!.heading
          : heading;

  String getContent([String? locale]) =>
      (locale != null && translations.containsKey(locale))
          ? translations[locale]!.content
          : content;

  List<String> getBulletPoints([String? locale]) =>
      (locale != null && translations.containsKey(locale))
          ? translations[locale]!.bulletPoints
          : bulletPoints;
}

class LocalizedConceptContent {
  final String title;
  final String category;
  final String shortDescription;
  final String definition;

  const LocalizedConceptContent({
    required this.title,
    required this.category,
    required this.shortDescription,
    required this.definition,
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
  final Map<String, LocalizedConceptContent> translations;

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
    this.translations = const {},
  });

  String get categoryDisplayName => category;

  String getTitle([String? locale]) =>
      (locale != null && translations.containsKey(locale))
          ? translations[locale]!.title
          : title;

  String getCategory([String? locale]) =>
      (locale != null && translations.containsKey(locale))
          ? translations[locale]!.category
          : category;

  String getShortDescription([String? locale]) =>
      (locale != null && translations.containsKey(locale))
          ? translations[locale]!.shortDescription
          : shortDescription;

  String getDefinition([String? locale]) =>
      (locale != null && translations.containsKey(locale))
          ? translations[locale]!.definition
          : definition;

  List<ConceptSection> getSections([String? locale]) => sections;
}
