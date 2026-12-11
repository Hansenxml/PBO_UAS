class QuizAttempt {
  int? id;
  final int userId;
  final int score;
  final int correctAnswers;
  final int totalQuestions;
  final int points;
  final DateTime completedAt;

  QuizAttempt({
    this.id,
    required this.userId,
    required this.score,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.points,
    DateTime? completedAt,
  }) : completedAt = completedAt ?? DateTime.now();

  double get accuracy => totalQuestions == 0 ? 0 : correctAnswers / totalQuestions;

  String get grade {
    if (score >= 90) return 'A';
    if (score >= 80) return 'B';
    if (score >= 70) return 'C';
    if (score >= 60) return 'D';
    return 'E';
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'user_id': userId,
      'score': score,
      'correct_answers': correctAnswers,
      'total_questions': totalQuestions,
      'points': points,
      'completed_at': completedAt.toIso8601String(),
    };
  }

  factory QuizAttempt.fromMap(Map<String, Object?> map) {
    return QuizAttempt(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      score: map['score'] as int,
      correctAnswers: map['correct_answers'] as int,
      totalQuestions: map['total_questions'] as int,
      points: map['points'] as int,
      completedAt: DateTime.parse(map['completed_at'] as String),
    );
  }
}
