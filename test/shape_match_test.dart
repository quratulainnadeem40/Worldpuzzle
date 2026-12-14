import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/shape_match.dart';

void main() {
  testWidgets('all eight Mars levels accept matching pieces and solve once',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var solveCount = 0;
    for (var stage = 1; stage <= 8; stage++) {
      final pieceCount = stage <= 4 ? 6 : 8;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: ShapeMatchWidget(
                key: ValueKey(stage),
                stage: stage,
                hintTrigger: 0,
                onSolved: () => solveCount++,
              ),
            ),
          ),
        ),
      );

      expect(find.text('0/$pieceCount'), findsOneWidget);
      for (var piece = 0; piece < pieceCount; piece++) {
        final source = tester.getCenter(
          find.byKey(ValueKey('mars-piece-$piece')),
        );
        final target = tester.getCenter(
          find.byKey(ValueKey('mars-slot-$piece')),
        );
        await tester.dragFrom(source, target - source);
        await tester.pumpAndSettle();
        expect(find.text('${piece + 1}/$pieceCount'), findsOneWidget);
      }

      expect(solveCount, stage);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'wrong Mars pieces stay placed and can be moved to the right slot',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 780,
            child: ShapeMatchWidget(
              stage: 2,
              hintTrigger: 0,
              onSolved: () {},
            ),
          ),
        ),
      ),
    );

    final source = tester.getCenter(find.byKey(const ValueKey('mars-piece-0')));
    final wrongTarget =
        tester.getCenter(find.byKey(const ValueKey('mars-slot-1')));
    await tester.dragFrom(source, wrongTarget - source);
    await tester.pump();
    expect(find.text('0/6'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('mars-board-piece-0')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.error_rounded), findsNWidgets(2));

    final misplacedPiece =
        tester.getCenter(find.byKey(const ValueKey('mars-board-piece-0')));
    final correctTarget =
        tester.getCenter(find.byKey(const ValueKey('mars-slot-0')));
    await tester.dragFrom(misplacedPiece, correctTarget - misplacedPiece);
    await tester.pump();
    expect(find.text('1/6'), findsOneWidget);
    expect(find.byIcon(Icons.error_rounded), findsNothing);

    Widget hintPuzzle(int hintTrigger) => MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: ShapeMatchWidget(
                key: const ValueKey('mars-hint-reset'),
                stage: 2,
                hintTrigger: hintTrigger,
                onSolved: () {},
              ),
            ),
          ),
        );
    await tester.pumpWidget(hintPuzzle(0));
    await tester.pumpWidget(hintPuzzle(1));
    expect(find.byIcon(Icons.lightbulb_rounded), findsWidgets);
    expect(find.text('0/6'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
