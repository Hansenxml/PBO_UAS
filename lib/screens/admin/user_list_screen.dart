import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../services/database_service.dart';
import '../../widgets/empty_state.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key, this.bottom});

  /// Tab navigasi modul Kuis, ditempatkan di bawah judul halaman.
  final PreferredSizeWidget? bottom;

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  late Future<List<AppUser>> _futureUsers;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    setState(() {
      _futureUsers = DatabaseService.instance.getUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Akun'),
        bottom: widget.bottom,
        actions: <Widget>[IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: FutureBuilder<List<AppUser>>(
        future: _futureUsers,
        builder: (BuildContext context, AsyncSnapshot<List<AppUser>> snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final List<AppUser> users = snapshot.data ?? <AppUser>[];
          if (users.isEmpty) {
            return const EmptyState(icon: Icons.group_outlined, title: 'Belum ada akun', message: 'Akun yang terdaftar akan ditampilkan di sini.');
          }
          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: users.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (BuildContext context, int index) {
                final AppUser user = users[index];
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    leading: CircleAvatar(
                      child: Text(user.name.substring(0, 1).toUpperCase()),
                    ),
                    title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('@${user.username} • ${user.roleLabel}'),
                    trailing: user is RegularUser
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const Icon(Icons.stars_rounded, size: 20),
                              Text('${user.totalPoints}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            ],
                          )
                        : const Icon(Icons.admin_panel_settings_rounded),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
