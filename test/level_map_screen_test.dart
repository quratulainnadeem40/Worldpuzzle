import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/screens/level_map_screen.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

void main() {
  testWidgets('renders every planet level map at responsive phone sizes',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await GameState.instance.init();

    final sizes = [
      const Size(320, 568),
      const Size(393, 852),
      const Size(480, 960),
    ];
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;

      for (final planet in kPlanets.where((p) => !p.isStandaloneGame)) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('${planet.id}-${size.width}-${size.height}'),
            home: LevelMapScreen(planet: planet),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('${planet.id}. ${planet.name}'), findsOneWidget);
        expect(
          find.text('LEVEL 1'),
          findsOneWidget,
          reason: 'Missing first card for planet ${planet.id} at $size',
        );
        expect(find.text('LOCKED'), findsWidgets);
        expect(tester.takeException(), isNull);

        if (size == sizes.first) {
          await tester.scrollUntilVisible(
            find.text('LEVEL 8'),
            140,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('LEVEL 8'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    }
  });

  testWidgets('keeps level navigation and lock feedback intact',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await GameState.instance.init();

    final firstPuzzlePlanet = kPlanets.firstWhere((p) => !p.isStandaloneGame);
    const openLevelsKey = ValueKey('open-levels');
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: openLevelsKey,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LevelMapScreen(planet: firstPuzzlePlanet),
                    ),
                  );
                },
                child: const Text('Open levels'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(openLevelsKey));
    await tester.pumpAndSettle();

    await tester.tap(
      find.ancestor(
        of: find.text('LEVEL 2'),
        matching: find.byType(ArcadeButton),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Complete Stage 1'), findsOneWidget);
    expect(find.byType(LevelMapScreen), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(home: LevelMapScreen(planet: firstPuzzlePlanet)),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.text('LEVEL 1'),
        matching: find.byType(ArcadeButton),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(GameplayScreen), findsOneWidget);
  });
}
