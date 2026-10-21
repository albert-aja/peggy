enum LessonStepType {
  explanation,
  example,
  keyTakeaway,
  multipleChoice,
  trueFalse,
  fillBlank,
}

class LessonStep {
  final String id;
  final LessonStepType type;
  final String title;
  final String content;
  final String? highlightBox; // key takeaway quote or highlight

  // Interactive exercise fields (for quiz steps)
  final String? question;
  final List<String> options;
  final int? correctIndex;
  final String? correctAnswerText; // for fillBlank
  final String? explanation;
  final String? hint;

  // Cross-reference links
  final String? linkedConceptId;
  final String? linkedEventId;

  const LessonStep({
    required this.id,
    required this.type,
    required this.title,
    required this.content,
    this.highlightBox,
    this.question,
    this.options = const [],
    this.correctIndex,
    this.correctAnswerText,
    this.explanation,
    this.hint,
    this.linkedConceptId,
    this.linkedEventId,
  });

  bool get isInteractive =>
      type == LessonStepType.multipleChoice ||
      type == LessonStepType.trueFalse ||
      type == LessonStepType.fillBlank;
}
