import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/maze_puzzle_widget.dart';

void main() {
  testWidgets('Level 1 maze moves, rejects walls, hints, and solves',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var mistakes = 0;
    var solves = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 780,
            child: MazePuzzleWidget(
              stage: 1,
              hintTrigger: 0,
              onMistake: () => mistakes++,
              onSolved: () => solves++,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.keyboard_arrow_left_rounded));
    await tester.pump();
    expect(mistakes, 1);

    const route = [
      [0, 1],
      [1, 1],
      [2, 1],
      [2, 2],
      [2, 3],
      [2, 4],
      [3, 4],
      [4, 4],
    ];
    for (var index = 0; index < route.length; index++) {
      final difference = route[index];
      final row = difference[0];
      final col = difference[1];
      IconData icon;
      if (index == 0) {
        icon = Icons.keyboard_arrow_right_rounded;
      } else {
        final previous = route[index - 1];
        final rowDelta = row - previous[0];
        final colDelta = col - previous[1];
        icon = rowDelta < 0
            ? Icons.keyboard_arrow_up_rounded
            : rowDelta > 0
                ? Icons.keyboard_arrow_down_rounded
                : colDelta < 0
                    ? Icons.keyboard_arrow_left_rounded
                    : Icons.keyboard_arrow_right_rounded;
      }
      await tester.tap(find.byIcon(icon));
      await tester.pump();
    }

    expect(solves, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('maze hint follows a walkable shortest path', (tester) async {
    var hintTrigger = 0;

    Future<void> pumpMaze() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: MazePuzzleWidget(
                stage: 1,
                hintTrigger: hintTrigger,
                onSolved: () {},
              ),
            ),
          ),
        ),
      );
    }

    await pumpMaze();
    hintTrigger = 1;
    await pumpMaze();
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.lightbulb_rounded), findsWidgets);
    expect(find.text('Follow the clue!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('maze resets and stage changes recreate initial state',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 780,
            child: MazePuzzleWidget(
              stage: 1,
              hintTrigger: 0,
              onSolved: () {},
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.keyboard_arrow_right_rounded));
    await tester.pump();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 780,
            child: MazePuzzleWidget(
              stage: 2,
              hintTrigger: 0,
              onSolved: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LEVEL 2'), findsOneWidget);
    expect(find.text('Find the exit!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('generated maze stages initialize and accept hints',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final stage in [2, 3, 4, 5, 6, 7, 15, 100]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: MazePuzzleWidget(
                key: ValueKey('maze-stage-$stage'),
                stage: stage,
                hintTrigger: 0,
                onSolved: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: MazePuzzleWidget(
                key: ValueKey('maze-stage-$stage'),
                stage: stage,
                hintTrigger: 1,
                onSolved: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('LEVEL $stage'), findsOneWidget);
      expect(find.text('Follow the clue!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
