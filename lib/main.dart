import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/database_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Database #1: Firebase (Auth + Firestore) -> dipakai modul Elektro.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Database #2: SQLite lokal -> dipakai modul Kuis.
  await DatabaseService.instance.database;

  runApp(const HubApp());
}
