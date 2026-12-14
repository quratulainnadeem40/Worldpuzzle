import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/earth_image_catalog.dart';
import 'package:world_puzzle/puzzle/jigsaw_puzzle_widget.dart';

void main() {
  test('Earth image catalog keeps stable per-level fallback identities', () {
    final levelNine = EarthImageCatalog.forLevel(9);
    final levelTen = EarthImageCatalog.forLevel(10);

    expect(levelNine.levelId, 9);
    expect(levelTen.levelId, 10);
    expect(levelNine.id, isNot(levelTen.id));
    expect(levelNine.assetPath, isNull);
  });

  test('piece order is a shuffled permutation for every Earth level size', () {
    const pieceCounts = [4, 6, 9, 12, 16, 20, 25, 30];

    for (final pieceCount in pieceCounts) {
      final order = createEarthPieceOrder(
        pieceCount,
        random: math.Random(pieceCount),
      );
      expect(
        order,
        unorderedEquals(List<int>.generate(pieceCount, (i) => i)),
      );
      expect(order, isNot(List<int>.generate(pieceCount, (i) => i)));
    }
  });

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

  testWidgets('generates Earth jigsaw levels beyond the original eight',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const pieceCounts = {9: 36, 15: 81, 20: 81};
    for (final stage in [9, 15, 20]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: JigsawPuzzleWidget(
                stage: stage,
                hintTrigger: 0,
                onSolved: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('EARTH • LEVEL $stage: Nature Discovery $stage'),
          findsOneWidget);
      expect(find.text('0/${pieceCounts[stage]}'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('incorrect Earth pieces stay placed and can be corrected',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 780,
            child: JigsawPuzzleWidget(
              stage: 1,
              hintTrigger: 0,
              onSolved: () {},
            ),
          ),
        ),
      ),
    );

    final pieceId = List<int>.generate(4, (index) => index).firstWhere(
      (index) =>
          find.byKey(ValueKey('earth-piece-$index')).evaluate().isNotEmpty,
    );
    final piece = find.byKey(ValueKey('earth-piece-$pieceId'));
    final wrongSlot = find.byKey(ValueKey('earth-slot-${(pieceId + 1) % 4}'));
    final pieceStart = tester.getCenter(piece);
    final wrongTarget = tester.getCenter(wrongSlot);
    final firstDrag = await tester.startGesture(pieceStart);
    await tester.pump(const Duration(milliseconds: 300));
    await firstDrag.moveTo(wrongTarget);
    await tester.pump();
    await firstDrag.up();
    await tester.pumpAndSettle();

    expect(find.text('1/4'), findsOneWidget);
    expect(
      find.byKey(ValueKey('earth-board-piece-$pieceId')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.error_rounded), findsOneWidget);

    final boardPiece = find.byKey(ValueKey('earth-board-piece-$pieceId'));
    final boardStart = tester.getCenter(boardPiece);
    final correctTarget =
        tester.getCenter(find.byKey(ValueKey('earth-slot-$pieceId')));
    final secondDrag = await tester.startGesture(boardStart);
    await tester.pump(const Duration(milliseconds: 300));
    await secondDrag.moveTo(correctTarget);
    await tester.pump();
    await secondDrag.up();
    await tester.pumpAndSettle();

    expect(find.text('1/4'), findsOneWidget);
    expect(find.byIcon(Icons.error_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hint places the next piece and the remaining pieces still solve',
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
    expect(find.text('1/4'), findsOneWidget);
    expect(solveCount, 0);

    for (var placedCount = 2; placedCount <= 4; placedCount++) {
      await pumpPuzzle(placedCount);
      await tester.pumpAndSettle();
      expect(find.text('$placedCount/4'), findsOneWidget);
      expect(solveCount, placedCount == 4 ? 1 : 0);
    }

    expect(find.text('4/4'), findsOneWidget);
    expect(
        find.byKey(const ValueKey('earth-complete-picture')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('earth-picture-piece-tray')), findsNothing);
    expect(find.text('PICTURE RESTORED'), findsOneWidget);
  });
}
