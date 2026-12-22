import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/service/audio_manager.dart';

void main() {
  test('planet tracks map to the expected assets', () {
    expect(
      AudioManager.trackForPlanet(1),
      'assets/audio/bgm/planet_earth_identity.wav',
    );
    expect(
      AudioManager.trackForPlanet(8),
      'assets/audio/bgm/planet_crystal_identity.wav',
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

  test('deep-focus audio profile uses a softer music rhythm', () {
    expect(AudioManager.deepFocusMusicVolume, lessThan(0.5));
    expect(AudioManager.deepFocusSfxVolume, greaterThan(0.7));
    expect(AudioManager.voiceDuckRatio, lessThan(0.5));
    expect(AudioManager.musicFadeDuration.inMilliseconds, greaterThan(500));
    expect(
        AudioManager.sfxMinimumGap.inMilliseconds, greaterThanOrEqualTo(120));
  });

  test('home and planet screen tracks are routed correctly', () {
    expect(AudioManager.screenTrackFor(home: true), AudioManager.homeTrack);
    expect(AudioManager.screenTrackFor(), AudioManager.homeTrack);
    expect(
      AudioManager.screenTrackFor(planetId: 3),
      AudioManager.trackForPlanet(3),
    );
  });

  test('all gameplay events have named SFX assets', () {
    for (final event in AudioEvent.values) {
      expect(
        AudioManager.sfxForEvent(event),
        isNotNull,
        reason: 'Missing SFX mapping for $event',
      );
    }
  });

  test('all planets and splash have unique voice assets', () {
    expect(
      AudioManager.planetVoiceAssets.values.toSet(),
      hasLength(8),
    );
    for (final voice in AudioManager.planetVoiceAssets.values) {
      expect(voice, startsWith('assets/audio/voice/'));
    }
  });

  test('splash and home use separate premium tracks', () {
    expect(AudioManager.splashTrack, 'assets/audio/bgm/splash_world.wav');
    expect(AudioManager.splashTrack, isNot(AudioManager.homeTrack));
  });
}
