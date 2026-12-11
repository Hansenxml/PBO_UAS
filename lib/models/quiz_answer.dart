class QuizAnswer {
  int? id;
  final int attemptId;
  final int questionId;
  final int selectedIndex;
  final bool isCorrect;

  QuizAnswer({
    this.id,
    required this.attemptId,
    required this.questionId,
    required this.selectedIndex,
    required this.isCorrect,
  });

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'attempt_id': attemptId,
      'question_id': questionId,
      'selected_index': selectedIndex,
      'is_correct': isCorrect ? 1 : 0,
    };
  }
}
