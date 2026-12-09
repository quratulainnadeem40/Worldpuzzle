import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/jigsaw_puzzle_widget.dart';

void main() {
  testWidgets('hint highlights a piece without solving the Earth puzzle',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var solveCount = 0;

    Future<void> pumpPuzzle(int hintTrigger) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: JigsawPuzzleWidget(
                stage: 1,
                hintTrigger: hintTrigger,
                onSolved: () => solveCount++,
              ),
            ),
          ),
        ),
      );
    }

    await pumpPuzzle(0);
    expect(find.text('0/4'), findsOneWidget);

    await pumpPuzzle(1);
    expect(find.text('GLOWING SLOT MATCHES THE HINTED PIECE'), findsOneWidget);
    expect(find.text('0/4'), findsOneWidget);
    expect(solveCount, 0);

    for (var piece = 0; piece < 4; piece++) {
      final source = tester.getCenter(
        find.byKey(ValueKey('earth-piece-$piece')),
      );
      final destination = tester.getCenter(
        find.byKey(ValueKey('earth-slot-$piece')),
      );
      await tester.dragFrom(source, destination - source);
      await tester.pumpAndSettle();
    }

    expect(find.text('4/4'), findsOneWidget);
    expect(solveCount, 1);
  });
}
