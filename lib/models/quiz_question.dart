import 'dart:convert';

abstract class QuizQuestion {
  int? _id;
  String _text;
  List<String> _options;
  int _correctIndex;
  String _category;
  String _difficulty;
  String _explanation;
  final DateTime _createdAt;

  QuizQuestion({
    int? id,
    required String text,
    required List<String> options,
    required int correctIndex,
    required String category,
    required String difficulty,
    String explanation = '',
    DateTime? createdAt,
  })  : _id = id,
        _text = text.trim(),
        _options = List<String>.from(options),
        _correctIndex = correctIndex,
        _category = category,
        _difficulty = difficulty,
        _explanation = explanation.trim(),
        _createdAt = createdAt ?? DateTime.now() {
    _validate();
  }

  int? get id => _id;
  String get text => _text;
  List<String> get options => List<String>.unmodifiable(_options);
  int get correctIndex => _correctIndex;
  String get category => _category;
  String get difficulty => _difficulty;
  String get explanation => _explanation;
  DateTime get createdAt => _createdAt;

  set id(int? value) => _id = value;

  set text(String value) {
    _text = value.trim();
    _validate();
  }

  set options(List<String> value) {
    _options = List<String>.from(value);
    _validate();
  }

  set correctIndex(int value) {
    _correctIndex = value;
    _validate();
  }

  set category(String value) => _category = value.trim();
  set difficulty(String value) => _difficulty = value.trim();
  set explanation(String value) => _explanation = value.trim();

  String get type;
  String get typeLabel;

  bool isCorrect(int selectedIndex);

  int pointsFor(int selectedIndex) {
    if (!isCorrect(selectedIndex)) return 0;
    switch (_difficulty) {
      case 'Sulit':
        return 20;
      case 'Sedang':
        return 15;
      default:
        return 10;
    }
  }

  void _validate() {
    if (_text.length < 5) {
      throw ArgumentError('Pertanyaan minimal 5 karakter.');
    }
    if (_options.length < 2) {
      throw ArgumentError('Pertanyaan harus memiliki minimal 2 opsi.');
    }
    if (_correctIndex < 0 || _correctIndex >= _options.length) {
      throw ArgumentError('Indeks jawaban benar tidak valid.');
    }
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': _id,
      'question_text': _text,
      'options_json': jsonEncode(_options),
      'correct_index': _correctIndex,
      'category': _category,
      'difficulty': _difficulty,
      'explanation': _explanation,
      'question_type': type,
      'created_at': _createdAt.toIso8601String(),
    };
  }

  static QuizQuestion fromMap(Map<String, Object?> map) {
    final String questionType = (map['question_type'] as String?) ?? 'multiple_choice';
    final List<dynamic> decoded = jsonDecode(map['options_json'] as String) as List<dynamic>;
    final List<String> options = decoded.map((dynamic item) => item.toString()).toList();

    if (questionType == 'true_false') {
      return TrueFalseQuestion.fromMap(map, options: options);
    }
    return MultipleChoiceQuestion.fromMap(map, options: options);
  }
}

class MultipleChoiceQuestion extends QuizQuestion {
  MultipleChoiceQuestion({
    super.id,
    required super.text,
    required super.options,
    required super.correctIndex,
    required super.category,
    required super.difficulty,
    super.explanation,
    super.createdAt,
  });

  // Named constructor sebagai bentuk overloading yang idiomatis di Dart.
  MultipleChoiceQuestion.quick({
    required String text,
    required List<String> options,
    required int correctIndex,
  }) : this(
          text: text,
          options: options,
          correctIndex: correctIndex,
          category: 'Pengetahuan Umum',
          difficulty: 'Mudah',
        );

  MultipleChoiceQuestion.fromMap(
    Map<String, Object?> map, {
    required List<String> options,
  }) : this(
          id: map['id'] as int?,
          text: map['question_text'] as String,
          options: options,
          correctIndex: map['correct_index'] as int,
          category: map['category'] as String,
          difficulty: map['difficulty'] as String,
          explanation: (map['explanation'] as String?) ?? '',
          createdAt: DateTime.parse(map['created_at'] as String),
        );

  @override
  String get type => 'multiple_choice';

  @override
  String get typeLabel => 'Pilihan Ganda';

  @override
  bool isCorrect(int selectedIndex) => selectedIndex == correctIndex;
}

class TrueFalseQuestion extends QuizQuestion {
  TrueFalseQuestion({
    super.id,
    required super.text,
    required bool correctAnswer,
    required super.category,
    required super.difficulty,
    super.explanation,
    super.createdAt,
  }) : super(
          options: const <String>['Benar', 'Salah'],
          correctIndex: correctAnswer ? 0 : 1,
        );

  TrueFalseQuestion.fromMap(
    Map<String, Object?> map, {
    required List<String> options,
  }) : super(
          id: map['id'] as int?,
          text: map['question_text'] as String,
          options: options,
          correctIndex: map['correct_index'] as int,
          category: map['category'] as String,
          difficulty: map['difficulty'] as String,
          explanation: (map['explanation'] as String?) ?? '',
          createdAt: DateTime.parse(map['created_at'] as String),
        );

  bool get correctAnswer => correctIndex == 0;

  @override
  String get type => 'true_false';

  @override
  String get typeLabel => 'Benar / Salah';

  @override
  bool isCorrect(int selectedIndex) => selectedIndex == correctIndex;
}
