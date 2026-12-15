# World Puzzle Audio Installer
# Run from the project root. Creates a backup before changing anything.
$ErrorActionPreference = "Stop"

$ProjectRoot = (Get-Location).Path
$MainFile = Join-Path $ProjectRoot "lib\main.dart"
$PubspecFile = Join-Path $ProjectRoot "pubspec.yaml"
$AudioServiceFile = Join-Path $ProjectRoot "lib\service\audio_manager.dart"

if (!(Test-Path $MainFile) -or !(Test-Path $PubspecFile)) {
    throw "Run this script from the World Puzzle project root (the folder containing pubspec.yaml and lib\main.dart)."
}

$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupRoot = Join-Path $ProjectRoot "backup_audio_$stamp"
New-Item -ItemType Directory -Force -Path $BackupRoot | Out-Null
Copy-Item $MainFile (Join-Path $BackupRoot "main.dart")
Copy-Item $PubspecFile (Join-Path $BackupRoot "pubspec.yaml")
if (Test-Path $AudioServiceFile) {
    Copy-Item $AudioServiceFile (Join-Path $BackupRoot "audio_manager.dart")
}
Write-Host "Backup created: $BackupRoot" -ForegroundColor Green

# Create asset folders. The actual licensed audio files must be supplied separately.
$BgmDir = Join-Path $ProjectRoot "assets\audio\bgm"
$SfxDir = Join-Path $ProjectRoot "assets\audio\sfx"
New-Item -ItemType Directory -Force -Path $BgmDir, $SfxDir | Out-Null

# Add dependencies without duplicating existing entries.
$pub = Get-Content $PubspecFile -Raw
if ($pub -notmatch '(?m)^\s*just_audio\s*:') {
    $pub = $pub -replace '(?m)^(\s*shared_preferences:\s*[^\r\n]+)', "`$1`r`n  just_audio: ^0.9.46`r`n  audio_session: ^0.1.25"
}
# Register the more specific asset directories. Keep existing declarations.
if ($pub -notmatch '(?m)^\s*-\s+assets/audio/bgm/') {
    $pub = $pub -replace '(?m)^(\s*-\s+assets/audio/\s*)$', "`$1`r`n    - assets/audio/bgm/`r`n    - assets/audio/sfx/"
}
Set-Content -Path $PubspecFile -Value $pub -Encoding UTF8

$audioManager = @'
import 'dart:async';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Central audio controller. One music player and one SFX player are reused.
class AudioManager with WidgetsBindingObserver {
  AudioManager._();
  static final AudioManager instance = AudioManager._();

  final AudioPlayer _music = AudioPlayer();
  final AudioPlayer _sfx = AudioPlayer();

  bool _initialized = false;
  bool _musicEnabled = true;
  bool _sfxEnabled = true;
  double _musicVolume = 0.55;
  double _sfxVolume = 0.85;
  String? _currentTrack;
  bool _wasPlayingBeforeInterruption = false;

  bool get musicEnabled => _musicEnabled;
  bool get sfxEnabled => _sfxEnabled;
  double get musicVolume => _musicVolume;
  double get sfxVolume => _sfxVolume;
  String? get currentTrack => _currentTrack;

  static const Map<int, String> planetTracks = {
    1: 'assets/audio/bgm/planet_earth.mp3',
    2: 'assets/audio/bgm/planet_mars.mp3',
    3: 'assets/audio/bgm/planet_ice.mp3',
    4: 'assets/audio/bgm/planet_desert.mp3',
    5: 'assets/audio/bgm/planet_magic.mp3',
    6: 'assets/audio/bgm/planet_jungle.mp3',
    7: 'assets/audio/bgm/planet_galaxy.mp3',
    8: 'assets/audio/bgm/planet_crystal.mp3',
  };

  Future<void> initialize() async {
    if (_initialized) return;
    WidgetsBinding.instance.addObserver(this);

    final prefs = await SharedPreferences.getInstance();
    _musicEnabled = prefs.getBool('musicEnabled') ?? true;
    _sfxEnabled = prefs.getBool('soundEnabled') ?? true;
    _musicVolume = prefs.getDouble('musicVolume') ?? 0.55;
    _sfxVolume = prefs.getDouble('sfxVolume') ?? 0.85;

    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (e) {
      debugPrint('Audio session setup skipped: $e');
    }

    await _music.setLoopMode(LoopMode.one);
    await _music.setVolume(_musicVolume);
    await _sfx.setVolume(_sfxVolume);
    _initialized = true;
  }

  Future<void> playHomeMusic() =>
      playMusic('assets/audio/bgm/home_menu.mp3');

  Future<void> playPlanetMusic(int planetId) {
    final asset = planetTracks[planetId];
    if (asset == null) return playHomeMusic();
    return playMusic(asset);
  }

  Future<void> playMusic(String asset, {Duration fade = const Duration(milliseconds: 900)}) async {
    await initialize();
    if (!_musicEnabled || asset == _currentTrack) return;
    final oldTrack = _currentTrack;
    try {
      if (_music.playing) {
        await _fadeMusicTo(0, fade);
        await _music.stop();
      }
      _currentTrack = asset;
      await _music.setAsset(asset);
      await _music.setLoopMode(LoopMode.one);
      await _music.setVolume(0);
      await _music.play();
      await _fadeMusicTo(_musicVolume, fade);
    } catch (e) {
      _currentTrack = null;
      debugPrint('Background music unavailable ($asset): $e');
      // Missing audio assets must never prevent the game from launching.
    }
  }

  Future<void> stopMusic({Duration fade = const Duration(milliseconds: 500)}) async {
    if (!_initialized || !_music.playing) return;
    await _fadeMusicTo(0, fade);
    await _music.stop();
    _currentTrack = null;
  }

  Future<void> _fadeMusicTo(double target, Duration duration) async {
    const steps = 12;
    final start = _music.volume;
    final delay = Duration(milliseconds: (duration.inMilliseconds / steps).round());
    for (var i = 1; i <= steps; i++) {
      if (!_music.playing && target > 0) break;
      await _music.setVolume(start + (target - start) * i / steps);
      await Future<void>.delayed(delay);
    }
  }

  Future<void> playSfx(String filename) async {
    await initialize();
    if (!_sfxEnabled) return;
    final asset = 'assets/audio/sfx/$filename';
    try {
      await _sfx.stop();
      await _sfx.setAsset(asset);
      await _sfx.setVolume(_sfxVolume);
      await _sfx.play();
    } catch (e) {
      debugPrint('Sound effect unavailable ($asset): $e');
    }
  }

  Future<void> setMusicEnabled(bool enabled) async {
    _musicEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('musicEnabled', enabled);
    if (!enabled) {
      await stopMusic();
    } else if (_currentTrack != null) {
      final track = _currentTrack!;
      _currentTrack = null;
      await playMusic(track);
    }
  }

  Future<void> setSfxEnabled(bool enabled) async {
    _sfxEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('soundEnabled', enabled);
    if (!enabled) await _sfx.stop();
  }

  Future<void> setMusicVolume(double value) async {
    _musicVolume = value.clamp(0.0, 1.0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('musicVolume', _musicVolume);
    if (_musicEnabled && _music.playing) {
      await _music.setVolume(_musicVolume);
    }
  }

  Future<void> setSfxVolume(double value) async {
    _sfxVolume = value.clamp(0.0, 1.0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('sfxVolume', _sfxVolume);
    await _sfx.setVolume(_sfxVolume);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _wasPlayingBeforeInterruption = _music.playing;
      _music.pause();
    } else if (state == AppLifecycleState.resumed && _wasPlayingBeforeInterruption && _musicEnabled) {
      _music.play();
      _wasPlayingBeforeInterruption = false;
    }
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _music.dispose();
    await _sfx.dispose();
    _initialized = false;
  }
}
'@

New-Item -ItemType Directory -Force -Path (Split-Path $AudioServiceFile) | Out-Null
Set-Content -Path $AudioServiceFile -Value $audioManager -Encoding UTF8

# Safely add initialization and home music startup to main.dart.
$main = Get-Content $MainFile -Raw
if ($main -notmatch "service/audio_manager.dart") {
    $main = $main -replace "(?m)^import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';`r`nimport 'package:world_puzzle/service/audio_manager.dart';"
}
if ($main -notmatch "AudioManager\.instance\.initialize") {
    $main = $main -replace "(?m)^\s*runApp\(const WorldPuzzleApp\(\)\);", "  await AudioManager.instance.initialize();`r`n  unawaited(AudioManager.instance.playHomeMusic());`r`n  runApp(const WorldPuzzleApp());"
    if ($main -notmatch "dart:async") {
        $main = $main -replace "(?m)^import 'package:flutter/material.dart';", "import 'dart:async';`r`nimport 'package:flutter/material.dart';"
    }
}
Set-Content -Path $MainFile -Value $main -Encoding UTF8

# Create an asset manifest so exact filenames are documented.
$manifest = @'
BACKGROUND MUSIC (MP3):
assets/audio/bgm/home_menu.mp3
assets/audio/bgm/planet_earth.mp3
assets/audio/bgm/planet_mars.mp3
assets/audio/bgm/planet_ice.mp3
assets/audio/bgm/planet_desert.mp3
assets/audio/bgm/planet_magic.mp3
assets/audio/bgm/planet_jungle.mp3
assets/audio/bgm/planet_galaxy.mp3
assets/audio/bgm/planet_crystal.mp3

SOUND EFFECTS (WAV):
assets/audio/sfx/ui_click.wav
assets/audio/sfx/ui_navigation.wav
assets/audio/sfx/planet_select.wav
assets/audio/sfx/level_select.wav
assets/audio/sfx/puzzle_pickup.wav
assets/audio/sfx/puzzle_place.wav
assets/audio/sfx/answer_correct.wav
assets/audio/sfx/answer_wrong.wav
assets/audio/sfx/puzzle_complete.wav
assets/audio/sfx/level_unlock.wav
assets/audio/sfx/star_reward.wav
assets/audio/sfx/coin_collect.wav
assets/audio/sfx/gem_collect.wav
assets/audio/sfx/hint_use.wav
assets/audio/sfx/achievement_unlock.wav
assets/audio/sfx/reward_claim.wav
assets/audio/sfx/shop_purchase.wav
assets/audio/sfx/daily_bonus.wav
assets/audio/sfx/game_victory.wav
'@
Set-Content -Path (Join-Path $ProjectRoot "AUDIO_ASSET_MANIFEST.txt") -Value $manifest -Encoding UTF8

Write-Host "`nAudio foundation installed." -ForegroundColor Green
Write-Host "Backup: $BackupRoot"
Write-Host "Created: lib/service/audio_manager.dart"
Write-Host "Updated: main.dart and pubspec.yaml"
Write-Host "Created audio folders and AUDIO_ASSET_MANIFEST.txt"
Write-Host "`nIMPORTANT: This installs the audio foundation and starts home music when its asset exists."
Write-Host "Planet switching and individual SFX event hookups still require integration into the corresponding navigation/gameplay callbacks."
Write-Host "`nRunning flutter pub get..."
flutter pub get
if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed. Restore from $BackupRoot if needed." }

Write-Host "`nRunning flutter analyze..."
flutter analyze
if ($LASTEXITCODE -ne 0) {
    Write-Warning "flutter analyze reported issues. Review output; your backup is at $BackupRoot."
} else {
    Write-Host "flutter analyze completed without reported issues." -ForegroundColor Green
}
