import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'app.dart';
import 'core/services/firebase_bootstrap.dart';
import 'core/services/hive_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize local Hive storage cleanly with no static seed data.
  await HiveStorageService.init();

  // Initialize Firebase Auth + Firestore if platform config is present.
  await FirebaseBootstrap.initIfConfigured();

  runApp(
    const ProviderScope(
      child: SmartExpenseApp(),
    ),
  );
}
