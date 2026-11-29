/// A multiple-choice question with Leitner-style spaced repetition state.
/// Box 0 = new/missed, box 5 = best known. Wrong answers return to box 0.
class LearningQuestion {
  const LearningQuestion({
    required this.id,
    required this.sourceTitle,
    required this.question,
    required this.options,
    required this.answerIndex,
    required this.explanation,
    required this.createdAt,
    this.docId,
    this.page,
    this.box = 0,
    this.attempts = 0,
    this.correct = 0,
    this.lastReviewed,
    this.nextReview,
  });

  static const List<int> intervalDays = [0, 1, 3, 7, 14, 30];

  final String id;
  final String sourceTitle;
  final String? docId;
  final String question;
  final List<String> options;
  final int answerIndex;
  final String explanation;
  final int? page;
  final DateTime createdAt;
  final int box;
  final int attempts;
  final int correct;
  final DateTime? lastReviewed;
  final DateTime? nextReview;

  bool get isDue => nextReview == null || !DateTime.now().isBefore(nextReview!);

  bool get isMastered => box >= 4;

  LearningQuestion answered(bool wasCorrect, DateTime now) {
    final newBox = wasCorrect ? (box + 1 > 5 ? 5 : box + 1) : 0;
    return LearningQuestion(
      id: id,
      sourceTitle: sourceTitle,
      question: question,
      options: options,
      answerIndex: answerIndex,
      explanation: explanation,
      createdAt: createdAt,
      docId: docId,
      page: page,
      box: newBox,
      attempts: attempts + 1,
      correct: correct + (wasCorrect ? 1 : 0),
      lastReviewed: now,
      nextReview: now.add(Duration(days: intervalDays[newBox])),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceTitle': sourceTitle,
        if (docId != null) 'docId': docId,
        'question': question,
        'options': options,
        'answerIndex': answerIndex,
        'explanation': explanation,
        if (page != null) 'page': page,
        'createdAt': createdAt.toIso8601String(),
        'box': box,
        'attempts': attempts,
        'correct': correct,
        if (lastReviewed != null) 'lastReviewed': lastReviewed!.toIso8601String(),
        if (nextReview != null) 'nextReview': nextReview!.toIso8601String(),
      };

  factory LearningQuestion.fromJson(Map<String, dynamic> json) =>
      LearningQuestion(
        id: json['id'] as String,
        sourceTitle: (json['sourceTitle'] as String?) ?? 'Source',
        docId: json['docId'] as String?,
        question: (json['question'] as String?) ?? '',
        options: [for (final o in (json['options'] as List?) ?? const []) o.toString()],
        answerIndex: (json['answerIndex'] as num?)?.toInt() ?? 0,
        explanation: (json['explanation'] as String?) ?? '',
        page: (json['page'] as num?)?.toInt(),
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime.now(),
        box: (json['box'] as num?)?.toInt() ?? 0,
        attempts: (json['attempts'] as num?)?.toInt() ?? 0,
        correct: (json['correct'] as num?)?.toInt() ?? 0,
        lastReviewed: DateTime.tryParse((json['lastReviewed'] as String?) ?? ''),
        nextReview: DateTime.tryParse((json['nextReview'] as String?) ?? ''),
      );
}
