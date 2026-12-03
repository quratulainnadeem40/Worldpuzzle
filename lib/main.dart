import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/router.dart';
import 'app/theme/app_theme.dart';
import 'core/services/hive_storage_service.dart';

final hiveStorageProvider = Provider<HiveStorageService>((ref) {
  return HiveStorageService();
});

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: WorldPuzzleApp()));
}

class WorldPuzzleApp extends StatelessWidget {
  const WorldPuzzleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'WorldPuzzle',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      routerConfig: appRouter,
    );
  }
}