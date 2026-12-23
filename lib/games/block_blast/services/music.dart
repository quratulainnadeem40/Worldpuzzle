import 'package:audioplayers/audioplayers.dart';

import 'storage.dart';

/// Soft looping background music. Follows the Music setting and pauses when the app is in the background.
class Music {
  static final AudioPlayer _p = AudioPlayer();
  static bool _started = false;
  static bool _appVisible = true;

  static Future<void> start() async {
    _started = true;
    await _apply();
  }

  static Future<void> setAppVisible(bool visible) async {
    _appVisible = visible;
    await _apply();
  }

  /// Call after the Music setting changes.
  static Future<void> refresh() => _apply();

  static Future<void> _apply() async {
    try {
      if (_started && _appVisible && settings.music) {
        if (_p.state == PlayerState.playing) return;
        if (_p.state == PlayerState.paused) {
          await _p.resume();
        } else {
          await _p.setReleaseMode(ReleaseMode.loop);
          await _p.play(AssetSource('block_blast/music/theme.wav'), volume: 0.35);
        }
      } else if (_p.state == PlayerState.playing) {
        await _p.pause();
      }
    } catch (_) {
      // Music is optional; never crash the game because of it.
    }
  }
}
