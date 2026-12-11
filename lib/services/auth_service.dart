import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../core/app_constants.dart';
import '../core/password_hasher.dart';
import '../core/result.dart';
import '../models/app_user.dart';
import 'database_service.dart';

/// Pintu masuk tunggal untuk autentikasi seluruh aplikasi.
///
/// Satu kali login menghubungkan DUA database sekaligus:
///  1. SQLite   -> data akun kuis (role admin/pengguna, poin, riwayat).
///  2. Firebase -> Firebase Auth + Firestore yang dipakai fitur Elektro.
///
/// Session disimpan di SharedPreferences (id user SQLite), sedangkan sesi
/// Firebase dipertahankan oleh SDK Firebase sendiri. Dengan begitu pengguna
/// cukup login satu kali dan tetap masuk saat aplikasi dibuka ulang.
class AuthService {
  AuthService({
    DatabaseService? databaseService,
    FirebaseAuth? firebaseAuth,
  })  : _databaseService = databaseService ?? DatabaseService.instance,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  static const String _sessionKey = 'session_user_id';
  static const String _invalidCredentials =
      'Username/email atau password tidak sesuai.';
  static final RegExp _emailPattern = RegExp(r'^[\w.+-]+@([\w-]+\.)+[\w-]{2,}$');

  final DatabaseService _databaseService;
  final FirebaseAuth _firebaseAuth;
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  // ---------------------------------------------------------------------------
  // LOGIN
  // ---------------------------------------------------------------------------

  /// [identifier] boleh berupa username ATAU email.
  Future<Result<AppUser>> login({
    required String identifier,
    required String password,
  }) async {
    final String id = identifier.trim().toLowerCase();
    if (id.isEmpty || password.isEmpty) {
      return const Result<AppUser>.failure('Username/email dan password wajib diisi.');
    }

    try {
      final bool byEmail = id.contains('@');
      final AppUser? local = byEmail
          ? await _databaseService.findUserByEmail(id)
          : await _databaseService.findUserByUsername(id);

      if (local != null) return await _loginExisting(local, password);
      if (byEmail) return await _loginFirebaseOnly(id, password);
      return const Result<AppUser>.failure(_invalidCredentials);
    } on FirebaseAuthException catch (error) {
      return Result<AppUser>.failure(_firebaseMessage(error.code));
    } catch (_) {
      return const Result<AppUser>.failure('Login gagal. Silakan coba lagi.');
    }
  }

  /// Akun sudah ada di SQLite: password diverifikasi lokal, lalu Firebase
  /// ikut di-login (akun Firebase dibuat otomatis jika belum ada).
  Future<Result<AppUser>> _loginExisting(AppUser local, String password) async {
    if (!PasswordHasher.verify(password, local.passwordHash)) {
      return const Result<AppUser>.failure(_invalidCredentials);
    }

    final String email = local.email ?? _fallbackEmail(local.username);
    final Result<User> firebase = await _signInOrProvisionFirebase(email, password);
    if (!firebase.isSuccess) {
      return Result<AppUser>.failure(firebase.error!);
    }

    if (local.email == null) {
      try {
        await _databaseService.updateUserEmail(local.id!, email);
        local.email = email;
      } on DatabaseException {
        // Email turunan bentrok dengan akun lain: biarkan kosong, login tetap jalan.
      }
    }

    await _startSession(local);
    return Result<AppUser>.success(local);
  }

  /// Akun hanya ada di Firebase (misalnya akun dari dosen yang dulu dipakai di
  /// Elektro): buat profil pengguna kuis lokal secara otomatis.
  Future<Result<AppUser>> _loginFirebaseOnly(String email, String password) async {
    final UserCredential credential;
    try {
      credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      return Result<AppUser>.failure(
        _isCredentialMiss(error.code) ? _invalidCredentials : _firebaseMessage(error.code),
      );
    }

    final String prefix = email.split('@').first;
    final String displayName = (credential.user?.displayName ?? '').trim();
    final RegularUser user = RegularUser(
      name: displayName.length >= 3 ? displayName : _nameFromPrefix(prefix),
      username: await _uniqueUsername(prefix),
      email: email,
      passwordHash: PasswordHasher.hash(password),
    );
    user.id = await _databaseService.insertUser(user);

    await _startSession(user);
    return Result<AppUser>.success(user);
  }

  // ---------------------------------------------------------------------------
  // REGISTER
  // ---------------------------------------------------------------------------

  Future<Result<AppUser>> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final String cleanEmail = email.trim().toLowerCase();

    if (name.trim().length < 3) {
      return const Result<AppUser>.failure('Nama minimal 3 karakter.');
    }
    if (username.trim().length < 4) {
      return const Result<AppUser>.failure('Username minimal 4 karakter.');
    }
    if (!_emailPattern.hasMatch(cleanEmail)) {
      return const Result<AppUser>.failure('Format email tidak valid.');
    }
    if (password.length < 6) {
      return const Result<AppUser>.failure('Password minimal 6 karakter.');
    }

    try {
      if (await _databaseService.findUserByUsername(username) != null) {
        return const Result<AppUser>.failure('Username sudah digunakan.');
      }
      if (await _databaseService.findUserByEmail(cleanEmail) != null) {
        return const Result<AppUser>.failure('Email sudah digunakan.');
      }

      // 1) Firebase dulu, supaya kegagalan jaringan tidak meninggalkan data setengah jadi.
      final UserCredential credential =
          await _firebaseAuth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      // 2) Simpan ke SQLite; jika gagal, batalkan akun Firebase yang baru dibuat.
      final RegularUser user = RegularUser(
        name: name,
        username: username,
        email: cleanEmail,
        passwordHash: PasswordHasher.hash(password),
      );
      try {
        user.id = await _databaseService.insertUser(user);
      } catch (_) {
        try {
          await credential.user?.delete();
        } catch (_) {}
        rethrow;
      }

      await _startSession(user);
      return Result<AppUser>.success(user);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'email-already-in-use') {
        return const Result<AppUser>.failure(
          'Email sudah terdaftar di Firebase. Silakan masuk memakai email tersebut.',
        );
      }
      return Result<AppUser>.failure(_firebaseMessage(error.code));
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        return const Result<AppUser>.failure('Username atau email sudah digunakan.');
      }
      return const Result<AppUser>.failure('Registrasi gagal. Silakan coba lagi.');
    } on ArgumentError catch (error) {
      return Result<AppUser>.failure(error.message.toString());
    } catch (_) {
      return const Result<AppUser>.failure('Registrasi gagal. Silakan coba lagi.');
    }
  }

  // ---------------------------------------------------------------------------
  // SESSION
  // ---------------------------------------------------------------------------

  /// Dipanggil sekali saat aplikasi dibuka. Mengembalikan user jika sesi masih
  /// valid di KEDUA sisi (SQLite + Firebase), selain itu `null`.
  Future<AppUser?> restoreSession() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int? userId = prefs.getInt(_sessionKey);
    if (userId == null) return null;

    final User? firebaseUser = await _waitForFirebaseUser();
    final AppUser? local = await _databaseService.findUserById(userId);

    final bool valid = firebaseUser != null &&
        local != null &&
        (local.email == null || local.email == firebaseUser.email?.toLowerCase());
    if (!valid) {
      await logout();
      return null;
    }

    _currentUser = local;
    return local;
  }

  Future<void> logout() async {
    _currentUser = null;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    try {
      await _firebaseAuth.signOut();
    } catch (_) {}
  }

  Future<void> _startSession(AppUser user) async {
    _currentUser = user;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sessionKey, user.id!);
  }

  /// Firebase memulihkan sesi secara asinkron; tunggu event pertamanya.
  Future<User?> _waitForFirebaseUser() async {
    final User? current = _firebaseAuth.currentUser;
    if (current != null) return current;
    try {
      return await _firebaseAuth
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // HELPER FIREBASE
  // ---------------------------------------------------------------------------

  Future<Result<User>> _signInOrProvisionFirebase(String email, String password) async {
    try {
      final UserCredential credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return Result<User>.success(credential.user!);
    } on FirebaseAuthException catch (error) {
      if (!_isCredentialMiss(error.code)) {
        return Result<User>.failure(_firebaseMessage(error.code));
      }
    }

    // Akun Firebase belum ada -> buat otomatis dengan password yang sama.
    try {
      final UserCredential credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return Result<User>.success(credential.user!);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'email-already-in-use') {
        return Result<User>.failure(
          'Email $email sudah terdaftar di Firebase dengan password yang berbeda.',
        );
      }
      return Result<User>.failure(_firebaseMessage(error.code));
    }
  }

  bool _isCredentialMiss(String code) {
    return code == 'user-not-found' ||
        code == 'wrong-password' ||
        code == 'invalid-credential' ||
        code == 'invalid-login-credentials';
  }

  String _firebaseMessage(String code) {
    switch (code) {
      case 'network-request-failed':
        return 'Tidak dapat terhubung ke Firebase. Periksa koneksi internet.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun Firebase dinonaktifkan.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';
      case 'operation-not-allowed':
        return 'Login Email/Password belum diaktifkan di Firebase Console.';
      case 'admin-restricted-operation':
        return 'Pembuatan akun baru dinonaktifkan di Firebase Console (User sign-up).';
      default:
        return 'Gagal terhubung ke Firebase ($code).';
    }
  }

  // ---------------------------------------------------------------------------
  // HELPER LAIN
  // ---------------------------------------------------------------------------

  String _fallbackEmail(String username) =>
      '$username@${AppConstants.fallbackEmailDomain}';

  String _nameFromPrefix(String prefix) {
    final String base = prefix.trim();
    if (base.length < 3) return 'Pengguna $base'.trim();
    return base[0].toUpperCase() + base.substring(1);
  }

  Future<String> _uniqueUsername(String prefix) async {
    String base = prefix.toLowerCase().replaceAll(RegExp(r'[^a-z0-9._]'), '_');
    if (base.length < 4) base = '${base}user';

    String candidate = base;
    int suffix = 1;
    while (await _databaseService.findUserByUsername(candidate) != null) {
      suffix++;
      candidate = '$base$suffix';
    }
    return candidate;
  }
}
