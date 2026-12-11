import 'package:flutter/material.dart';

/// Tab navigasi internal modul Kuis.
///
/// Dipasang lewat `AppBar(bottom: ...)` sehingga tampil tepat di bawah tombol
/// kembali dan judul halaman.
TabBar buildSectionTabBar(TabController controller, List<String> labels) {
  return TabBar(
    controller: controller,
    labelStyle: const TextStyle(fontWeight: FontWeight.w700),
    tabs: <Widget>[
      for (final String label in labels) Tab(height: 44, text: label),
    ],
  );
}
