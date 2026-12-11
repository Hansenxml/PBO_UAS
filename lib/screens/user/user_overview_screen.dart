import 'package:flutter/material.dart';

import '../../core/app_constants.dart';
import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../widgets/gradient_header.dart';

class UserOverviewScreen extends StatefulWidget {
  const UserOverviewScreen({
    super.key,
    required this.user,
    required this.onStartQuiz,
    this.bottom,
  });

  /// Tab navigasi modul Kuis, ditempatkan di bawah judul halaman.
  final PreferredSizeWidget? bottom;

  final RegularUser user;
  final Future<void> Function(String category, String difficulty, int count) onStartQuiz;

  @override
  State<UserOverviewScreen> createState() => _UserOverviewScreenState();
}

class _UserOverviewScreenState extends State<UserOverviewScreen> {
  String _category = 'Semua';
  String _difficulty = 'Semua';
  int _questionCount = 10;
  bool _starting = false;

  Future<void> _start() async {
    setState(() => _starting = true);
    await widget.onStartQuiz(_category, _difficulty, _questionCount);
    if (mounted) setState(() => _starting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Beranda'), bottom: widget.bottom),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: <Widget>[
          GradientHeader(
            title: 'Halo, ${widget.user.name.split(' ').first}',
            subtitle: widget.user.dashboardTitle,
            icon: Icons.rocket_launch_rounded,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.stars_rounded, color: Colors.amber, size: 20),
                  const SizedBox(width: 6),
                  Text('${widget.user.totalPoints}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Atur sesi kuis', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(labelText: 'Kategori', prefixIcon: Icon(Icons.category_outlined)),
                    items: AppConstants.categories
                        .map((String item) => DropdownMenuItem<String>(value: item, child: Text(item)))
                        .toList(),
                    onChanged: (String? value) => setState(() => _category = value ?? 'Semua'),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _difficulty,
                    decoration: const InputDecoration(labelText: 'Tingkat kesulitan', prefixIcon: Icon(Icons.signal_cellular_alt_rounded)),
                    items: AppConstants.difficulties
                        .map((String item) => DropdownMenuItem<String>(value: item, child: Text(item)))
                        .toList(),
                    onChanged: (String? value) => setState(() => _difficulty = value ?? 'Semua'),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      const Text('Jumlah pertanyaan', style: TextStyle(fontWeight: FontWeight.w700)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(color: AppTheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                        child: Text('$_questionCount soal', style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  Slider(
                    value: _questionCount.toDouble(),
                    min: 5,
                    max: 15,
                    divisions: 2,
                    label: '$_questionCount',
                    onChanged: (double value) => setState(() => _questionCount = value.round()),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _starting ? null : _start,
                    icon: _starting
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : const Icon(Icons.play_arrow_rounded),
                    label: const Text('Mulai Kuis Random'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Cara kerja', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          const Row(
            children: <Widget>[
              Expanded(child: _FeatureCard(icon: Icons.shuffle_rounded, title: 'Acak', description: 'Soal dipilih acak dari SQLite.')),
              SizedBox(width: 12),
              Expanded(child: _FeatureCard(icon: Icons.bolt_rounded, title: 'Poin', description: 'Kesulitan menentukan bonus poin.')),
            ],
          ),
          const SizedBox(height: 12),
          const Row(
            children: <Widget>[
              Expanded(child: _FeatureCard(icon: Icons.insights_rounded, title: 'Hasil', description: 'Skor dan riwayat tersimpan.')),
              SizedBox(width: 12),
              Expanded(child: _FeatureCard(icon: Icons.lightbulb_outline, title: 'Ulasan', description: 'Lihat jawaban dan penjelasan.')),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.icon, required this.title, required this.description});

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: AppTheme.primary),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(description, style: const TextStyle(fontSize: 12, height: 1.4)),
          ],
        ),
      ),
    );
  }
}
