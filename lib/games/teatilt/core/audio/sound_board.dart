import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

enum Sfx { bump, splash, crash, whistle, horn, coin, smooth, tick, go, win, lose }

/// All game audio goes through here, so muting is one flag and nothing else
/// in the codebase has to know which audio package we use.
class SoundBoard {
  SoundBoard._();

  static final SoundBoard instance = SoundBoard._();

  final AudioCache _cache = AudioCache(prefix: 'assets/teatilt/audio/');
  AudioPlayer? _engine;
  double _engineRate = 1;
  bool enabled = true;

  Future<void> preload() async {
    try {
      await _cache.loadAll([for (final s in Sfx.values) '${s.name}.wav', 'engine.wav']);
    } catch (_) {
      // Missing audio should never stop the game from starting.
    }
  }

  void play(Sfx sfx, {double volume = 1}) {
    if (!enabled) return;
    unawaited(_fireAndForget('${sfx.name}.wav', volume));
  }

  Future<void> _fireAndForget(String file, double volume) async {
    final player = AudioPlayer()..audioCache = _cache;
    try {
      await player.setReleaseMode(ReleaseMode.release);
      await player.play(AssetSource(file), volume: volume);
      await player.onPlayerComplete.first.timeout(const Duration(seconds: 3));
    } catch (_) {
      // Audio focus lost, device busy, etc. A missing sound is not an error.
    } finally {
      await player.dispose();
    }
  }

  Future<void> startEngine() async {
    if (!enabled || _engine != null) return;
    final player = AudioPlayer()..audioCache = _cache;
    _engine = player;
    try {
      await player.setReleaseMode(ReleaseMode.loop);
      await player.play(AssetSource('engine.wav'), volume: 0.25);
    } catch (_) {
      _engine = null;
      await player.dispose();
    }
  }

  /// [load] 0..1 – how hard the engine is working. Pitch follows it.
  void updateEngine(double load) {
    final engine = _engine;
    if (engine == null) return;
    final rate = 0.75 + load.clamp(0.0, 1.0) * 0.85;
    if ((rate - _engineRate).abs() < 0.04) return;
    _engineRate = rate;
    unawaited(engine.setPlaybackRate(rate).catchError((_) {}));
    unawaited(engine.setVolume(0.2 + load * 0.25).catchError((_) {}));
  }

  Future<void> stopEngine() async {
    final engine = _engine;
    _engine = null;
    _engineRate = 1;
    if (engine == null) return;
    try {
      await engine.stop();
    } finally {
      await engine.dispose();
    }
  }
}
