enum UserRole { admin, pengguna }

abstract class AppUser {
  int? _id;
  String _name;
  String _username;
  String? _email;
  String _passwordHash;
  final UserRole _role;
  final DateTime _createdAt;

  AppUser({
    int? id,
    required String name,
    required String username,
    required String passwordHash,
    required UserRole role,
    String? email,
    DateTime? createdAt,
  })  : _id = id,
        _name = name.trim(),
        _username = username.trim().toLowerCase(),
        _email = _cleanEmail(email),
        _passwordHash = passwordHash,
        _role = role,
        _createdAt = createdAt ?? DateTime.now();

  int? get id => _id;
  String get name => _name;
  String get username => _username;

  /// Email dipakai sebagai kunci akun Firebase Auth (login terpadu).
  String? get email => _email;
  String get passwordHash => _passwordHash;
  UserRole get role => _role;
  DateTime get createdAt => _createdAt;

  set id(int? value) => _id = value;

  set name(String value) {
    final String cleanValue = value.trim();
    if (cleanValue.length < 3) {
      throw ArgumentError('Nama minimal 3 karakter.');
    }
    _name = cleanValue;
  }

  set username(String value) {
    final String cleanValue = value.trim().toLowerCase();
    if (cleanValue.length < 4) {
      throw ArgumentError('Username minimal 4 karakter.');
    }
    _username = cleanValue;
  }

  set email(String? value) {
    final String? cleanValue = _cleanEmail(value);
    if (cleanValue != null && !cleanValue.contains('@')) {
      throw ArgumentError('Format email tidak valid.');
    }
    _email = cleanValue;
  }

  static String? _cleanEmail(String? value) {
    final String? cleanValue = value?.trim().toLowerCase();
    return (cleanValue == null || cleanValue.isEmpty) ? null : cleanValue;
  }

  set passwordHash(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Password hash tidak boleh kosong.');
    }
    _passwordHash = value;
  }

  String get roleLabel;
  String get dashboardTitle;
  bool get canManageQuestions;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': _id,
      'name': _name,
      'username': _username,
      'email': _email,
      'password_hash': _passwordHash,
      'role': _role.name,
      'created_at': _createdAt.toIso8601String(),
    };
  }

  static AppUser fromMap(Map<String, Object?> map) {
    final UserRole role = UserRole.values.firstWhere(
      (UserRole item) => item.name == map['role'],
      orElse: () => UserRole.pengguna,
    );

    if (role == UserRole.admin) {
      return AdminUser.fromMap(map);
    }
    return RegularUser.fromMap(map);
  }
}

class AdminUser extends AppUser {
  AdminUser({
    super.id,
    required super.name,
    required super.username,
    required super.passwordHash,
    super.email,
    super.createdAt,
  }) : super(role: UserRole.admin);

  // Named constructor: idiom Dart untuk kebutuhan yang menyerupai
  // constructor overloading.
  AdminUser.fromMap(Map<String, Object?> map)
      : this(
          id: map['id'] as int?,
          name: map['name'] as String,
          username: map['username'] as String,
          passwordHash: map['password_hash'] as String,
          email: map['email'] as String?,
          createdAt: DateTime.parse(map['created_at'] as String),
        );

  @override
  String get roleLabel => 'Administrator';

  @override
  String get dashboardTitle => 'Pusat Kontrol Kuis';

  @override
  bool get canManageQuestions => true;
}

class RegularUser extends AppUser {
  int _totalPoints;

  RegularUser({
    super.id,
    required super.name,
    required super.username,
    required super.passwordHash,
    super.email,
    super.createdAt,
    int totalPoints = 0,
  })  : _totalPoints = totalPoints,
        super(role: UserRole.pengguna);

  RegularUser.fromMap(Map<String, Object?> map)
      : this(
          id: map['id'] as int?,
          name: map['name'] as String,
          username: map['username'] as String,
          passwordHash: map['password_hash'] as String,
          email: map['email'] as String?,
          createdAt: DateTime.parse(map['created_at'] as String),
          totalPoints: (map['total_points'] as int?) ?? 0,
        );

  int get totalPoints => _totalPoints;

  set totalPoints(int value) {
    if (value < 0) throw ArgumentError('Poin tidak boleh negatif.');
    _totalPoints = value;
  }

  @override
  String get roleLabel => 'Pengguna';

  @override
  String get dashboardTitle => 'Siap Uji Pengetahuanmu?';

  @override
  bool get canManageQuestions => false;

  @override
  Map<String, Object?> toMap() {
    final Map<String, Object?> map = super.toMap();
    map['total_points'] = _totalPoints;
    return map;
  }
}
