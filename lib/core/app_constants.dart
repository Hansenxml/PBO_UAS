class AppConstants {
  AppConstants._();

  static const String appName = 'Quizify PBO';
  static const String hubName = 'Quizify Hub';

  /// Teks pada halaman menu setelah login (silakan ubah sesuai kebutuhan).
  static const String homeTitle = 'PBO';
  static const String ownerName = 'Samuel & Affan';

  /// Email akun admin bawaan. Akun Firebase-nya dibuat otomatis saat login pertama.
  static const String adminEmail = 'admin@quizify.app';

  /// Dipakai membentuk email Firebase untuk akun lama yang belum punya email.
  static const String fallbackEmailDomain = 'quizify.app';
  static const int defaultQuizSize = 10;
  static const int secondsPerQuestion = 30;

  static const List<String> categories = <String>[
    'Semua',
    'Pemrograman',
    'Sains',
    'Pengetahuan Umum',
  ];

  static const List<String> difficulties = <String>[
    'Semua',
    'Mudah',
    'Sedang',
    'Sulit',
  ];
}
