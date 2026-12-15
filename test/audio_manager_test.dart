import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/service/audio_manager.dart';

void main() {
  test('planet tracks map to the expected assets', () {
    expect(
      AudioManager.trackForPlanet(1),
      'assets/audio/bgm/planet_earth.wav',
    );
    expect(
      AudioManager.trackForPlanet(8),
      'assets/audio/bgm/planet_crystal.wav',
    );
  });

  test('invalid planet IDs fall back to home music', () {
    expect(AudioManager.trackForPlanet(0), AudioManager.homeTrack);
    expect(AudioManager.trackForPlanet(9), AudioManager.homeTrack);
  });

  test('all supported planet tracks are unique', () {
    final tracks = [
      for (var planetId = 1; planetId <= 8; planetId++)
        AudioManager.trackForPlanet(planetId),
    ];

    expect(tracks.toSet(), hasLength(8));
  });
}
