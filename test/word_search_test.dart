import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/games/word_search/levels.dart';
import 'package:world_puzzle/games/word_search/word_search_entry.dart';
import 'package:world_puzzle/games/word_search/word_search_screen.dart';

void main() {
  test('Word Search levels 1..25 place every word accurately inside grid', () {
    for (var n = 1; n <= 25; n++) {
      final level = WordSearchLevels.forNumber(n);
      expect(level.grid.length, level.size);
      for (final row in level.grid) {
        expect(row.length, level.size);
        for (final ch in row) {
          expect(ch.length, 1);
          expect(ch.codeUnitAt(0), inInclusiveRange(65, 90));
        }
      }
      expect(level.placements, isNotEmpty);
      for (final p in level.placements) {
        final cells = p.cells;
        expect(cells.length, p.word.length);
        final spelled = [
          for (final pt in cells) level.grid[pt.x][pt.y],
        ].join();
        expect(spelled, p.word, reason: 'Level $n placement for ${p.word}');
      }
    }
  });

  testWidgets('WordSearchScreen fits phones/tablets, supports Hint, and solves by swiping',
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
          key: ValueKey('ws_e_$size'),
          home: const WordSearchEntryScreen(initialLevelNumber: 1),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(WordSearchScreen), findsOneWidget);
      expect(find.text('Morning Cafe'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    // Two-step Hint: Free first tap highlights start letter, second tap costs 25 coins.
    await tester.tap(find.text('Hint (Free)'));
    await tester.pump();
    expect(find.text('Hint (25)'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Swipe every placed word on Level 1 to finish the puzzle.
    final level1 = WordSearchLevels.forNumber(1);
    final boardFinder = find.byKey(const ValueKey('ws-board'));
    final rect = tester.getRect(boardFinder);
    const pad = 10.0;
    final cellSize = (rect.width - pad * 2) / level1.size;

    Offset centerOf(Point<int> pt) => Offset(
          rect.left + pad + (pt.y + 0.5) * cellSize,
          rect.top + pad + (pt.x + 0.5) * cellSize,
        );

    for (final placement in level1.placements) {
      final start = centerOf(placement.start);
      final end = centerOf(placement.end);
      await tester.dragFrom(start, end - start);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
    }

    expect(find.text('Morning Cafe Complete'), findsOneWidget);
    expect(find.text('Next Puzzle'), findsOneWidget);
    expect(find.text('Replay'), findsOneWidget);
    expect(find.text('Levels'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
