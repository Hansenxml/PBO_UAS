import 'package:flutter/material.dart';

import '../core/app_constants.dart';
import '../core/app_theme.dart';
import '../deteksi/detection_screen.dart';
import '../elektro/elektro_theme.dart';
import '../elektro/home_screen.dart';
import '../models/app_user.dart';
import 'admin/admin_shell.dart';
import 'user/user_shell.dart';

/// Halaman menu setelah login: tiga tombol, satu untuk tiap aplikasi.
///
///  - Quiz    -> modul Quizify PBO (SQLite)
///  - Electro -> manajemen listrik (Firebase Auth + Firestore)
///  - Yolo    -> deteksi objek YOLOv11 (TFLite)
class HomeMenuScreen extends StatelessWidget {
  const HomeMenuScreen({
    super.key,
    required this.user,
    required this.onLogout,
  });

  final AppUser user;
  final VoidCallback onLogout;

  static final ThemeData _yoloTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
  );

  Widget _buildModule(int index) {
    switch (index) {
      case 0:
        final AppUser current = user;
        if (current is AdminUser) {
          return AdminShell(user: current, onLogout: onLogout);
        }
        return UserShell(user: current as RegularUser, onLogout: onLogout);
      case 1:
        return Theme(
          data: ElektroTheme.light,
          child: HomeScreen(onLogout: onLogout),
        );
      default:
        return Theme(
          data: _yoloTheme,
          child: const DetectionScreen(),
        );
    }
  }

  void _open(BuildContext context, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => _buildModule(index)),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Keluar?'),
        content: const Text('Anda akan keluar dari akun.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      AppConstants.homeTitle,
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primary,
                      ),
                    ),
                    const Spacer(),
                    IconButton.filledTonal(
                      onPressed: () => _confirmLogout(context),
                      icon: const Icon(Icons.logout_rounded),
                      tooltip: 'Keluar',
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppConstants.ownerName,
                    style: text.displaySmall?.copyWith(fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user.name == user.roleLabel
                      ? 'Masuk sebagai ${user.name}'
                      : 'Masuk sebagai ${user.name} (${user.roleLabel})',
                  style: text.bodySmall?.copyWith(color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 36),
                _MenuButton(
                  icon: Icons.quiz_rounded,
                  color: AppTheme.primary,
                  title: 'Quiz',
                  subtitle: 'Kuis acak dan bank soal',
                  onTap: () => _open(context, 0),
                ),
                const SizedBox(height: 16),
                _MenuButton(
                  icon: Icons.electric_bolt_rounded,
                  color: Colors.amber.shade700,
                  title: 'Electro',
                  subtitle: 'Manajemen listrik pintar',
                  onTap: () => _open(context, 1),
                ),
                const SizedBox(height: 16),
                _MenuButton(
                  icon: Icons.center_focus_strong_rounded,
                  color: Colors.teal,
                  title: 'Yolo',
                  subtitle: 'Deteksi objek dari foto',
                  onTap: () => _open(context, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: text.bodyMedium?.copyWith(color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
