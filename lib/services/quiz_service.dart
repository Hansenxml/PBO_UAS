import '../models/quiz_attempt.dart';
import '../models/quiz_question.dart';
import 'database_service.dart';

abstract class ScoreStrategy {
  int calculate({required int correctAnswers, required int totalQuestions});
}

class PercentageScoreStrategy implements ScoreStrategy {
  @override
  int calculate({required int correctAnswers, required int totalQuestions}) {
    if (totalQuestions == 0) return 0;
    return ((correctAnswers / totalQuestions) * 100).round();
  }
}

class QuizSession {
  final List<QuizQuestion> _questions;
  final Map<int, int> _selectedAnswers = <int, int>{};
  int _currentIndex = 0;

  QuizSession(List<QuizQuestion> questions) : _questions = List<QuizQuestion>.from(questions) {
    if (_questions.isEmpty) {
      throw ArgumentError('Sesi kuis membutuhkan minimal satu pertanyaan.');
    }
  }

  List<QuizQuestion> get questions => List<QuizQuestion>.unmodifiable(_questions);
  Map<int, int> get selectedAnswers => Map<int, int>.unmodifiable(_selectedAnswers);
  int get currentIndex => _currentIndex;
  QuizQuestion get currentQuestion => _questions[_currentIndex];
  int get totalQuestions => _questions.length;
  bool get isFirst => _currentIndex == 0;
  bool get isLast => _currentIndex == _questions.length - 1;
  double get progress => (_currentIndex + 1) / _questions.length;
  int? get currentSelection => currentQuestion.id == null ? null : _selectedAnswers[currentQuestion.id];

  void answer(int selectedIndex) {
    final int? questionId = currentQuestion.id;
    if (questionId == null) return;
    _selectedAnswers[questionId] = selectedIndex;
  }

  bool next() {
    if (isLast) return false;
    _currentIndex++;
    return true;
  }

  bool previous() {
    if (isFirst) return false;
    _currentIndex--;
    return true;
  }

  int get correctAnswers {
    int total = 0;
    for (final QuizQuestion question in _questions) {
      final int? selected = question.id == null ? null : _selectedAnswers[question.id];
      if (selected != null && question.isCorrect(selected)) total++;
    }
    return total;
  }

  int get earnedPoints {
    int total = 0;
    for (final QuizQuestion question in _questions) {
      final int? selected = question.id == null ? null : _selectedAnswers[question.id];
      if (selected != null) total += question.pointsFor(selected);
    }
    return total;
  }
}

class QuizService {
  QuizService({
    DatabaseService? databaseService,
    ScoreStrategy? scoreStrategy,
  })  : _databaseService = databaseService ?? DatabaseService.instance,
        _scoreStrategy = scoreStrategy ?? PercentageScoreStrategy();

  final DatabaseService _databaseService;
  final ScoreStrategy _scoreStrategy;

  Future<QuizSession> createRandomSession({
    int count = 10,
    String category = 'Semua',
    String difficulty = 'Semua',
  }) async {
    final List<QuizQuestion> questions = await _databaseService.getQuestions(
      category: category,
      difficulty: difficulty,
      limit: count,
      random: true,
    );
    return QuizSession(questions);
  }

  Future<QuizAttempt> finishSession({
    required int userId,
    required QuizSession session,
  }) async {
    final int score = _scoreStrategy.calculate(
      correctAnswers: session.correctAnswers,
      totalQuestions: session.totalQuestions,
    );
    final QuizAttempt attempt = QuizAttempt(
      userId: userId,
      score: score,
      correctAnswers: session.correctAnswers,
      totalQuestions: session.totalQuestions,
      points: session.earnedPoints,
    );
    return _databaseService.saveAttempt(
      attempt: attempt,
      questions: session.questions,
      selectedAnswers: session.selectedAnswers,
    );
  }
}
