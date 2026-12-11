import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/dashboard_stats.dart';
import '../../services/database_service.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/stat_card.dart';

class AdminOverviewScreen extends StatefulWidget {
  const AdminOverviewScreen({
    super.key,
    required this.user,
    required this.refreshToken,
    required this.onOpenQuestions,
    required this.onOpenUsers,
    this.bottom,
  });

  /// Tab navigasi modul Kuis, ditempatkan di bawah judul halaman.
  final PreferredSizeWidget? bottom;

  final AppUser user;
  final int refreshToken;
  final VoidCallback onOpenQuestions;
  final VoidCallback onOpenUsers;

  @override
  State<AdminOverviewScreen> createState() => _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends State<AdminOverviewScreen> {
  late Future<DashboardStats> _futureStats;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AdminOverviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _load();
  }

  void _load() {
    setState(() {
      _futureStats = DatabaseService.instance.getDashboardStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        bottom: widget.bottom,
        actions: <Widget>[IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _load(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: <Widget>[
            GradientHeader(
              title: 'Halo, ${widget.user.name}',
              subtitle: widget.user.dashboardTitle,
              icon: Icons.dashboard_customize_rounded,
            ),
            const SizedBox(height: 22),
            FutureBuilder<DashboardStats>(
              future: _futureStats,
              builder: (BuildContext context, AsyncSnapshot<DashboardStats> snapshot) {
                final DashboardStats stats = snapshot.data ?? const DashboardStats(users: 0, questions: 0, attempts: 0, averageScore: 0);
                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 4 : 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.0,
                  children: <Widget>[
                    StatCard(label: 'Pengguna', value: '${stats.users}', icon: Icons.group_rounded, accent: AppTheme.primary),
                    StatCard(label: 'Pertanyaan', value: '${stats.questions}', icon: Icons.quiz_rounded, accent: AppTheme.secondary),
                    StatCard(label: 'Percobaan', value: '${stats.attempts}', icon: Icons.history_rounded, accent: Colors.orange),
                    StatCard(label: 'Rata-rata', value: stats.averageScore.toStringAsFixed(1), icon: Icons.analytics_rounded, accent: Colors.pink),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            Text('Akses cepat', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: <Widget>[
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    leading: const _ActionIcon(icon: Icons.add_circle_outline_rounded, color: AppTheme.primary),
                    title: const Text('Kelola bank pertanyaan', style: TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: const Text('Tambah, ubah, dan hapus soal kuis.'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: widget.onOpenQuestions,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    leading: const _ActionIcon(icon: Icons.people_alt_outlined, color: AppTheme.secondary),
                    title: const Text('Lihat akun pengguna', style: TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: const Text('Pantau role dan perolehan poin pengguna.'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: widget.onOpenUsers,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.lightbulb_outline_rounded, color: Colors.orange),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Aplikasi memilih pertanyaan dengan ORDER BY RANDOM() pada SQLite, lalu menyimpan percobaan dan detail jawaban dalam satu transaksi database.',
                      style: TextStyle(height: 1.45, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
      child: Icon(icon, color: color),
    );
  }
}
