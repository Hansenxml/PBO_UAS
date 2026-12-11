import 'package:flutter/material.dart';

/// Tema asli aplikasi Elektro (amber). Dipasang hanya di tab Elektro agar
/// tampilannya tidak berubah mengikuti tema ungu milik modul Kuis.
class ElektroTheme {
  ElektroTheme._();

  static final ThemeData light = _build();

  static ThemeData _build() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.amber,
        brightness: Brightness.light,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
