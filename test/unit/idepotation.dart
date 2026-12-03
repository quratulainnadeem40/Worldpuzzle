import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/core/errors/puzzle_contracts.dart';

void main() {
  test('PuzzleResult holds expected values', () {
    const res = PuzzleResult(
      completed: true,
      moves: 3,
      elapsed: Duration(seconds: 5),
      stars: 3,
      xp: 50,
    );
    expect(res.completed, isTrue);
    expect(res.stars, 3);
  });
}