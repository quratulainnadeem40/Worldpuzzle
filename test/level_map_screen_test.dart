import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/model/game_model.dart';

void main() {
  test('all 6 hub slots are standalone trending games', () {
    expect(kPlanets, hasLength(6));
    expect(kPlanets.every((planet) => planet.isStandaloneGame), isTrue);
  });
}
