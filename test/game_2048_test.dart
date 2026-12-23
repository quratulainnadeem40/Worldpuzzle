import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/games/game_2048/game_2048_entry.dart';
import 'package:world_puzzle/games/game_2048/game_2048_home_screen.dart';
import 'package:world_puzzle/games/game_2048/game_2048_screen.dart';
import 'package:world_puzzle/games/game_2048/levels.dart';
import 'package:world_puzzle/games/game_2048/models.dart';

void main() {
  test('2048 engine obeys single-merge rule per turn and detects deadlock', () {
    const rowMergeBoard = Board2048State(
      gridSize: 4,
      score: 0,
      moves: 0,
      nextTileId: 5,
      tiles: [
        Tile2048(id: 1, value: 2, row: 0, col: 0),
        Tile2048(id: 2, value: 2, row: 0, col: 1),
        Tile2048(id: 3, value: 2, row: 0, col: 2),
        Tile2048(id: 4, value: 2, row: 0, col: 3),
      ],
    );

    final (afterLeft, moved, gained) = Game2048Engine.slide(
      rowMergeBoard,
      SwipeDir.left,
      rng: Random(1),
    );
    expect(moved, isTrue);
    expect(gained, 8);
    expect(afterLeft.score, 8);
    expect(afterLeft.moves, 1);
    final row0 = afterLeft.tiles.where((t) => t.row == 0).toList()
      ..sort((a, b) => a.col.compareTo(b.col));
    expect(row0[0].value, 4);
    expect(row0[1].value, 4);
    // Surviving merged tile retains a moving tile ID so AnimatedPositioned glides smoothly.
    expect([1, 2, 3, 4], contains(row0[0].id));
    expect([1, 2, 3, 4], contains(row0[1].id));

    // Deadlocked 3x3 board with no adjacent equal tiles.
    const locked = Board2048State(
      gridSize: 3,
      score: 100,
      moves: 10,
      nextTileId: 10,
      tiles: [
        Tile2048(id: 1, value: 2, row: 0, col: 0),
        Tile2048(id: 2, value: 4, row: 0, col: 1),
        Tile2048(id: 3, value: 8, row: 0, col: 2),
        Tile2048(id: 4, value: 16, row: 1, col: 0),
        Tile2048(id: 5, value: 32, row: 1, col: 1),
        Tile2048(id: 6, value: 64, row: 1, col: 2),
        Tile2048(id: 7, value: 128, row: 2, col: 0),
        Tile2048(id: 8, value: 256, row: 2, col: 1),
        Tile2048(id: 9, value: 512, row: 2, col: 2),
      ],
    );
    expect(locked.canMove, isFalse);
  });

  test('2048 curated levels & board sizes are cleanly structured', () {
    expect(Levels2048.curatedLevels, hasLength(12));
    expect(
      Levels2048.freePlaySizes.map((e) => e.gridSize).toList(),
      [3, 4, 5, 6, 8],
    );
    for (var i = 1; i <= 16; i++) {
      final cfg = Levels2048.forNumber(i);
      expect(cfg.gridSize, inInclusiveRange(3, 8));
      expect(cfg.targetTile, greaterThanOrEqualTo(128));
    }
  });

  testWidgets('Game2048Screen fits viewports, supports swipe, Undo & Modes sheet',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in const [
      Size(360, 760),
      Size(430, 932),
      Size(1024, 768),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey('g2048_$size'),
          home: const Game2048EntryScreen(initialLevelNumber: 1),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(Game2048Screen), findsOneWidget);
      expect(find.text('First Merge'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    // Perform a quick mobile-style flick on the board and a return swipe so >=1 move succeeds deterministically.
    await tester.fling(
      find.byKey(const ValueKey('g2048-board')),
      const Offset(-36, 0),
      900,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.drag(
      find.byKey(const ValueKey('g2048-board')),
      const Offset(90, 0),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('Undo ('), findsOneWidget);

    await tester.tap(find.text('Modes'));
    await tester.pumpAndSettle();
    expect(find.text('Levels & Board Sizes'), findsOneWidget);
    expect(find.text('Target Levels'), findsOneWidget);
    expect(find.text('Board Sizes'), findsOneWidget);

    await tester.tap(find.text('Board Sizes'));
    await tester.pumpAndSettle();
    expect(find.text('4×4 Classic'), findsWidgets);
    await tester.tap(find.text('4×4 Classic').last);
    await tester.pumpAndSettle();
    expect(find.text('Classic Free Play'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Game2048HomeScreen shows 4x4/5x5/6x6/8x8 previews and launches Play',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in const [
      Size(320, 568),
      Size(393, 852),
      Size(640, 360),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey('home2048_$size'),
          home: const Game2048EntryScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byType(Game2048HomeScreen), findsOneWidget);
      expect(find.text('4x4'), findsOneWidget);
      expect(find.text('5x5'), findsOneWidget);
      expect(find.text('6x6'), findsOneWidget);
      expect(find.text('8x8'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'At $size');
    }

    // Select 5x5 and tap Play button.
    await tester.tap(find.text('5x5'));
    await tester.pump(const Duration(milliseconds: 220));
    await tester.tap(find.byKey(const ValueKey('g2048-home-play')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(Game2048Screen), findsOneWidget);
    expect(find.text('Big Free Play'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
