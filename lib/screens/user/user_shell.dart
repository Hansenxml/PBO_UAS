import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../models/quiz_attempt.dart';
import '../../services/quiz_service.dart';
import '../../widgets/profile_panel.dart';
import '../../widgets/section_tab_bar.dart';
import '../quiz/quiz_screen.dart';
import 'history_screen.dart';
import 'user_overview_screen.dart';

class UserShell extends StatefulWidget {
  const UserShell({
    super.key,
    required this.user,
    required this.onLogout,
  });

  final RegularUser user;
  final VoidCallback onLogout;

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  int _index = 0;
  int _refreshToken = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this)..addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabs.index != _index) setState(() => _index = _tabs.index);
  }

  Future<void> _startQuiz(String category, String difficulty, int count) async {
    try {
      final QuizSession session = await QuizService().createRandomSession(
        count: count,
        category: category,
        difficulty: difficulty,
      );
      if (!mounted) return;
      final QuizAttempt? attempt = await Navigator.of(context).push<QuizAttempt>(
        MaterialPageRoute<QuizAttempt>(
          builder: (_) => QuizScreen(userId: widget.user.id!, session: session),
        ),
      );
      if (attempt != null) {
        setState(() {
          widget.user.totalPoints += attempt.points;
          _refreshToken++;
        });
      }
    } on ArgumentError {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada soal yang sesuai dengan filter tersebut.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kuis tidak dapat dimulai. Silakan coba lagi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final PreferredSizeWidget tabs = buildSectionTabBar(
      _tabs,
      const <String>['Beranda', 'Riwayat', 'Profil'],
    );

    final List<Widget> pages = <Widget>[
      UserOverviewScreen(user: widget.user, onStartQuiz: _startQuiz, bottom: tabs),
      HistoryScreen(userId: widget.user.id!, refreshToken: _refreshToken, bottom: tabs),
      Scaffold(
        appBar: AppBar(title: const Text('Profil'), bottom: tabs),
        body: ProfilePanel(user: widget.user, onLogout: widget.onLogout),
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
    );
  }
}
