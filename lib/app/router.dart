import 'package:go_router/go_router.dart';
import 'package:world_puzzle/features/game/gameplay_screen.dart';
import 'package:world_puzzle/features/levels/level_map_screen.dart';
import 'package:world_puzzle/features/worlds/worlds_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/profile/profile_setup_screen.dart';


abstract final class AppRoutes {
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String profileSetup = '/profile-setup';
  static const String home = '/home';
  static const String worlds = '/worlds';
  static const String levelMap = '/levels';
  static const String gameplay = '/play';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.welcome,
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.profileSetup,
      builder: (context, state) => const ProfileSetupScreen(),
    ),
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.worlds,
      builder: (context, state) => const WorldsScreen(),
    ),
    GoRoute(
      path: AppRoutes.levelMap,
      builder: (context, state) => const LevelMapScreen(),
    ),
    GoRoute(
      path: '${AppRoutes.gameplay}/:levelId',
      builder: (context, state) {
        final levelId = state.pathParameters['levelId'] ?? 'ch_01';
        return GameplayScreen(levelId: levelId);
      },
    ),
  ],
);