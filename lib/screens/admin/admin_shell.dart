import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../widgets/profile_panel.dart';
import '../../widgets/section_tab_bar.dart';
import 'admin_overview_screen.dart';
import 'question_list_screen.dart';
import 'user_list_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    required this.user,
    required this.onLogout,
  });

  final AppUser user;
  final VoidCallback onLogout;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  int _index = 0;
  int _refreshToken = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this)..addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabs.index != _index) setState(() => _index = _tabs.index);
  }

  void _goTo(int index) => _tabs.animateTo(index);

  void _onQuestionChanged() {
    setState(() => _refreshToken++);
  }

  @override
  Widget build(BuildContext context) {
    final PreferredSizeWidget tabs = buildSectionTabBar(
      _tabs,
      const <String>['Dashboard', 'Soal', 'Pengguna', 'Profil'],
    );

    final List<Widget> pages = <Widget>[
      AdminOverviewScreen(
        user: widget.user,
        refreshToken: _refreshToken,
        onOpenQuestions: () => _goTo(1),
        onOpenUsers: () => _goTo(2),
        bottom: tabs,
      ),
      QuestionListScreen(onChanged: _onQuestionChanged, bottom: tabs),
      UserListScreen(bottom: tabs),
      Scaffold(
        appBar: AppBar(title: const Text('Profil Admin'), bottom: tabs),
        body: ProfilePanel(user: widget.user, onLogout: widget.onLogout),
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
    );
  }
}
