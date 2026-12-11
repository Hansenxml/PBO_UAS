import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/app_constants.dart';
import '../core/password_hasher.dart';
import '../models/app_user.dart';
import '../models/dashboard_stats.dart';
import '../models/quiz_answer.dart';
import '../models/quiz_attempt.dart';
import '../models/quiz_question.dart';

class DatabaseService {
  DatabaseService._internal();

  static final DatabaseService instance = DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final String databasesPath = await getDatabasesPath();
    final String path = p.join(databasesPath, 'quizify_pbo.db');

    return openDatabase(
      path,
      version: 2,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  /// v1 -> v2: kolom email untuk menghubungkan akun SQLite dengan Firebase Auth.
  Future<void> _upgradeDatabase(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE users ADD COLUMN email TEXT');
      await db.execute('CREATE UNIQUE INDEX idx_users_email ON users(email)');
    }
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        username TEXT NOT NULL UNIQUE,
        email TEXT,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL CHECK(role IN ('admin', 'pengguna')),
        total_points INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question_text TEXT NOT NULL,
        options_json TEXT NOT NULL,
        correct_index INTEGER NOT NULL,
        category TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        explanation TEXT NOT NULL DEFAULT '',
        question_type TEXT NOT NULL DEFAULT 'multiple_choice',
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE quiz_attempts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        score INTEGER NOT NULL,
        correct_answers INTEGER NOT NULL,
        total_questions INTEGER NOT NULL,
        points INTEGER NOT NULL,
        completed_at TEXT NOT NULL,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE quiz_answers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        attempt_id INTEGER NOT NULL,
        question_id INTEGER NOT NULL,
        selected_index INTEGER NOT NULL,
        is_correct INTEGER NOT NULL,
        FOREIGN KEY(attempt_id) REFERENCES quiz_attempts(id) ON DELETE CASCADE,
        FOREIGN KEY(question_id) REFERENCES questions(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE UNIQUE INDEX idx_users_email ON users(email)');

    await _seedAdmin(db);
    await _seedQuestions(db);
  }

  Future<void> _seedAdmin(Database db) async {
    final AdminUser admin = AdminUser(
      name: 'Administrator',
      username: 'admin',
      email: AppConstants.adminEmail,
      passwordHash: PasswordHasher.hash('admin123'),
    );
    final Map<String, Object?> data = admin.toMap()..remove('id');
    await db.insert('users', data);
  }

  Future<void> _seedQuestions(Database db) async {
    final List<QuizQuestion> questions = <QuizQuestion>[
      MultipleChoiceQuestion(
        text: 'Konsep PBO yang menyembunyikan detail implementasi disebut ...',
        options: const <String>['Inheritance', 'Encapsulation', 'Polymorphism', 'Overriding'],
        correctIndex: 1,
        category: 'Pemrograman',
        difficulty: 'Mudah',
        explanation: 'Encapsulation membungkus data dan perilaku serta membatasi akses langsung.',
      ),
      MultipleChoiceQuestion(
        text: 'Kata kunci Dart untuk membuat kelas abstrak adalah ...',
        options: const <String>['interface', 'virtual', 'abstract', 'sealed only'],
        correctIndex: 2,
        category: 'Pemrograman',
        difficulty: 'Mudah',
        explanation: 'Dart menggunakan kata kunci abstract sebelum deklarasi class.',
      ),
      TrueFalseQuestion(
        text: 'Dart mendukung true method overloading berdasarkan perbedaan parameter.',
        correctAnswer: false,
        category: 'Pemrograman',
        difficulty: 'Sedang',
        explanation: 'Dart menggunakan named constructor, optional parameter, atau nama method berbeda.',
      ),
      MultipleChoiceQuestion(
        text: 'Method pada subclass yang mengganti implementasi superclass menerapkan ...',
        options: const <String>['Overriding', 'Overloading', 'Aggregation', 'Composition'],
        correctIndex: 0,
        category: 'Pemrograman',
        difficulty: 'Mudah',
        explanation: 'Overriding mengganti implementasi method yang diwariskan.',
      ),
      MultipleChoiceQuestion(
        text: 'Simbol awal nama anggota yang membuatnya private pada library Dart adalah ...',
        options: const <String>['#', '_', '@', r'$'],
        correctIndex: 1,
        category: 'Pemrograman',
        difficulty: 'Mudah',
        explanation: 'Identifier yang diawali underscore bersifat library-private.',
      ),
      TrueFalseQuestion(
        text: 'SQLite merupakan database relasional yang dapat disimpan secara lokal di perangkat.',
        correctAnswer: true,
        category: 'Pemrograman',
        difficulty: 'Mudah',
        explanation: 'SQLite adalah embedded relational database tanpa server terpisah.',
      ),
      MultipleChoiceQuestion(
        text: 'Planet terbesar dalam tata surya adalah ...',
        options: const <String>['Bumi', 'Saturnus', 'Jupiter', 'Neptunus'],
        correctIndex: 2,
        category: 'Sains',
        difficulty: 'Mudah',
        explanation: 'Jupiter memiliki diameter dan massa terbesar di tata surya.',
      ),
      MultipleChoiceQuestion(
        text: 'Satuan SI untuk gaya adalah ...',
        options: const <String>['Joule', 'Newton', 'Watt', 'Pascal'],
        correctIndex: 1,
        category: 'Sains',
        difficulty: 'Mudah',
        explanation: 'Gaya diukur dalam newton (N).',
      ),
      TrueFalseQuestion(
        text: 'Air murni mendidih pada 100°C pada tekanan satu atmosfer.',
        correctAnswer: true,
        category: 'Sains',
        difficulty: 'Mudah',
        explanation: 'Pada tekanan standar, titik didih air murni adalah 100°C.',
      ),
      MultipleChoiceQuestion(
        text: 'Proses tumbuhan mengubah energi cahaya menjadi energi kimia disebut ...',
        options: const <String>['Respirasi', 'Transpirasi', 'Fotosintesis', 'Fermentasi'],
        correctIndex: 2,
        category: 'Sains',
        difficulty: 'Mudah',
        explanation: 'Fotosintesis menggunakan cahaya untuk membentuk glukosa.',
      ),
      MultipleChoiceQuestion(
        text: 'DNA terutama berada pada bagian sel eukariotik yang disebut ...',
        options: const <String>['Ribosom', 'Nukleus', 'Lisosom', 'Sitoplasma'],
        correctIndex: 1,
        category: 'Sains',
        difficulty: 'Sedang',
        explanation: 'Sebagian besar DNA sel eukariotik tersimpan di nukleus.',
      ),
      MultipleChoiceQuestion(
        text: 'Ibu kota Provinsi Kalimantan Barat adalah ...',
        options: const <String>['Pontianak', 'Samarinda', 'Palangka Raya', 'Banjarmasin'],
        correctIndex: 0,
        category: 'Pengetahuan Umum',
        difficulty: 'Mudah',
        explanation: 'Pontianak merupakan ibu kota Provinsi Kalimantan Barat.',
      ),
      MultipleChoiceQuestion(
        text: 'Semboyan Bhinneka Tunggal Ika berasal dari kitab ...',
        options: const <String>['Negarakertagama', 'Sutasoma', 'Arjunawiwaha', 'Pararaton'],
        correctIndex: 1,
        category: 'Pengetahuan Umum',
        difficulty: 'Sedang',
        explanation: 'Ungkapan tersebut berasal dari Kakawin Sutasoma karya Mpu Tantular.',
      ),
      TrueFalseQuestion(
        text: 'Indonesia memproklamasikan kemerdekaan pada 17 Agustus 1945.',
        correctAnswer: true,
        category: 'Pengetahuan Umum',
        difficulty: 'Mudah',
        explanation: 'Proklamasi Kemerdekaan Indonesia dibacakan pada 17 Agustus 1945.',
      ),
      MultipleChoiceQuestion(
        text: 'Organisasi ASEAN didirikan melalui deklarasi yang ditandatangani di ...',
        options: const <String>['Jakarta', 'Bangkok', 'Manila', 'Kuala Lumpur'],
        correctIndex: 1,
        category: 'Pengetahuan Umum',
        difficulty: 'Sedang',
        explanation: 'ASEAN didirikan melalui Deklarasi Bangkok pada 8 Agustus 1967.',
      ),
      MultipleChoiceQuestion(
        text: 'Dalam SQL, perintah untuk membaca data dari tabel adalah ...',
        options: const <String>['INSERT', 'UPDATE', 'SELECT', 'DROP'],
        correctIndex: 2,
        category: 'Pemrograman',
        difficulty: 'Mudah',
        explanation: 'SELECT digunakan untuk mengambil baris data dari satu atau lebih tabel.',
      ),
      MultipleChoiceQuestion(
        text: 'Relasi “is-a” dalam PBO paling tepat diwujudkan melalui ...',
        options: const <String>['Inheritance', 'Composition', 'Dependency injection', 'Serialization'],
        correctIndex: 0,
        category: 'Pemrograman',
        difficulty: 'Sedang',
        explanation: 'Inheritance menggambarkan bahwa subclass merupakan jenis dari superclass.',
      ),
      MultipleChoiceQuestion(
        text: 'Kemampuan satu referensi superclass memanggil perilaku berbeda pada subclass disebut ...',
        options: const <String>['Encapsulation', 'Polymorphism', 'Abstraction', 'Coupling'],
        correctIndex: 1,
        category: 'Pemrograman',
        difficulty: 'Sedang',
        explanation: 'Polymorphism memungkinkan satu tipe referensi mewakili banyak bentuk objek.',
      ),
      TrueFalseQuestion(
        text: 'Konstruktor digunakan untuk menginisialisasi keadaan awal objek.',
        correctAnswer: true,
        category: 'Pemrograman',
        difficulty: 'Mudah',
        explanation: 'Konstruktor dijalankan ketika objek dibuat.',
      ),
      MultipleChoiceQuestion(
        text: 'Gas yang paling banyak terdapat di atmosfer Bumi adalah ...',
        options: const <String>['Oksigen', 'Nitrogen', 'Karbon dioksida', 'Hidrogen'],
        correctIndex: 1,
        category: 'Sains',
        difficulty: 'Sedang',
        explanation: 'Sekitar 78% atmosfer Bumi tersusun atas nitrogen.',
      ),
      MultipleChoiceQuestion(
        text: 'Kecepatan cahaya di ruang hampa mendekati ...',
        options: const <String>['3×10⁵ m/s', '3×10⁶ m/s', '3×10⁸ m/s', '3×10¹⁰ m/s'],
        correctIndex: 2,
        category: 'Sains',
        difficulty: 'Sulit',
        explanation: 'Kecepatan cahaya di vakum sekitar 299.792.458 m/s.',
      ),
      MultipleChoiceQuestion(
        text: 'Pulau terluas yang seluruh wilayahnya berada di Indonesia adalah ...',
        options: const <String>['Jawa', 'Sulawesi', 'Sumatra', 'Halmahera'],
        correctIndex: 2,
        category: 'Pengetahuan Umum',
        difficulty: 'Sedang',
        explanation: 'Dari pilihan tersebut, Sumatra merupakan yang terluas.',
      ),
      TrueFalseQuestion(
        text: 'Method abstract boleh memiliki implementasi penuh di dalam abstract class.',
        correctAnswer: false,
        category: 'Pemrograman',
        difficulty: 'Sedang',
        explanation: 'Method abstract hanya mendeklarasikan signature tanpa body.',
      ),
      MultipleChoiceQuestion(
        text: 'Prinsip SOLID yang menyatakan satu class sebaiknya memiliki satu alasan untuk berubah adalah ...',
        options: const <String>[
          'Open/Closed Principle',
          'Single Responsibility Principle',
          'Interface Segregation Principle',
          'Dependency Inversion Principle',
        ],
        correctIndex: 1,
        category: 'Pemrograman',
        difficulty: 'Sulit',
        explanation: 'SRP membatasi tanggung jawab utama sebuah class.',
      ),
    ];

    final Batch batch = db.batch();
    for (final QuizQuestion question in questions) {
      final Map<String, Object?> map = question.toMap()..remove('id');
      batch.insert('questions', map);
    }
    await batch.commit(noResult: true);
  }

  Future<int> insertUser(AppUser user) async {
    final Database db = await database;
    final Map<String, Object?> map = user.toMap()..remove('id');
    return db.insert('users', map);
  }

  Future<AppUser?> findUserByUsername(String username) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: <Object?>[username.trim().toLowerCase()],
      limit: 1,
    );
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  Future<AppUser?> findUserByEmail(String email) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: <Object?>[email.trim().toLowerCase()],
      limit: 1,
    );
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  Future<AppUser?> findUserById(int id) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  Future<void> updateUserEmail(int id, String email) async {
    final Database db = await database;
    await db.update(
      'users',
      <String, Object?>{'email': email.trim().toLowerCase()},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<List<AppUser>> getUsers() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      'users',
      orderBy: 'created_at DESC',
    );
    return rows.map(AppUser.fromMap).toList();
  }

  Future<int> insertQuestion(QuizQuestion question) async {
    final Database db = await database;
    final Map<String, Object?> map = question.toMap()..remove('id');
    return db.insert('questions', map);
  }

  Future<int> updateQuestion(QuizQuestion question) async {
    if (question.id == null) throw ArgumentError('ID pertanyaan wajib tersedia.');
    final Database db = await database;
    final Map<String, Object?> map = question.toMap()..remove('id');
    return db.update(
      'questions',
      map,
      where: 'id = ?',
      whereArgs: <Object?>[question.id],
    );
  }

  Future<int> deleteQuestion(int id) async {
    final Database db = await database;
    return db.delete('questions', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<List<QuizQuestion>> getQuestions({
    String? category,
    String? difficulty,
    int? limit,
    bool random = false,
  }) async {
    final Database db = await database;
    final List<String> conditions = <String>[];
    final List<Object?> arguments = <Object?>[];

    if (category != null && category != 'Semua') {
      conditions.add('category = ?');
      arguments.add(category);
    }
    if (difficulty != null && difficulty != 'Semua') {
      conditions.add('difficulty = ?');
      arguments.add(difficulty);
    }

    final List<Map<String, Object?>> rows = await db.query(
      'questions',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: arguments.isEmpty ? null : arguments,
      orderBy: random ? 'RANDOM()' : 'created_at DESC',
      limit: limit,
    );
    return rows.map(QuizQuestion.fromMap).toList();
  }

  Future<int> countQuestions({String? category, String? difficulty}) async {
    final Database db = await database;
    final List<String> conditions = <String>[];
    final List<Object?> arguments = <Object?>[];
    if (category != null && category != 'Semua') {
      conditions.add('category = ?');
      arguments.add(category);
    }
    if (difficulty != null && difficulty != 'Semua') {
      conditions.add('difficulty = ?');
      arguments.add(difficulty);
    }
    final String whereClause = conditions.isEmpty ? '' : ' WHERE ${conditions.join(' AND ')}';
    final List<Map<String, Object?>> result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM questions$whereClause',
      arguments,
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<QuizAttempt> saveAttempt({
    required QuizAttempt attempt,
    required List<QuizQuestion> questions,
    required Map<int, int> selectedAnswers,
  }) async {
    final Database db = await database;
    return db.transaction((Transaction txn) async {
      final Map<String, Object?> attemptMap = attempt.toMap()..remove('id');
      final int attemptId = await txn.insert('quiz_attempts', attemptMap);
      attempt.id = attemptId;

      final Batch batch = txn.batch();
      for (final QuizQuestion question in questions) {
        final int? questionId = question.id;
        final int? selectedIndex = questionId == null ? null : selectedAnswers[questionId];
        if (questionId == null || selectedIndex == null) continue;
        final QuizAnswer answer = QuizAnswer(
          attemptId: attemptId,
          questionId: questionId,
          selectedIndex: selectedIndex,
          isCorrect: question.isCorrect(selectedIndex),
        );
        final Map<String, Object?> answerMap = answer.toMap()..remove('id');
        batch.insert('quiz_answers', answerMap);
      }
      await batch.commit(noResult: true);

      await txn.rawUpdate(
        'UPDATE users SET total_points = total_points + ? WHERE id = ?',
        <Object?>[attempt.points, attempt.userId],
      );
      return attempt;
    });
  }

  Future<List<QuizAttempt>> getAttemptsByUser(int userId) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      'quiz_attempts',
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
      orderBy: 'completed_at DESC',
    );
    return rows.map(QuizAttempt.fromMap).toList();
  }

  Future<DashboardStats> getDashboardStats() async {
    final Database db = await database;
    final int users = Sqflite.firstIntValue(
          await db.rawQuery("SELECT COUNT(*) FROM users WHERE role = 'pengguna'"),
        ) ??
        0;
    final int questions = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM questions'),
        ) ??
        0;
    final int attempts = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM quiz_attempts'),
        ) ??
        0;
    final List<Map<String, Object?>> averageRows = await db.rawQuery(
      'SELECT AVG(score) AS average_score FROM quiz_attempts',
    );
    final Object? rawAverage = averageRows.first['average_score'];
    final double averageScore = rawAverage == null ? 0 : (rawAverage as num).toDouble();

    return DashboardStats(
      users: users,
      questions: questions,
      attempts: attempts,
      averageScore: averageScore,
    );
  }

  Future<void> resetDatabase() async {
    final Database db = await database;
    final String path = db.path;
    await db.close();
    _database = null;
    await deleteDatabase(path);
    await database;
  }
}
