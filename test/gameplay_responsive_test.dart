import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/service/storage_service.dart';

void main() {
  testWidgets('all planet stages fit representative Android screen sizes',
      (tester) async {
    final state = GameState.instance;
    state.stageStars.clear();
    for (var planetId = 1; planetId <= 8; planetId++) {
      for (var stage = 1; stage <= 8; stage++) {
        state.stageStars['${planetId}_$stage'] = 3;
      }
    }

    const screenSizes = [
      Size(320, 568),
      Size(393, 852),
      Size(430, 932),
      Size(640, 360),
    ];
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);

    for (final size in screenSizes) {
      for (final devicePixelRatio in [1.0, 2.0]) {
        tester.view.physicalSize = Size(
          size.width * devicePixelRatio,
          size.height * devicePixelRatio,
        );
        tester.view.devicePixelRatio = devicePixelRatio;

        for (final planet in kPlanets.where((p) => !p.isStandaloneGame)) {
          for (var stage = 1; stage <= 8; stage++) {
            await tester.pumpWidget(
              MaterialApp(
                home: GameplayScreen(planet: planet, stage: stage),
              ),
            );
            final exception = tester.takeException();
            expect(
              exception,
              isNull,
              reason: '${planet.name} stage $stage at '
                  '${size.width}x${size.height} / $devicePixelRatio x',
            );
            await tester.pump(const Duration(milliseconds: 350));
          }
        }
      }
    }
  });
}
