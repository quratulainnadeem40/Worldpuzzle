import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';

void main() {
  testWidgets('all planet stages fit representative Android screen sizes',
      (tester) async {
    const screenSizes = [
      Size(320, 568),
      Size(393, 852),
      Size(430, 932),
      Size(640, 360),
    ];
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in screenSizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;

      for (final planet in kPlanets) {
        for (var stage = 1; stage <= 8; stage++) {
          await tester.pumpWidget(
            MaterialApp(
              home: GameplayScreen(planet: planet, stage: stage),
            ),
          );
          final exception = tester.takeException();
          final details = exception is FlutterError
              ? exception.toStringDeep()
              : exception.toString();
          expect(
            exception,
            isNull,
            reason:
                '${planet.name} stage $stage at ${size.width}x${size.height}: $details',
          );
          await tester.pump(const Duration(milliseconds: 350));
        }
      }
    }
  });
}
