import '../data/cities.dart';
import 'level_layout.dart';
import 'teatilt_game.dart';

/// Ustad ji riding along. The first time something new shows up on the road
/// he slows time down and says what to do about it. Each tip is shown once
/// per player, so later rides stay uninterrupted.
class Coach {
  Coach(this.game, Set<String> alreadySeen) : _seen = {...alreadySeen};

  final TeaTiltGame game;
  final Set<String> _seen;

  /// Tips shown during this ride; saved to the profile when it ends.
  final newlySeen = <String>{};

  String? tip;
  double _tipTime = 0;
  double _cooldown = 4;
  int _shown = 0;

  /// At most this many tips in one ride, so the coach never nags.
  static const _maxPerRide = 2;

  static const _tipSeconds = 2.8;

  /// Real seconds of slow motion when a tip appears.
  static const _slowSeconds = 1.8;

  bool get showing => tip != null;

  /// 1 normally, lower while a fresh tip is on screen.
  double get timeScale {
    if (tip == null || _tipTime > _slowSeconds) return 1;
    return 0.3 + 0.7 * (_tipTime / _slowSeconds) * (_tipTime / _slowSeconds);
  }

  void _say(String id, String text) {
    if (_seen.contains(id) || tip != null || _cooldown > 0 || _shown >= _maxPerRide) return;
    _shown++;
    _seen.add(id);
    newlySeen.add(id);
    tip = text;
    _tipTime = 0;
  }

  /// Called with real (unscaled) time.
  void update(double dt) {
    if (tip != null) {
      _tipTime += dt;
      if (_tipTime > _tipSeconds) {
        tip = null;
        _cooldown = 18;
      }
      return;
    }
    _cooldown -= dt;
    if (_cooldown > 0) return;

    final level = game.level;
    final x = game.x;
    bool within(double at, double metres) => at > x && at - x < metres;

    if (game.elapsed < 4) {
      switch (level.weather) {
        case Weather.rainy:
          _say('w_rain', 'Rain! Brakes grip less on a wet road. Start slowing down earlier.');
        case Weather.night:
          _say('w_night', 'Night time. You only see what your headlight shows, so keep it slower.');
        case Weather.windy:
          _say('w_wind', 'Strong wind. Gusts push the chai around even on a straight road.');
        case Weather.foggy:
          _say('w_fog', 'Fog. Things appear late, so ride at a speed you can stop from.');
        case Weather.sunny:
          break;
      }
    }

    for (final p in game.layout.pickups) {
      final ahead = p.x - x;
      if (p.taken || ahead < 0 || ahead > 40) continue;
      switch (p.kind) {
        case PickupKind.coin:
          _say('coins', 'Grab the coins on the road. They add to your pay.');
        case PickupKind.magnet:
          _say('magnet', 'Magnet ahead: it pulls nearby coins to you for a few seconds.');
        case PickupKind.bolt:
          _say('bolt', 'Lightning ahead: ride through it for a huge burst of speed.');
      }
      break;
    }

    for (final f in game.layout.features) {
      if (f.hit) continue;
      switch (f.kind) {
        case FeatureKind.breaker when within(f.x, 55):
          _say('breaker', 'Speed breaker ahead! Slow down before it, or the chai jumps out of the cups.');
        case FeatureKind.pothole when within(f.x, 55):
          _say('pothole', 'Pothole! Potholes sit in one lane. Steer around them instead of braking hard.');
        case FeatureKind.mud when within(f.x, 55):
          _say('mud', 'Mud in that lane. It slows the bike and shakes the tray. Change lanes if you can.');
        case FeatureKind.works when within(f.x, 70):
          _say('works', 'Construction! One lane is closed with cones. Move to the open lane in time.');
        default:
          break;
      }
    }

    for (final s in game.layout.signals) {
      if (within(s.x, 80)) {
        _say('signal',
            'Signal ahead. Green: go. Yellow: get ready to stop. Red: stop before the white line or pay a fine.');
      }
    }
    for (final c in game.layout.crossings) {
      if (within(c.x, 60)) {
        _say('crossing', 'Zebra crossing. People walk across here. Slow down and pass behind them.');
      }
    }

    for (final v in game.vehicles) {
      final ahead = v.x - x;
      if (!v.oncoming && ahead > 0 && ahead < 30 && Road.laneAt(v.lateral) == game.lane && v.speed < game.speed - 2) {
        _say('overtake', 'Slow ${v.kind.label.toLowerCase()} in front. Change lanes to overtake it.');
      } else if (!v.oncoming && v.indicator != 0 && ahead > 0 && ahead < 20) {
        _say('indicator', 'See the blinking light? That vehicle is about to change lanes. Give it room.');
      }
    }

    final tilt = game.tray.forwardBalance.abs() + game.tray.sideBalance.abs();
    if (tilt > 0.9 && game.elapsed > 3) {
      _say('spill', 'Easy! The chai is close to the rim. Smoother throttle, brakes and steering keep it in.');
    }
    if (game.elapsed > 5 && game.elapsed < 7 && level.global <= 2) {
      _say('walls', 'Stay between the walls. Scraping one costs speed and spills chai.');
    }
    if (game.nearMisses > 0) {
      _say('nearmiss', 'Near miss! Passing close earns coins and tops up the turbo meter.');
    }
    if (game.nitroCharge >= 1 && game.speed > 8) {
      _say('turbo', 'Turbo is full and glowing. Tap it for a burst of speed, but the push sloshes the chai.');
    }
  }

  /// A cut-in happens instantly, so the game reports it directly.
  void cutIn(String label) => _say('cutin', '$label cutting in! Brake gently or swerve. Watch for indicators.');
}
