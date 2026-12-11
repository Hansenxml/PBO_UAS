import 'package:flutter_test/flutter_test.dart';
import 'package:firebase1/models/app_user.dart';
import 'package:firebase1/models/quiz_question.dart';

void main() {
  test('email pengguna dinormalisasi dan ikut tersimpan di toMap/fromMap', () {
    final RegularUser user = RegularUser(
      name: 'Budi Santoso',
      username: 'budi',
      email: '  Budi@Example.COM ',
      passwordHash: 'hash',
    );

    expect(user.email, 'budi@example.com');

    final Map<String, Object?> map = user.toMap();
    map['id'] = 7;
    final AppUser restored = AppUser.fromMap(map);
    expect(restored, isA<RegularUser>());
    expect(restored.email, 'budi@example.com');
  });

  test('akun lama tanpa email tetap terbaca', () {
    final AppUser legacy = AppUser.fromMap(<String, Object?>{
      'id': 1,
      'name': 'Administrator',
      'username': 'admin',
      'password_hash': 'hash',
      'role': 'admin',
      'created_at': DateTime(2026).toIso8601String(),
    });

    expect(legacy, isA<AdminUser>());
    expect(legacy.email, isNull);
  });

  test('polymorphic question validation works', () {
    final List<QuizQuestion> questions = <QuizQuestion>[
      MultipleChoiceQuestion.quick(
        text: 'Apa hasil 2 + 2?',
        options: const <String>['3', '4', '5', '6'],
        correctIndex: 1,
      ),
      TrueFalseQuestion(
        text: 'Dart adalah bahasa pemrograman.',
        correctAnswer: true,
        category: 'Pemrograman',
        difficulty: 'Mudah',
      ),
    ];

    expect(questions[0].isCorrect(1), isTrue);
    expect(questions[1].isCorrect(0), isTrue);
  });
}
