import 'hud_state.dart';
import 'level_layout.dart';
import 'teatilt_game.dart';

/// Ustad ki Class. Builds the road one lesson at a time and only moves on
/// once the rider has actually done the thing.
class TutorialDirector {
  TutorialDirector(this.game);

  final TeaTiltGame game;

  int _step = 0;
  double _clock = 0;
  double _startLateral = 0;
  double _startOvertakes = 0;
  TrafficSignal? _signal;
  RoadFeature? _breaker;

  static const _steps = 8;

  String? get lesson => switch (_step) {
        0 => 'Hold the Race pedal and reach 30 km/h.',
        1 => 'Now brake gently and come to a full stop.',
        2 => 'Change lanes. ${game.scheme.steerHint}.',
        3 => 'Speed breaker ahead. Cross it below 25 km/h.',
        4 => 'Red signal! Stop before the white line.',
        5 => 'A slow rickshaw is in your way. Overtake it.',
        6 => 'Turbo! Press the Turbo button. Careful, the chai feels it.',
        7 => 'Well done! Ride to the masjid and deliver the chai.',
        _ => null,
      };

  int get step => _step;
  int get totalSteps => _steps;

  void _next() {
    _step++;
    _clock = 0;
    game.post('Well done!', Tone.good, seconds: 1);
    switch (_step) {
      case 2:
        _startLateral = game.lateral;
      case 3:
        _breaker = RoadFeature(FeatureKind.breaker, game.x + 70, 1);
        game.layout.features.add(_breaker!);
      case 4:
        _signal = TrafficSignal(game.x + 80, 0)..forced = SignalLight.red;
        game.layout.signals.add(_signal!);
      case 5:
        _startOvertakes = game.overtakes.toDouble();
        game.layout.traffic.add(TrafficSpawn(
          kind: VehicleKind.rickshaw,
          trigger: game.x,
          speed: 3,
          lane: game.lane,
        ));
      case 6:
        game.nitroCharge = 1;
      case 7:
        game.finishX = game.x + 160;
    }
  }

  void update(double dt) {
    _clock += dt;
    final kmh = game.speed * 3.6;

    switch (_step) {
      case 0:
        if (kmh >= 30) _next();
      case 1:
        if (game.speed < 0.3) _next();
      case 2:
        if ((game.lateral - _startLateral).abs() > Road.laneWidth * 0.8) _next();
      case 3:
        final b = _breaker!;
        if (game.x > b.x + 2) {
          if (kmh > 25) {
            game.post('Too fast! Watch the chai splash. Try the next one slower.', Tone.warn, seconds: 2.5);
            _breaker = RoadFeature(FeatureKind.breaker, game.x + 60, 1);
            game.layout.features.add(_breaker!);
          } else {
            _next();
          }
        }
      case 4:
        final s = _signal!;
        final gap = s.x - game.x;
        if (gap > 0 && gap < 20 && game.speed < 0.3) {
          if (_clock > 1.5) {
            s.forced = SignalLight.green;
            _next();
          }
        } else {
          _clock = 0;
        }
        if (s.ticketed) {
          game.post('You ran the red light. That is a fine in a real order.', Tone.bad, seconds: 2.5);
          s.forced = SignalLight.green;
          _next();
        }
      case 5:
        if (game.overtakes > _startOvertakes) _next();
      case 6:
        if (game.nitroActive) _next();
    }
  }
}
