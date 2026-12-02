enum StepKind { hook, point, reveal, action, warn }

enum TopicGlyph { levels, hazards, ash, prep, during, after, bag }

class RevealItem {
  final String label;
  final String value;

  const RevealItem({required this.label, required this.value});
}

class LessonStep {
  final StepKind kind;
  final String? title;
  final String body;
  final List<RevealItem> reveals;
  final List<String> actions;

  const LessonStep({
    required this.kind,
    this.title,
    required this.body,
    this.reveals = const [],
    this.actions = const [],
  });
}

class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  String get correctOption => options[correctIndex];
}

class EducationTopic {
  final String id;
  final String title;
  final String category;
  final String summary;
  final String readTimeMinutes;
  final String officialSource;
  final TopicGlyph glyph;
  final List<LessonStep> steps;
  final List<QuizQuestion> quiz;

  const EducationTopic({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    required this.readTimeMinutes,
    required this.officialSource,
    required this.glyph,
    required this.steps,
    required this.quiz,
  });

  String get hookHeadline => steps.first.body;
}
