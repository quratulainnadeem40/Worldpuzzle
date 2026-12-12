import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/jigsaw_puzzle_widget.dart';

void main() {
  testWidgets('renders the distinct artwork title for all Earth levels',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const levelTitles = [
      'Panda',
      'Rabbit',
      'Butterfly',
      'Lion',
      'Elephant',
      'Parrot',
      'Forest Friends',
      'Nature Adventure',
    ];

    for (var index = 0; index < levelTitles.length; index++) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: JigsawPuzzleWidget(
                stage: index + 1,
                hintTrigger: 0,
                onSolved: () {},
              ),
            ),
          ),
        ),
      );
      expect(
        find.text('EARTH • LEVEL ${index + 1}: ${levelTitles[index]}'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });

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

    var placedCount = 0;
    for (final piece in [3, 0, 1, 2]) {
      final pieceFinder = find.byKey(ValueKey('earth-piece-$piece'));
      for (var attempt = 0;
          attempt < 5 && pieceFinder.evaluate().isEmpty;
          attempt++) {
        await tester.drag(
          find.byKey(const ValueKey('earth-picture-piece-tray')),
          const Offset(0, -100),
        );
        await tester.pumpAndSettle();
      }
      expect(pieceFinder, findsOneWidget);
      await tester.ensureVisible(pieceFinder);
      await tester.pumpAndSettle();
      final source = tester.getCenter(
        pieceFinder,
      );
      final destination = tester.getCenter(
        find.byKey(ValueKey('earth-slot-$piece')),
      );
      await _longPressDragFrom(tester, source, destination);
      await tester.pumpAndSettle();
      placedCount++;
      expect(find.text('$placedCount/4'), findsOneWidget);
    }

    expect(find.text('4/4'), findsOneWidget);
    expect(solveCount, 1);
  });
}

Future<void> _longPressDragFrom(
  WidgetTester tester,
  Offset source,
  Offset target,
) async {
  final gesture = await tester.startGesture(source);
  await tester.pump(const Duration(milliseconds: 300));
  await gesture.moveTo(target);
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}
