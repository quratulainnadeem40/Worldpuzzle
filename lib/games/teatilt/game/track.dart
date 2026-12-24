import 'dart:math';
import 'dart:ui';

import '../data/cities.dart';

/// One stretch of road: straight when [curvature] is zero, otherwise an arc
/// that turns right for positive curvature and left for negative.
class TrackPiece {
  const TrackPiece(this.start, this.length, this.curvature);
  final double start;
  final double length;
  final double curvature;

  double get end => start + length;
  double get angle => length * curvature;
  bool get isTurn => curvature != 0;

  /// A hairpin of roughly 180 degrees.
  bool get isUTurn => angle.abs() > 2.6;
}

/// The shape of a level's road. Everything in the game still lives in road
/// coordinates (distance along the road, offset across it); the track only
/// says where that road actually goes, so it can bend, turn at a chowk and
/// double back in a U-turn.
class Track {
  Track._(this.pieces, this.length) {
    _build();
  }

  final List<TrackPiece> pieces;
  final double length;

  static const _step = 0.5;
  static const _before = 120.0;
  static const _after = 220.0;

  late final List<double> _heading;
  late final List<double> _px;
  late final List<double> _py;

  /// A straight road, for the tutorial.
  factory Track.straight(double length) => Track._([TrackPiece(0, length + _after, 0)], length);

  /// A different road for every level, from the level's seed. Early levels
  /// only bend gently; sharp turns and U-turns come in as the player improves.
  factory Track.forLevel(Level level) {
    final cached = _cache[level.id];
    if (cached != null) return cached;
    if (_cache.length > 6) _cache.clear();
    return _cache[level.id] = Track._generate(level);
  }

  static final _cache = <String, Track>{};

  factory Track._generate(Level level) {
    if (level.tutorial) return Track.straight(level.length);
    final rng = Random(level.seed ^ 0x5bd1e995);
    final g = level.global;
    final pieces = <TrackPiece>[];
    var s = 0.0;

    void add(double length, double curvature) {
      pieces.add(TrackPiece(s, length, curvature));
      s += length;
    }

    // A straight run-up and a straight finish.
    add(70 + rng.nextDouble() * 30, 0);
    final finishStraight = level.length - 70;
    var lastUTurnSide = 0;
    var sinceUTurn = 1e9;

    final extra = max(0, g - 84);
    final minUTurnGap = max(230.0, 400.0 - extra * 4.0);
    final minStraight = max(24.0, 40.0 - extra / 4.0);

    while (s < finishStraight) {
      final room = finishStraight - s;
      final roll = rng.nextDouble();
      final side = rng.nextBool() ? 1.0 : -1.0;

      if (g >= 5 && roll < min(0.28, 0.16 + extra * 0.002) && sinceUTurn > minUTurnGap && room > 120) {
        // U-turn: a tight hairpin, alternating sides so the road snakes
        // rather than spiralling back onto itself.
        final dir = lastUTurnSide == 0 ? side : -lastUTurnSide.toDouble();
        final radius = max(11.0, 13.0 - extra * 0.03);
        add(pi * radius, dir / radius);
        lastUTurnSide = dir.toInt();
        sinceUTurn = 0;
      } else if (g >= 3 && roll < min(0.56, 0.45 + extra * 0.002) && room > 60) {
        // A proper turn, like taking a corner at a chowk.
        final radius = max(17.0, 22 - extra * 0.08) + rng.nextDouble() * 12;
        final angle = (60 + rng.nextDouble() * 30) * pi / 180;
        add(angle * radius, side / radius);
      } else if (roll < 0.8 && room > 70) {
        // An S-bend: a gentle curve one way and then back.
        final radius = max(32.0, 45 - extra * 0.18) + rng.nextDouble() * 30;
        final angle = (20 + rng.nextDouble() * 25) * pi / 180;
        add(angle * radius, side / radius);
        add(8 + rng.nextDouble() * 12, 0);
        add(angle * radius, -side / radius);
      } else {
        final radius = 50 + rng.nextDouble() * 40;
        final angle = (25 + rng.nextDouble() * 35) * pi / 180;
        add(angle * radius, side / radius);
      }
      final straight = minStraight + rng.nextDouble() * 60;
      add(straight, 0);
      sinceUTurn += pieces[pieces.length - 2].length + straight;
    }
    add(level.length - s + _after, 0);
    return Track._(pieces, level.length);
  }

  void _build() {
    final n = ((_before + length + _after) / _step).ceil() + 1;
    _heading = List.filled(n, 0);
    _px = List.filled(n, 0);
    _py = List.filled(n, 0);
    // Index of s = 0.
    final zero = (_before / _step).round();
    for (var i = zero + 1; i < n; i++) {
      final s = (i - 1) * _step - _before;
      final k = curvature(s + _step / 2);
      final h0 = _heading[i - 1];
      final h1 = h0 + k * _step;
      final mid = (h0 + h1) / 2;
      _heading[i] = h1;
      _px[i] = _px[i - 1] + sin(mid) * _step;
      _py[i] = _py[i - 1] + cos(mid) * _step;
    }
    // Before the start the road is straight.
    for (var i = zero - 1; i >= 0; i--) {
      _px[i] = 0;
      _py[i] = _py[i + 1] - _step;
    }
  }

  TrackPiece? pieceAt(double s) {
    for (final p in pieces) {
      if (s >= p.start && s < p.end) return p;
    }
    return null;
  }

  double curvature(double s) => pieceAt(s)?.curvature ?? 0;

  double _index(double s) => ((s + _before) / _step).clamp(0.0, _heading.length - 1.001);

  /// Direction of travel at [s]: 0 is "north", positive turns clockwise.
  double heading(double s) {
    final f = _index(s);
    final i = f.floor();
    final t = f - i;
    return _heading[i] + (_heading[i + 1] - _heading[i]) * t;
  }

  /// Point on the road's centre line at [s], in world metres (y is north).
  Offset centre(double s) {
    final f = _index(s);
    final i = f.floor();
    final t = f - i;
    var x = _px[i] + (_px[i + 1] - _px[i]) * t;
    var y = _py[i] + (_py[i + 1] - _py[i]) * t;
    // Beyond the stored range, carry straight on.
    final over = s - ((_heading.length - 1) * _step - _before);
    if (over > 0) {
      final h = _heading.last;
      x += sin(h) * over;
      y += cos(h) * over;
    } else if (s < -_before) {
      y += s + _before;
    }
    return Offset(x, y);
  }

  /// A point [across] metres to the right of the centre line at [s].
  Offset point(double s, double across) {
    final c = centre(s);
    final h = heading(s);
    return Offset(c.dx + cos(h) * across, c.dy - sin(h) * across);
  }

  /// True when the road is straight from [s] - [margin] to [s] + [margin].
  bool straightAround(double s, double margin) {
    for (final p in pieces) {
      if (p.isTurn && p.end > s - margin && p.start < s + margin) return false;
    }
    return true;
  }

  /// The next turn starting after [s], if any.
  TrackPiece? nextTurn(double s) {
    for (final p in pieces) {
      if (p.isTurn && p.start > s) return p;
    }
    return null;
  }
}
