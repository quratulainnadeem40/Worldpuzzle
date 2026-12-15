
import 'package:flutter/material.dart';
import 'package:world_puzzle/service/app_route_observer.dart';
import 'package:flutter/services.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/screens/spalsh_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );

  runApp(const WorldPuzzleApp());
}

class WorldPuzzleApp extends StatelessWidget {
  const WorldPuzzleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'World Puzzle',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkArcadeTheme,
      navigatorObservers: [appRouteObserver],
      home: const SplashScreen(),
    );
  }
}
