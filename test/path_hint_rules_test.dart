import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/path_hint_rules.dart';

void main() {
  test('an empty or matching path hints the next solution cell', () {
    const solution = [7, 15, 23, 31, 39, 47, 55, 63];

    expect(PathHintRules.nextCell(solution, []), 15);
    expect(PathHintRules.nextCell(solution, [7, 15, 23]), 31);
    expect(PathHintRules.nextCell([7], []), isNull);
  });

  test('a diverged path hints a legal backtrack instead of a disconnected step',
      () {
    const solution = [7, 15, 23, 31, 39, 47, 55, 63];
    const activePath = [7, 15, 23, 31, 39, 47, 46];

    expect(PathHintRules.nextCell(solution, activePath), 47);
    expect(PathHintRules.nextCell([24, 18, 12, 6], [24, 25]), 24);
  });

  test('the hint route can be followed from the matching endpoint', () {
    const solution = [7, 15, 23, 31, 39, 47, 55, 63];

    expect(PathHintRules.nextCell(solution.reversed.toList(), [63, 55]), 47);
    expect(PathHintRules.nextCell(solution, solution), isNull);
  });
}
