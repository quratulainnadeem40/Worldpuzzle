import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide audio service. It owns exactly one music player and one SFX player.
class AudioManager with WidgetsBindingObserver {
  AudioManager._();

  static final AudioManager instance = AudioManager._();

  final AudioPlayer _music = AudioPlayer();
  final AudioPlayer _sfx = AudioPlayer();

  bool _initialized = false;
  Future<void>? _initializing;
  Future<void> _musicQueue = Future<void>.value();
  Future<void> _sfxQueue = Future<void>.value();
  StreamSubscription<dynamic>? _interruptionSubscription;

  bool _musicEnabled = true;
  bool _sfxEnabled = true;
  double _musicVolume = 0.55;
  double _sfxVolume = 0.85;
  String? _currentTrack;
  String? _desiredTrack;
  bool _isForeground = true;
  bool _wasPlayingBeforeBackground = false;
  bool _wasPlayingBeforeInterruption = false;

  bool get musicEnabled => _musicEnabled;
  bool get sfxEnabled => _sfxEnabled;
  double get musicVolume => _musicVolume;
  double get sfxVolume => _sfxVolume;
  String? get currentTrack => _currentTrack;

  static const String homeTrack = 'assets/audio/bgm/home_menu.wav';

  static const Map<int, String> planetTracks = {
    1: 'assets/audio/bgm/planet_earth.wav',
    2: 'assets/audio/bgm/planet_mars.wav',
    3: 'assets/audio/bgm/planet_ice.wav',
    4: 'assets/audio/bgm/planet_desert.wav',
    5: 'assets/audio/bgm/planet_magic.wav',
    6: 'assets/audio/bgm/planet_jungle.wav',
    7: 'assets/audio/bgm/planet_galaxy.wav',
    8: 'assets/audio/bgm/planet_crystal.wav',
  };

  static String trackForPlanet(int planetId) =>
      planetTracks[planetId] ?? homeTrack;

  Future<void> initialize() {
    if (_initialized) return Future<void>.value();
    return _initializing ??= _initializeOnce();
  }

  Future<void> _initializeOnce() async {
    WidgetsBinding.instance.addObserver(this);

    try {
      final prefs = await SharedPreferences.getInstance();
      _musicEnabled = prefs.getBool('musicEnabled') ?? true;
      _sfxEnabled = prefs.getBool('soundEnabled') ?? true;
      _musicVolume =
          (prefs.getDouble('musicVolume') ?? 0.55).clamp(0.0, 1.0).toDouble();
      _sfxVolume =
          (prefs.getDouble('sfxVolume') ?? 0.85).clamp(0.0, 1.0).toDouble();

      try {
        final session = await AudioSession.instance;
        await session.configure(const AudioSessionConfiguration.music());
        _interruptionSubscription =
            session.interruptionEventStream.listen((event) {
          if (event.begin) {
            _wasPlayingBeforeInterruption = _music.playing;
            _music.pause();
            _sfx.pause();
          } else if (_wasPlayingBeforeInterruption &&
              _musicEnabled &&
              _isForeground &&
              _desiredTrack != null) {
            _wasPlayingBeforeInterruption = false;
            unawaited(playMusic(_desiredTrack!));
          }
        });
      } catch (error) {
        debugPrint('Audio session configuration skipped: $error');
      }

      await _music.setLoopMode(LoopMode.one);
      await _music.setVolume(_musicVolume);
      await _sfx.setVolume(_sfxVolume);
      _initialized = true;
    } catch (error) {
      _initializing = null;
      debugPrint('Audio initialization skipped: $error');
      rethrow;
    }
  }

  Future<void> playHomeMusic() => playMusic(homeTrack);

  Future<void> playPlanetMusic(int planetId) {
    return playMusic(trackForPlanet(planetId));
  }

  /// Remembers the requested track even while music is disabled/backgrounded.
  /// Music operations are serialized so rapid planet changes cannot race.
  Future<void> playMusic(
    String asset, {
    Duration fade = const Duration(milliseconds: 900),
  }) async {
    await initialize();
    _desiredTrack = asset;
    if (!_musicEnabled || !_isForeground) return;

    final operation = _musicQueue.then((_) async {
      if (!_musicEnabled || !_isForeground || _desiredTrack != asset) return;

      if (_currentTrack == asset) {
        if (_music.playing) return;
        if (_music.audioSource != null) {
          unawaited(
            _music.play().catchError((Object error) {
              debugPrint('Background music resume failed ($asset): $error');
            }),
          );
          return;
        }
      }

      if (_music.playing) {
        await _fadeMusicTo(0, fade);
        await _music.stop();
      }

      if (!_musicEnabled || !_isForeground || _desiredTrack != asset) {
        _currentTrack = null;
        return;
      }

      try {
        await _music.setAsset(asset);
        await _music.setLoopMode(LoopMode.one);
        await _music.setVolume(0);
        _currentTrack = asset;

        unawaited(
          _music.play().catchError((Object error) {
            debugPrint('Background music playback failed ($asset): $error');
          }),
        );
        await _fadeMusicTo(_musicVolume, fade, followMusicVolume: true);
      } catch (error) {
        _currentTrack = null;
        debugPrint('Background music unavailable ($asset): $error');
      }
    });

    _musicQueue = operation.catchError((Object error) {
      debugPrint('Music transition failed: $error');
    });
    await operation;
  }

  Future<void> stopMusic({
    Duration fade = const Duration(milliseconds: 500),
    bool clearRequestedTrack = true,
  }) async {
    if (clearRequestedTrack) _desiredTrack = null;
    if (!_initialized) return;

    final operation = _musicQueue.then((_) async {
      if (_music.playing) {
        await _fadeMusicTo(0, fade);
        await _music.stop();
      }
      _currentTrack = null;
    });
    _musicQueue = operation.catchError((Object error) {
      debugPrint('Stopping music failed: $error');
    });
    await operation;
  }

  Future<void> _fadeMusicTo(
    double target,
    Duration duration, {
    bool followMusicVolume = false,
  }) async {
    const steps = 12;
    final start = _music.volume;
    final delay = Duration(
      milliseconds: (duration.inMilliseconds / steps).round(),
    );

    for (var step = 1; step <= steps; step++) {
      if (!_music.playing && target > 0) break;
      final currentTarget = followMusicVolume ? _musicVolume : target;
      await _music.setVolume(
        start + (currentTarget - start) * step / steps,
      );
      if (step < steps && delay > Duration.zero) {
        await Future<void>.delayed(delay);
      }
    }
  }

  /// Queues SFX clips on the single reusable player without blocking UI callbacks.
  Future<void> playSfx(String filename) async {
    try {
      await initialize();
    } catch (error) {
      debugPrint('Sound effect initialization failed ($filename): $error');
      return;
    }
    if (!_sfxEnabled || filename.isEmpty) return;

    final asset = 'assets/audio/sfx/$filename';
    final operation = _sfxQueue.then((_) async {
      if (!_sfxEnabled) return;
      try {
        await _sfx.stop();
        await _sfx.setAsset(asset);
        await _sfx.setVolume(_sfxVolume);
        await _sfx.play();
      } catch (error) {
        // Missing optional audio assets must never stop gameplay.
        debugPrint('Sound effect unavailable ($asset): $error');
      }
    });

    _sfxQueue = operation.catchError((Object error) {
      debugPrint('Sound effect queue failed: $error');
    });
    await operation;
  }

  Future<void> setMusicEnabled(bool enabled) async {
    await initialize();
    _musicEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('musicEnabled', enabled);

    if (!enabled) {
      await _music.pause();
      await stopMusic(clearRequestedTrack: false);
    } else {
      final track = _desiredTrack;
      if (track != null) await playMusic(track);
    }
  }

  Future<void> setSfxEnabled(bool enabled) async {
    await initialize();
    _sfxEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('soundEnabled', enabled);
    if (!enabled) await _sfx.stop();
  }

  Future<void> setMusicVolume(double value) async {
    await initialize();
    _musicVolume = value.clamp(0.0, 1.0).toDouble();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('musicVolume', _musicVolume);
    if (_musicEnabled && _music.playing) {
      await _music.setVolume(_musicVolume);
    }
  }

  Future<void> setSfxVolume(double value) async {
    await initialize();
    _sfxVolume = value.clamp(0.0, 1.0).toDouble();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('sfxVolume', _sfxVolume);
    await _sfx.setVolume(_sfxVolume);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _isForeground = false;
      _wasPlayingBeforeBackground = _music.playing;
      _music.pause();
      _sfx.pause();
    } else if (state == AppLifecycleState.resumed) {
      _isForeground = true;
      if (_musicEnabled && _desiredTrack != null) {
        final track = _desiredTrack!;
        unawaited(playMusic(track));
      } else if (!_wasPlayingBeforeBackground) {
        _music.pause();
      }
      _wasPlayingBeforeBackground = false;
    }
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _interruptionSubscription?.cancel();
    await _music.dispose();
    await _sfx.dispose();
    _initialized = false;
    _initializing = null;
  }
}
