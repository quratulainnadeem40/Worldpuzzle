import 'dart:math';
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/audio/sound_board.dart';
import '../data/bikes.dart';
import '../data/cities.dart';
import '../data/delivery_result.dart';
import '../data/wardrobe.dart';
import 'coach.dart';
import 'components/road_layer.dart';
import 'components/float_layer.dart';
import 'components/pickup_layer.dart';
import 'components/rider.dart';
import 'components/traffic_layer.dart';
import 'components/weather_layer.dart';
import 'controls.dart';
import 'hud_state.dart';
import 'level_layout.dart';
import 'track.dart';
import 'physics/tea_tray.dart';
import 'tutorial.dart';

class Vehicle {
  Vehicle({
    required this.kind,
    required this.x,
    required this.lateral,
    required this.cruise,
    required this.oncoming,
  })  : speed = cruise,
        targetLateral = lateral;

  final VehicleKind kind;

  /// Centre of the vehicle along the road, metres.
  double x;
  double lateral;
  double targetLateral;
  final double cruise;
  double speed;
  final bool oncoming;

  /// -1 left, 1 right, 0 off.
  int indicator = 0;
  double _indicatorTimer = 0;
  double? _pendingLateral;

  bool passed = false;
  bool touched = false;

  double get front => x + kind.length / 2;
  double get rear => x - kind.length / 2;

  void signalLaneChange(double toLateral, {double after = 1.1}) {
    indicator = toLateral < lateral ? -1 : 1;
    _indicatorTimer = after;
    _pendingLateral = toLateral;
  }

  void tickIndicator(double dt) {
    if (_pendingLateral == null) return;
    _indicatorTimer -= dt;
    if (_indicatorTimer <= 0) {
      targetLateral = _pendingLateral!;
      _pendingLateral = null;
    }
  }

  bool get changingLane => _pendingLateral != null || (targetLateral - lateral).abs() > 0.05;
}

/// Runs one delivery. Menus and the HUD live in Flutter; this class owns
/// the simulation and draws the street through its components.
class TeaTiltGame extends FlameGame {
  TeaTiltGame({
    required this.level,
    required this.bike,
    required this.input,
    required this.scheme,
    required int trayLevel,
    required this.haptics,
    required this.onFinished,
    this.look = const RiderLook(),
    Color? paint,
    Set<String> hintsSeen = const {},
  })  : track = Track.forLevel(level),
        layout = LevelLayout.generate(level, Track.forLevel(level)),
        paint = paint ?? bike.body,
        finishX = level.length,
        tray = TeaTray(
          cupType: level.cup,
          count: level.cupCount,
          extraDamping: TrayUpgrades.extraDamping[trayLevel],
          random: Random(level.seed),
        ) {
    if (level.tutorial) {
      tutorial = TutorialDirector(this);
    } else {
      coach = Coach(this, hintsSeen);
    }
    // Bikes with a turbo perk start with the meter full.
    nitroCharge = bike.extraTurbo > 0 ? 1.0 : 0.0;
    _route = [
      for (final f in layout.features)
        (
          switch (f.kind) {
            FeatureKind.breaker => HazardKind.breaker,
            FeatureKind.pothole => HazardKind.pothole,
            FeatureKind.mud => HazardKind.mud,
            FeatureKind.works => HazardKind.works,
          },
          f.x
        ),
      for (final s in layout.signals) (HazardKind.signal, s.x),
      for (final c in layout.crossings) (HazardKind.crossing, c.x),
      (HazardKind.finish, level.length),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
  }

  final RiderLook look;
  final Color paint;
  Coach? coach;
  late final List<(HazardKind, double)> _route;

  final Level level;
  final Bike bike;
  final RideInput input;
  ControlScheme scheme;
  final bool haptics;
  final ValueChanged<DeliveryResult> onFinished;
  final LevelLayout layout;
  final Track track;
  final TeaTray tray;
  TutorialDirector? tutorial;

  final hud = ValueNotifier(const HudState());
  final vehicles = <Vehicle>[];
  final _random = Random();
  final _sound = SoundBoard.instance;

  static const bikeLength = 1.9;
  static const bikeWidth = 0.8;
  static const nitroDuration = 3.2;
  static const magnetDuration = 9.0;
  static const coinValue = 2;

  /// Where the delivery ends. The tutorial moves it as lessons progress.
  double finishX;

  // Rider state. [x] is the front wheel's distance along the road.
  double x = 0;
  double lateral = Road.laneCentre(0);
  double lateralVelocity = 0;
  double speed = 0;
  double throttle = 0;
  double brake = 0;
  double nitroCharge = 1;
  double nitroTime = 0;
  double elapsed = 0;

  /// False during the countdown and while paused. Rendering carries on.
  bool running = false;

  double _accel = 0;
  double _lateralAccel = 0;

  /// Sideways acceleration from going round the current bend, m/s².
  double _turnAccel = 0;
  double get turnAccel => _turnAccel;

  /// How fast the bike is running wide in a bend it took too fast, m/s.
  double sliding = 0;

  /// 1 right after hitting a breaker or pothole, fading to 0: the
  /// suspension bounce the rider is drawn with.
  double bump = 0;
  final _warnedTurns = <double>{};
  double _invulnerable = 0;
  double _lastSplash = -1;
  double _shake = 0;
  double viewWidth = 12;
  bool inMud = false;

  double _spawnClock = 0.6;
  double magnetTime = 0;
  int coins = 0;
  double _lastCoinSound = -1;
  bool _seeded = false;
  double _avgSpeed = 6;
  double _nextRough = 30;
  int challans = 0;
  int crashes = 0;
  int nearMisses = 0;
  int overtakes = 0;
  int combo = 0;
  int bestCombo = 0;
  double _comboClock = 0;
  bool _finished = false;

  double _hudClock = 0;

  // ------------------------------------------------------------- geometry

  double get ppm => size.x / viewWidth;
  double get riderY => size.y * 0.62;
  double get bikeCentre => x - bikeLength / 2;
  bool get nitroActive => nitroTime > 0;
  int get lane => Road.laneAt(lateral);
  double get accel => _accel;

  /// The camera follows the road's direction a moment behind the rider, so
  /// on a bend the bike visibly leans into the turn before the view swings.
  double camHeading = 0;

  /// Road coordinates to screen. The road's centre line at the rider sits
  /// in the middle of the screen, and the road ahead runs up the screen
  /// however it bends.
  Offset toScreen(double along, double across) {
    final d = track.point(along, across) - track.centre(x);
    final f = Offset(sin(camHeading), cos(camHeading));
    final n = Offset(cos(camHeading), -sin(camHeading));
    final right = d.dx * n.dx + d.dy * n.dy;
    final ahead = d.dx * f.dx + d.dy * f.dy;
    return Offset(size.x / 2 + right * ppm, riderY - ahead * ppm);
  }

  double screenY(double along) => toScreen(along, 0).dy;

  /// How far the road at [along] is turned on screen, in radians, clockwise.
  double screenAngle(double along) => track.heading(along) - camHeading;

  /// World distance visible above the rider.
  double get aheadVisible => riderY / ppm;

  @override
  Future<void> onLoad() async {
    addAll([
      RoadLayer(this, priority: 1),
      PickupLayer(this, priority: 2),
      TrafficLayer(this, priority: 2),
      Rider(this, priority: 3),
      WeatherLayer(this, priority: 4),
      FloatLayer(this, priority: 5),
    ]);
  }

  @override
  void render(Canvas canvas) {
    if (_shake > 0.2) {
      canvas.save();
      canvas.translate((_random.nextDouble() - 0.5) * _shake, (_random.nextDouble() - 0.5) * _shake);
      super.render(canvas);
      canvas.restore();
    } else {
      super.render(canvas);
    }
  }

  @override
  void update(double dt) {
    if (running && !_finished) {
      final c = coach;
      c?.update(dt);
      _simulate(min(dt, 1 / 30));
      _publishHud(dt);
    }
    super.update(dt);
  }

  /// Bad news (crashes, fines) gets a short banner. Everything else pops
  /// up as small floating text beside the bike, so the screen stays clear.
  /// Every message floats up from the rider for a moment; nothing covers
  /// the road ahead.
  void post(String text, Tone tone, {double seconds = 1.6}) => floatText(text, tone);

  final floats = <FloatText>[];

  void floatText(String text, Tone tone) {
    // Never stack more than a few at once.
    if (floats.length >= 3) floats.removeAt(0);
    floats.add(FloatText(text, tone));
  }

  // ------------------------------------------------------------ simulation

  void _simulate(double dt) {
    elapsed += dt;
    _invulnerable = max(0, _invulnerable - dt);
    _shake *= exp(-7 * dt);
    bump = max(0, bump - dt * 2.5);

    _updateEngineAndSpeed(dt);
    _updateSteering(dt);

    final prevX = x;
    x += speed * dt;
    camHeading += (track.heading(x) - camHeading) * min(1, dt * 4);
    _warnTurns();

    _updateFeatures(prevX);
    _roadTexture();
    _updateSignals(prevX);
    _updateChowks();
    _updateCrossings(prevX);
    _updateTraffic(dt);

    // The turbo shove would empty the cups; the rider braces the tray.
    // Cornering throws the tea outwards too, which is why you slow down
    // before a U-turn with a tray of chai.
    tray.step(dt,
        accel: nitroActive ? _accel * 0.35 : _accel,
        lateral: _lateralAccel - _turnAccel * 0.25,
        disturbance: _disturbance());
    _updatePickups(dt);
    for (final f in floats) {
      f.age += dt;
    }
    floats.removeWhere((f) => f.age > f.life);
    _updateCombo(dt);

    // A closer camera keeps the rider and the cups big and readable; it
    // widens with speed so there is comfortable time to react ahead.
    final targetView = (12.6 + speed * 0.14).clamp(12.6, 16.5);
    viewWidth += (targetView - viewWidth) * min(1, dt * 1.8);

    _sound.updateEngine(throttle * 0.5 + speed / bike.topSpeed * 0.5);
    tutorial?.update(dt);

    if (tray.chai < level.passMark) {
      _finish(EndReason.spilled);
    } else if (x >= finishX) {
      _finish(EndReason.delivered);
    }
  }

  void _updateEngineAndSpeed(double dt) {
    final braking = input.brake;
    final raceTarget = braking ? 0.0 : input.race;
    throttle += (raceTarget - throttle).clamp(-6 * dt, 2.5 * dt);
    brake = braking ? min(1, brake + 2.5 * dt) : max(0, brake - 8 * dt);

    if (input.takeNitro()) _fireNitro();
    nitroTime = max(0, nitroTime - dt);
    magnetTime = max(0, magnetTime - dt);
    // The meter fills by itself over about half a minute, faster on
    // turbo bikes; near misses top it up.
    if (!nitroActive && nitroCharge < 1) {
      nitroCharge = min(1.0, nitroCharge + dt / (32 - bike.extraTurbo * 10));
      if (nitroCharge >= 1) post('Turbo ready!', Tone.good, seconds: 1.4);
    }

    final rainy = level.weather == Weather.rainy;
    inMud = layout.features.any(
      (f) => f.kind == FeatureKind.mud && x >= f.x && x <= f.end && f.covers(lateral),
    );

    final mudDrag = inMud ? 1 - 0.45 * (1 - bike.mudGrip) : 1.0;
    // Turbo is a firm but controllable push: about 30% more top speed,
    // and it keeps pulling even off the throttle.
    final top = bike.topSpeed * (nitroActive ? 1.3 : 1) * mudDrag;
    final power = bike.acceleration * (nitroActive ? 1.6 : 1) * (rainy ? 0.85 : 1);
    final push =
        speed < top ? max(throttle, nitroActive ? 1.0 : 0) * power * (1 - speed / top) + (nitroActive ? 2.0 : 0) : 0.0;
    final stop = brake * bike.braking * (rainy ? 0.65 : 1);
    // Rolling resistance plus air drag: letting go coasts, it doesn't stop dead.
    final drag = speed > 0 ? 0.45 + 0.004 * speed * speed : 0.0;

    final before = speed;
    speed = max(0, speed + (push - stop - drag) * dt);
    if (speed > top) speed = max(top, speed - 5 * dt);

    final raw = (speed - before) / dt;
    _accel += (raw - _accel) * min(1, dt * 12);
  }

  bool get magnetActive => magnetTime > 0;

  /// Where the bike was on the previous frame, so a fast bike sweeps up
  /// every coin it passes even when one frame jumps right over it.
  double? _lastPickupCentre;

  void _updatePickups(double dt) {
    final cx = bikeCentre;
    final from = min(_lastPickupCentre ?? cx, cx);
    _lastPickupCentre = cx;
    for (final p in layout.pickups) {
      if (p.taken) continue;
      final ahead = p.x - cx;
      if (ahead < -6) continue;
      if (ahead > 60) break;

      if (p.kind == PickupKind.coin && magnetActive && !p.attracted && ahead < 14 && (p.lateral - lateral).abs() < 5) {
        p.attracted = true;
      }
      if (p.attracted) {
        // Pulled to the rider, faster the closer it gets.
        final k = min(1.0, dt * 9);
        p.x += (cx - p.x) * k + speed * dt;
        p.lateral += (lateral - p.lateral) * k;
      }
      // The bike, rider and tray together are about 1.3 m wide and 2.4 m long.
      final inReach = p.x > from - 1.3 && p.x < cx + 1.3;
      if (inReach && (p.lateral - lateral).abs() < 1.25) _collect(p);
    }
  }

  void _collect(Pickup p) {
    p.taken = true;
    switch (p.kind) {
      case PickupKind.coin:
        coins++;
        if (elapsed - _lastCoinSound > 0.09) {
          _lastCoinSound = elapsed;
          _sound.play(Sfx.coin, volume: 0.35);
        }
      case PickupKind.magnet:
        magnetTime = magnetDuration;
        post('Magnet!', Tone.good);
        _sound.play(Sfx.smooth, volume: 0.7);
        _buzz(HapticFeedback.lightImpact);
      case PickupKind.bolt:
        post('Lightning!', Tone.good);
        _fireNitro(free: true);
    }
  }

  void _fireNitro({bool free = false}) {
    if (nitroActive || (!free && (nitroCharge < 1 || speed < 3))) return;
    if (!free) nitroCharge = 0;
    nitroTime = nitroDuration;
    _shake = 6;
    post('TURBO!', Tone.good);
    _sound.play(Sfx.go, volume: 0.8);
    _buzz(HapticFeedback.mediumImpact);
  }

  /// Warns once before each sharp turn and U-turn.
  void _warnTurns() {
    final turn = track.nextTurn(x);
    if (turn == null || turn.start - x > 70 || _warnedTurns.contains(turn.start)) return;
    if (turn.isUTurn) {
      _warnedTurns.add(turn.start);
      post('U-turn ahead! Slow down', Tone.warn);
    } else if (turn.curvature.abs() > 1 / 40) {
      _warnedTurns.add(turn.start);
      post(turn.curvature > 0 ? 'Sharp right ahead' : 'Sharp left ahead', Tone.warn);
    }
  }

  void _updateSteering(double dt) {
    final reach = bike.handling * (speed / 5).clamp(0.48, 1.0);
    if (input.steer.abs() > 0.05) {
      input.targetLane = null;
    }
    final target = input.targetLane;
    double desired;
    final aim = input.targetLateral;
    if (aim != null) {
      desired = ((aim - lateral) * 3.2).clamp(-reach, reach);
    } else if (target != null) {
      final targetX = Road.laneCentre(target);
      final diff = targetX - lateral;
      if (diff.abs() < 0.08) {
        input.targetLane = null;
        desired = diff * 2;
      } else {
        desired = (diff * 4.5).clamp(-reach, reach);
      }
    } else if (input.steer.abs() > 0.05) {
      desired = input.steer * reach;
    } else {
      // Hands off the steering: drift gently to the middle of the lane.
      desired = ((Road.laneCentre(lane) - lateral) * 1.4).clamp(-1.0, 1.0);
    }

    final before = lateralVelocity;
    lateralVelocity += (desired - lateralVelocity).clamp(-14 * dt, 14 * dt);
    lateral += lateralVelocity * dt;

    // Going round a bend pushes the bike to the outside. The rider leans
    // into it and holds the line up to a point; too fast and the bike runs
    // wide towards the outer wall.
    _turnAccel = speed * speed * track.curvature(bikeCentre);
    final push = _turnAccel * 0.3;
    final grip = bike.handling * 0.6 * (inMud ? 0.6 : 1) * (level.weather == Weather.rainy ? 0.8 : 1);
    final slide = push - push.clamp(-grip, grip);
    lateral -= slide * dt;
    sliding = slide.abs();

    const limit = Road.halfWidth - bikeWidth / 2 - 0.05;
    if (lateral.abs() > limit) {
      final side = lateral.sign;
      lateral = side * (limit - 0.25);
      lateralVelocity = -side * 1.5;
      input.targetLane = null;
      if (_invulnerable == 0 && speed > 2) {
        speed *= 0.78;
        crashes++;
        tray.crash(0.32);
        _shake = 7;
        _invulnerable = 1.2;
        combo = 0;
        _comboClock = 0;
        post('You scraped the wall!', Tone.bad);
        _sound.play(Sfx.crash, volume: 0.6);
        _buzz(HapticFeedback.mediumImpact);
      }
    }

    final raw = (lateralVelocity - before) / dt;
    _lateralAccel += (raw - _lateralAccel) * min(1, dt * 12);
  }

  double _disturbance() {
    var d = 0.0;
    if (level.weather == Weather.windy) {
      d += sin(elapsed * 0.7) * sin(elapsed * 1.9 + 1) * 2.4;
    }
    final rough =
        (inMud ? 3.0 * (1 - bike.mudGrip * 0.7) : 0) + (level.weather == Weather.rainy ? 0.8 : 0) + roughness * 0.6;
    d += (_random.nextDouble() - 0.5) * rough * (speed / 10);
    return d;
  }

  void _updateFeatures(double prevX) {
    for (final f in layout.features) {
      if (f.kind != FeatureKind.works || f.hit) continue;
      if (x >= f.x && bikeCentre <= f.end && f.covers(lateral) && _invulnerable == 0) {
        f.hit = true;
        speed = min(speed, 4);
        lateralVelocity = 0;
        lateral = Road.laneCentre(f.lane == 0 ? 1 : 0);
        _crash('Construction! You rode into the cones');
      }
    }
    for (final f in layout.features) {
      if (f.kind == FeatureKind.works) continue;
      if (f.hit || prevX >= f.x || x < f.x) continue;
      if (!f.covers(lateral)) continue;
      f.hit = true;
      switch (f.kind) {
        case FeatureKind.breaker:
          tray.bump(speed, 1, bike.suspension);
          _shake = 4 + speed * 0.5;
          bump = 1;
          _sound.play(Sfx.bump, volume: (0.3 + speed / 20).clamp(0.3, 1.0));
          if (speed > 9) post('Speed breaker! Slow down for those', Tone.warn);
        case FeatureKind.pothole:
          tray.bump(speed, 1.6, bike.suspension);
          _shake = 6 + speed * 0.6;
          bump = 1;
          _sound.play(Sfx.bump, volume: (0.4 + speed / 16).clamp(0.4, 1.0));
          post('Pothole! Steer around them', Tone.warn);
        case FeatureKind.mud:
          post('Mud — the bike slows and slides', Tone.info);
        case FeatureKind.works:
          break;
      }
      if (speed > 6) _buzz(HapticFeedback.lightImpact);
    }
  }

  void _updateSignals(double prevX) {
    for (final s in layout.signals) {
      if (s.ticketed || prevX >= s.x || x < s.x) continue;
      if (s.lightAt(elapsed) == SignalLight.red) {
        s.ticketed = true;
        challans++;
        post('Fine! Red light −₨${DeliveryResult.challanFine}', Tone.bad);
        _sound.play(Sfx.whistle);
        _buzz(HapticFeedback.mediumImpact);
      }
    }
  }

  /// Half the width of the cross road at a chowk, in metres.
  static const chowkHalf = 4.0;
  static const _crossSpeed = 8.0;
  static const _crossSprites = ['car_white', 'rickshaw', 'car_blue', 'qingqi', 'car_red', 'car_taxi'];

  /// Cars on the cross road at [s]. They go while our light is red and
  /// are long gone by the time it turns green again.
  List<CrossCar> crossCars(TrafficSignal s) {
    double since;
    if (s.forced != null) {
      if (s.forced != SignalLight.red) return const [];
      since = elapsed % 6;
    } else {
      final p = (elapsed + s.offset) % TrafficSignal.cycle;
      since = (p - TrafficSignal.green - TrafficSignal.yellow + TrafficSignal.cycle) % TrafficSignal.cycle;
    }
    final cars = <CrossCar>[];
    for (final (along, dir) in const [(-chowkHalf / 2, 1), (chowkHalf / 2, -1)]) {
      for (var k = 0; k < 3; k++) {
        final start = -dir * (Road.halfWidth + 7 + k * 9);
        final at = start + dir * _crossSpeed * since;
        if (at.abs() > 45) continue;
        final pick = (s.x.round() + k * 3 + dir + 7) % _crossSprites.length;
        cars.add(CrossCar(along, at, dir, _crossSprites[pick]));
      }
    }
    return cars;
  }

  void _updateChowks() {
    if (_invulnerable > 0) return;
    for (final s in layout.signals) {
      if ((bikeCentre - s.x).abs() > chowkHalf + 2) continue;
      for (final car in crossCars(s)) {
        final along = (bikeCentre - (s.x + car.along)).abs() < 0.9 + bikeLength / 2;
        final across = (lateral - car.lateral).abs() < VehicleKind.car.length / 2 + bikeWidth / 2;
        if (along && across) {
          _crash('Crash at the chowk! Wait for the green light');
          return;
        }
      }
    }
  }

  void _updateCrossings(double prevX) {
    for (final c in layout.crossings) {
      if (c.startedAt == null && c.x - x < 55) c.startedAt = elapsed;
      if (c.hit || prevX >= c.x || x < c.x) continue;
      final p = pedestrianLateral(c);
      if (p != null && (p - lateral).abs() < 0.9) {
        c.hit = true;
        _crash('Watch out! You nearly hit a pedestrian');
      }
    }
  }

  /// Where the pedestrian on [c] is across the road, or null if nobody is.
  double? pedestrianLateral(Crossing c) {
    final start = c.startedAt;
    if (start == null) return null;
    final t = (elapsed - start) / Crossing.duration;
    if (t < 0 || t > 1) return null;
    const side = Road.halfWidth + Road.shoulder * 0.5;
    return side - t * side * 2;
  }

  void _updateTraffic(double dt) {
    _ambientTraffic(dt);
    for (final spawn in layout.traffic) {
      if (spawn.spawned || x < spawn.trigger) continue;
      spawn.spawned = true;
      _spawn(spawn);
    }

    for (final v in vehicles) {
      _drive(v, dt);
      _checkContact(v);
    }
    vehicles.removeWhere((v) => v.x < x - 50 || v.x > x + 260);
  }

  /// How many vehicles should be around the rider at any moment.
  /// Scales smoothly across campaign and endless stages so later runs get busier.
  double get pace => 1 + (level.global - 1).clamp(0, 180) * 0.0055;

  /// How many vehicles should be around the rider at any moment.
  int get _trafficTarget => min(14, 4 + level.global ~/ 10);

  /// A random lane next to [from] that isn't [from].
  int _neighbour(int from) => from == 0
      ? 1
      : from == Road.lanes - 1
          ? from - 1
          : from + (_random.nextBool() ? 1 : -1);

  /// Keeps the street busy no matter how fast or slow the rider goes:
  /// slower vehicles ahead to overtake and the odd vehicle coming past
  /// from behind.
  void _ambientTraffic(double dt) {
    // The tutorial keeps the road clear until the overtaking lesson is done.
    if (level.tutorial && (tutorial?.step ?? 0) < 6) return;

    // Track how fast this player actually rides, so slow traffic is always
    // slower than them and they never ride on an empty road.
    _avgSpeed += (speed - _avgSpeed) * min(1, dt * 0.25);

    final kinds = LevelLayout.kindsFor(level.cityId);
    VehicleKind pick() => kinds[_random.nextInt(kinds.length)];

    bool clear(int lane, double at) =>
        vehicles.every((v) => Road.laneAt(v.lateral) != lane || (v.x - at).abs() > 14) &&
        layout.features.every((f) => f.kind != FeatureKind.works || f.lane != lane || at < f.x - 10 || at > f.end + 5);

    double slowCruise(VehicleKind kind) {
      final relative = max(_avgSpeed, 5.0) * (0.45 + _random.nextDouble() * 0.3);
      return relative.clamp(2.5, min(kind.speed * pace, bike.topSpeed * 0.6));
    }

    // A couple of vehicles are already on the road when the ride starts.
    if (!_seeded) {
      _seeded = true;
      for (final (lane, gap) in [((lane + 1) % Road.lanes, 22.0), ((lane + 2) % Road.lanes, 42.0)]) {
        final kind = pick();
        vehicles.add(
            Vehicle(kind: kind, x: x + gap, lateral: Road.laneCentre(lane), cruise: slowCruise(kind), oncoming: false));
      }
    }

    _spawnClock -= dt;
    if (_spawnClock > 0) return;
    final window = aheadVisible + 70;
    final around = vehicles.where((v) => v.x > x - 20 && v.x < x + window).length;
    if (around >= _trafficTarget) return;
    _spawnClock = (0.6 + _random.nextDouble() * 1.0) / pace;

    final kind = pick();
    if (_random.nextDouble() < 0.3 && speed > 4) {
      // Something faster comes past in the next lane.
      final otherLane = _neighbour(lane);
      final at = x - 22;
      if (!clear(otherLane, at)) return;
      vehicles.add(Vehicle(
        kind: kind,
        x: at,
        lateral: Road.laneCentre(otherLane),
        cruise: min(bike.topSpeed * 1.05, speed + 4 + _random.nextDouble() * 3),
        oncoming: false,
      ));
    } else {
      // Slower traffic appearing just beyond the top of the screen.
      final targetLane = _random.nextInt(Road.lanes);
      // Spawn further out when the road bends, so cars never pop in on a curve.
      final at = x + aheadVisible + (track.straightAround(x + 30, 30) ? 4 : 35) + _random.nextDouble() * 18;
      if (!clear(targetLane, at)) return;
      vehicles.add(Vehicle(
        kind: kind,
        x: at,
        lateral: Road.laneCentre(targetLane),
        cruise: slowCruise(kind),
        oncoming: false,
      ));
    }
  }

  /// Gentle, frequent unevenness: real Pakistani roads are never glass.
  /// Rougher on later levels, scaling up gently through endless stages.
  double get roughness => (0.35 + level.global * 0.008).clamp(0.35, 1.3);

  void _roadTexture() {
    if (level.tutorial || x < _nextRough) return;
    _nextRough = x + 25 + _random.nextDouble() * 45;
    if (speed < 3) return;
    // Rough patches slosh the tea but never splash it out on their own.
    tray.bump(speed, 0.18 * roughness, bike.suspension, splash: false);
    _shake = max(_shake, 1.5 + speed * 0.12 * roughness);
  }

  void _spawn(TrafficSpawn s) {
    if (s.cutIn && speed > 6) {
      final from = lane == 0 ? 1 : lane - 1;
      final v = Vehicle(
        kind: s.kind,
        x: x + 9 + s.kind.length / 2,
        lateral: Road.laneCentre(from),
        cruise: max(s.speed * 0.8, speed * 0.75),
        oncoming: false,
      )..signalLaneChange(Road.laneCentre(lane), after: 0.6);
      vehicles.add(v);
      post('${s.kind.label} cutting in!', Tone.warn, seconds: 1.4);
      coach?.cutIn(s.kind.label);
      _sound.play(Sfx.horn, volume: 0.7);
      return;
    }
    vehicles.add(Vehicle(
      kind: s.kind,
      x: x + aheadVisible + 30 + s.kind.length,
      lateral: Road.laneCentre(s.lane),
      cruise: min(s.speed * pace, bike.topSpeed * 0.85),
      oncoming: false,
    ));
  }

  void _drive(Vehicle v, double dt) {
    if (v.oncoming) {
      v.x -= v.speed * dt;
      return;
    }

    var desired = v.cruise;
    for (final other in vehicles) {
      if (identical(other, v) || other.oncoming) continue;
      if ((other.lateral - v.lateral).abs() > 1.6 || other.x <= v.x) continue;
      final gap = other.rear - v.front;
      if (gap < 3) {
        desired = 0;
      } else if (gap < 10) {
        desired = min(desired, other.speed);
      }
    }
    for (final s in layout.signals) {
      final gap = s.x - v.front;
      final light = s.lightAt(elapsed);
      if (gap > -0.5 && gap < 14 && light != SignalLight.green) {
        if (light == SignalLight.red || gap > 5) desired = 0;
      }
    }
    // Traffic behind the rider slows down instead of running them over.
    final riderGap = bikeCentre - bikeLength / 2 - v.front;
    if ((lateral - v.lateral).abs() < 1.5 && riderGap > 0 && riderGap < 4) {
      desired = min(desired, speed);
    }

    final rate = desired < v.speed ? 7.0 : 2.5;
    v.speed += (desired - v.speed).clamp(-rate * dt, rate * dt);
    v.x += v.speed * dt;

    if (!v.changingLane) {
      final myLane = Road.laneAt(v.lateral);
      for (final f in layout.features) {
        if (f.kind == FeatureKind.works && f.lane == myLane && f.x - v.front > 0 && f.x - v.front < 35) {
          v.signalLaneChange(Road.laneCentre(_neighbour(myLane)), after: 0.6);
          break;
        }
      }
    }

    v.tickIndicator(dt);
    if (!v.changingLane && v.indicator != 0) v.indicator = 0;
    if (!v.changingLane && _random.nextDouble() < dt * 0.08 * pace) {
      v.signalLaneChange(Road.laneCentre(_neighbour(Road.laneAt(v.lateral))));
    }
    v.lateral += (v.targetLateral - v.lateral).clamp(-2.2 * dt, 2.2 * dt);
  }

  void _checkContact(Vehicle v) {
    final along = (v.x - bikeCentre).abs() < (v.kind.length + bikeLength) / 2;
    final across = (v.lateral - lateral).abs() < (v.kind.width + bikeWidth) / 2;

    if (along && across && _invulnerable == 0) {
      v.touched = true;
      if (v.oncoming) {
        speed = 0;
        tray.crash(1.8);
        _crash('Head-on! Stay out of the oncoming lane', alreadyHurt: true);
      } else {
        speed = min(speed, v.speed * 0.5);
        if (bikeCentre < v.x) x = min(x, v.rear - 0.1);
        _crash('Crash! You hit the ${v.kind.label.toLowerCase()}');
      }
      return;
    }

    // Passing a vehicle: overtakes and near misses.
    final ahead = bikeCentre > v.x;
    if (ahead && !v.passed) {
      v.passed = true;
      if (v.touched) return;
      if (!v.oncoming) overtakes++;
      final gap = (v.lateral - lateral).abs() - (v.kind.width + bikeWidth) / 2;
      final closing = v.oncoming ? speed + v.speed : speed - v.speed;
      if (gap >= 0 && gap < 0.7 && closing > 4) {
        nearMisses++;
        nitroCharge = min(1.0, nitroCharge + 0.25);
        post('Near miss +${DeliveryResult.nearMissBonus}', Tone.good);
        _sound.play(Sfx.smooth, volume: 0.7);
      }
    }
  }

  void _crash(String text, {bool alreadyHurt = false}) {
    crashes++;
    if (!alreadyHurt) tray.crash();
    _shake = 14;
    _invulnerable = 1.6;
    combo = 0;
    _comboClock = 0;
    post(text, Tone.bad);
    _sound.play(Sfx.crash);
    _buzz(HapticFeedback.heavyImpact);
  }

  void _updateCombo(double dt) {
    if (tray.lastSpill > 0.0004) {
      if (elapsed - _lastSplash > 0.5) {
        _lastSplash = elapsed;
        _sound.play(Sfx.splash, volume: 0.7);
      }
      if (combo > 1) post('Spill! Streak lost', Tone.bad, seconds: 1.2);
      combo = 0;
      _comboClock = 0;
      return;
    }
    if (speed < 6) return;
    _comboClock += dt;
    if (_comboClock >= 3 && combo < 10) {
      _comboClock = 0;
      combo++;
      bestCombo = max(bestCombo, combo);
      if (combo >= 2) {
        post('Smooth ×$combo', Tone.good, seconds: 1.1);
        _sound.play(Sfx.smooth, volume: 0.5);
      }
    }
  }

  void _buzz(Future<void> Function() pattern) {
    if (haptics) pattern();
  }

  void _finish(EndReason reason) {
    _finished = true;
    input.release();
    _publishHud(1);
    onFinished(DeliveryResult(
      level: level,
      chai: tray.chai,
      seconds: elapsed,
      distance: min(x, finishX),
      challans: challans,
      crashes: crashes,
      bestCombo: bestCombo,
      nearMisses: nearMisses,
      coins: coins,
      reason: reason,
    ));
  }

  void quit() {
    if (!_finished) _finish(EndReason.quit);
  }

  // ------------------------------------------------------------------ HUD

  Hazard? _nextHazard() {
    Hazard? best;
    void consider(HazardKind kind, double at, String label) {
      final d = at - x;
      if (d < 0 || d > 90) return;
      if (best == null || d < best!.metres) best = Hazard(kind, d, label);
    }

    for (final f in layout.features) {
      if (f.hit) continue;
      switch (f.kind) {
        case FeatureKind.breaker:
          consider(HazardKind.breaker, f.x, 'Speed breaker');
        case FeatureKind.pothole when f.lane == lane:
          consider(HazardKind.pothole, f.x, 'Pothole in your lane');
        case FeatureKind.mud when f.lane == lane:
          consider(HazardKind.mud, f.x, 'Mud in your lane');
        case FeatureKind.works when f.lane == lane:
          consider(HazardKind.works, f.x, 'Lane closed ahead');
        default:
          break;
      }
    }
    for (final c in layout.crossings) {
      if (!c.hit) consider(HazardKind.crossing, c.x, 'Pedestrian crossing');
    }
    for (final s in layout.signals) {
      if (s.lightAt(elapsed) != SignalLight.green) consider(HazardKind.signal, s.x, 'Signal');
    }
    consider(HazardKind.finish, finishX, 'Delivery point');
    return best;
  }

  void _publishHud(double dt) {
    _hudClock += dt;
    if (_hudClock < 1 / 15) return;
    _hudClock = 0;

    TrafficSignal? next;
    for (final s in layout.signals) {
      if (s.x > x) {
        next = s;
        break;
      }
    }

    hud.value = HudState(
      chai: tray.chai,
      fills: [for (final c in tray.cups) c.fill],
      progress: level.tutorial ? 0 : (x / finishX).clamp(0, 1),
      metresLeft: max(0, finishX - x),
      speedKmh: speed * 3.6,
      forward: tray.forwardBalance,
      side: tray.sideBalance,
      combo: combo,
      nitro: nitroCharge,
      nitroLeft: nitroTime / nitroDuration,
      coins: coins,
      magnetLeft: magnetTime / magnetDuration,
      nitroActive: nitroActive,
      nearMisses: nearMisses,
      signal: next != null && next.x - x < 80 ? next.lightAt(elapsed) : null,
      hazard: _nextHazard(),
      lesson: tutorial?.lesson,
      coach: coach?.tip,
      route: [
        for (final r in _route)
          if (r.$2 > x && r.$2 - x < 600) RouteMark(r.$1, r.$2 - x),
      ],
    );
  }
}

/// A car crossing a chowk: [along] is its lane relative to the chowk's
/// centre, [lateral] how far across our road it is, [direction] +1 for
/// left to right.
class CrossCar {
  const CrossCar(this.along, this.lateral, this.direction, this.sprite);
  final double along;
  final double lateral;
  final int direction;
  final String sprite;
}
