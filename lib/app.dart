import 'package:flutter/material.dart';

import 'core/app_constants.dart';
import 'core/app_theme.dart';
import 'models/app_user.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_menu_screen.dart';
import 'services/auth_service.dart';

/// Root aplikasi: memulihkan session, lalu memilih Login atau MainShell.
class HubApp extends StatefulWidget {
  const HubApp({super.key});

  @override
  State<HubApp> createState() => _HubAppState();
}

class _HubAppState extends State<HubApp> {
  final AuthService _authService = AuthService();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  AppUser? _currentUser;
  bool _restoring = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  /// Jika sesi tersimpan masih valid, langsung masuk tanpa halaman login.
  Future<void> _restoreSession() async {
    AppUser? user;
    try {
      user = await _authService.restoreSession();
    } catch (_) {
      user = null;
    }
    if (!mounted) return;
    setState(() {
      _currentUser = user;
      _restoring = false;
    });
  }

  void _onAuthenticated(AppUser user) {
    setState(() => _currentUser = user);
  }

  Future<void> _logout() async {
    // Tutup halaman modul (Quiz/Electro/Yolo) yang masih terbuka agar tidak
    // tertinggal di atas halaman login.
    _navigatorKey.currentState?.popUntil((Route<dynamic> route) => route.isFirst);
    await _authService.logout();
    if (!mounted) return;
    setState(() => _currentUser = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: AppConstants.hubName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _buildHome(),
      ),
    );
  }

  Widget _buildHome() {
    if (_restoring) {
      return const Scaffold(
        key: ValueKey<String>('splash'),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final AppUser? user = _currentUser;
    if (user == null) {
      return LoginScreen(
        key: const ValueKey<String>('login'),
        authService: _authService,
        onAuthenticated: _onAuthenticated,
      );
    }

    return HomeMenuScreen(
      key: ValueKey<String>('home-${user.id}'),
      user: user,
      onLogout: _logout,
    );
  }
}
