import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/galaxy_number_widget.dart';

void main() {
  test('Galaxy keeps its original opening levels and varies later rules', () {
    final firstLevel = galaxySequenceForStage(1);
    expect(firstLevel.sequence, [2, 4, 6]);
    expect(firstLevel.answer, 8);

    final levels =
        [9, 10, 11, 12, 100, 1000].map(galaxySequenceForStage).toList();
    final patterns = levels.map((level) => level.sequence.join(',')).toSet();
    expect(patterns, hasLength(levels.length));

    for (final level in levels) {
      expect(level.options, hasLength(4));
      expect(level.options.toSet(), hasLength(4));
      expect(level.options, contains(level.answer));
    }
  });

  testWidgets('a high Galaxy level accepts its generated answer',
      (tester) async {
    var solved = false;
    final level = galaxySequenceForStage(100);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GalaxyNumberWidget(
            stage: 100,
            hintTrigger: 0,
            onSolved: () => solved = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('${level.answer}').last);
    expect(solved, isTrue);
    expect(tester.takeException(), isNull);
  });
}
