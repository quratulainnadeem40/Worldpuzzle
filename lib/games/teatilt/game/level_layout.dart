import 'dart:math';

import 'package:flutter/painting.dart';

import '../data/cities.dart';
import 'track.dart';

/// Road geometry in metres: a one-way road of three lanes between two
/// concrete walls.
abstract final class Road {
  static const laneWidth = 3.0;
  static const lanes = 3;
  static const halfWidth = laneWidth * lanes / 2;

  /// Space beyond the walls, where pedestrians wait to cross.
  static const shoulder = 2.6;

  /// Thickness of the barrier walls along both edges.
  static const wall = 0.6;

  /// Lateral centre of [lane]; 0 is the middle of the road.
  static double laneCentre(int lane) => (lane - 1) * laneWidth;

  static int laneAt(double lateral) => ((lateral + halfWidth) / laneWidth).floor().clamp(0, lanes - 1);
}

enum FeatureKind { breaker, pothole, mud, works }

class RoadFeature {
  RoadFeature(this.kind, this.x, this.length, {this.lane});

  final FeatureKind kind;
  final double x;
  final double length;

  /// Null means the feature spans the whole road.
  final int? lane;
  bool hit = false;

  double get end => x + length;

  bool covers(double lateral) {
    final l = lane;
    if (l == null) return true;
    return (lateral - Road.laneCentre(l)).abs() < Road.laneWidth * 0.45;
  }
}

enum SignalLight { green, yellow, red }

class TrafficSignal {
  TrafficSignal(this.x, this.offset);
  final double x;

  /// Seconds into the cycle at t = 0 so signals aren't all in sync.
  final double offset;
  bool ticketed = false;

  /// The tutorial holds a signal on red until the rider has stopped.
  SignalLight? forced;

  static const green = 6.0;
  static const yellow = 2.2;
  static const red = 4.2;
  static const cycle = green + yellow + red;

  SignalLight lightAt(double t) {
    final f = forced;
    if (f != null) return f;
    final p = (t + offset) % cycle;
    if (p < green) return SignalLight.green;
    if (p < green + yellow) return SignalLight.yellow;
    return SignalLight.red;
  }
}

enum VehicleKind {
  qingqi('Qingqi', 3.4, 1.5, 7.0, Color(0xFF2E8B57)),
  rickshaw('Rickshaw', 3.0, 1.4, 8.0, Color(0xFF2F7D4A)),
  car('Car', 4.4, 1.8, 12.0, Color(0xFF3A5BA0)),
  bus('Bus', 11.0, 2.5, 9.0, Color(0xFFC0392B)),
  truck('Truck', 9.0, 2.5, 8.0, Color(0xFFE0A030)),
  bicycle('Cycle', 1.8, 0.6, 4.0, Color(0xFF6A3A44)),
  motorbike('Motorbike', 2.0, 0.8, 11.0, Color(0xFF34495E));

  const VehicleKind(this.label, this.length, this.width, this.speed, this.color);
  final String label;
  final double length;
  final double width;
  final double speed;
  final Color color;
}

class TrafficSpawn {
  TrafficSpawn({
    required this.kind,
    required this.trigger,
    required this.speed,
    required this.lane,
    this.oncoming = false,
    this.cutIn = false,
  });

  final VehicleKind kind;

  /// Rider distance at which the vehicle appears up ahead.
  final double trigger;
  final double speed;
  final int lane;
  final bool oncoming;

  /// Appears in the next lane and swerves in front of the rider.
  final bool cutIn;
  bool spawned = false;
}

enum PickupKind { coin, magnet, bolt }

/// Something to collect on the road. Coins under a magnet fly to the rider,
/// so their position can change.
class Pickup {
  Pickup(this.kind, this.x, this.lateral);
  final PickupKind kind;
  double x;
  double lateral;
  bool taken = false;
  bool attracted = false;
}

class Crossing {
  Crossing(this.x);
  final double x;
  double? startedAt;
  bool hit = false;

  static const duration = 4.5;
}

class LevelLayout {
  LevelLayout(this.features, this.signals, this.traffic, this.crossings, [List<Pickup>? pickups])
      : pickups = pickups ?? [];

  LevelLayout.empty() : this([], [], [], []);

  final List<Pickup> pickups;

  final List<RoadFeature> features;
  final List<TrafficSignal> signals;
  final List<TrafficSpawn> traffic;
  final List<Crossing> crossings;

  factory LevelLayout.generate(Level level, Track track) {
    if (level.tutorial) return LevelLayout.empty();

    final rng = Random(level.seed);
    final taken = <double>[];
    const start = 60.0;
    final end = level.length - 40;

    /// A free spot; [straight] metres either side must be straight road
    /// (chowks, road works and mud sit on straights, not in the middle of
    /// a turn).
    double place([double gap = 25, double straight = 0]) {
      for (var attempt = 0; attempt < 80; attempt++) {
        final x = start + rng.nextDouble() * (end - start);
        if (straight > 0 && !track.straightAround(x, straight)) continue;
        if (taken.every((t) => (t - x).abs() > gap)) {
          taken.add(x);
          return x;
        }
      }
      final x = start + rng.nextDouble() * (end - start);
      taken.add(x);
      return x;
    }

    final signals = <TrafficSignal>[];
    final slot = (end - start) / (level.signals + 1);
    for (var i = 0; i < level.signals; i++) {
      var x = start + slot * (i + 1) + (rng.nextDouble() - 0.5) * slot * 0.4;
      // Every signal is a chowk, and a chowk needs straight road around it.
      for (var d = 0.0; d < 200; d += 3) {
        if (track.straightAround(x + d, 18)) {
          x += d;
          break;
        }
        if (track.straightAround(x - d, 18)) {
          x -= d;
          break;
        }
      }
      if (x > end) continue;
      taken.add(x);
      signals.add(TrafficSignal(x, rng.nextDouble() * TrafficSignal.cycle));
    }

    int ourLane() => rng.nextInt(Road.lanes);
    int anyLane() => ourLane();

    final features = <RoadFeature>[
      for (var i = 0; i < level.breakers; i++) RoadFeature(FeatureKind.breaker, place(), 1.0),
      for (var i = 0; i < level.potholes; i++) RoadFeature(FeatureKind.pothole, place(18), 1.2, lane: anyLane()),
      for (var i = 0; i < level.mud; i++)
        RoadFeature(FeatureKind.mud, place(35, 22), 10 + rng.nextDouble() * 10, lane: ourLane()),
      for (var i = 0; i < level.works; i++)
        RoadFeature(FeatureKind.works, place(70, 60), 30 + rng.nextDouble() * 25, lane: ourLane()),
    ]..sort((a, b) => a.x.compareTo(b.x));

    final crossings = [for (var i = 0; i < level.crossings; i++) Crossing(place(30, 8))]
      ..sort((a, b) => a.x.compareTo(b.x));

    final kinds = kindsFor(level.cityId);
    final traffic = <TrafficSpawn>[];
    // Scripted moments only; the game keeps a steady background flow itself.
    final scripted = level.traffic ~/ 3;
    final gap = (level.length - 80) / max(1, scripted);
    for (var i = 0; i < scripted; i++) {
      final kind = kinds[rng.nextInt(kinds.length)];
      final nimble = kind == VehicleKind.car || kind == VehicleKind.motorbike;
      traffic.add(TrafficSpawn(
        kind: kind,
        trigger: 15 + gap * i + rng.nextDouble() * gap * 0.7,
        speed: kind.speed * (0.8 + rng.nextDouble() * 0.35),
        lane: ourLane(),
        cutIn: level.cutIns && nimble && rng.nextDouble() < 0.35,
      ));
    }

    return LevelLayout(features, signals, traffic, crossings, _pickups(level, rng, features));
  }

  /// Coin trails every few dozen metres, some weaving across lanes, plus a
  /// magnet and a lightning bolt now and then.
  static List<Pickup> _pickups(Level level, Random rng, List<RoadFeature> features) {
    bool closed(double x, int lane) =>
        features.any((f) => f.kind == FeatureKind.works && f.lane == lane && x > f.x - 6 && x < f.end + 6);

    final out = <Pickup>[];
    var x = 30.0 + rng.nextDouble() * 15;
    final end = level.length - 25;
    while (x < end - 25) {
      final count = 5 + rng.nextInt(5);
      var lane = rng.nextInt(Road.lanes);
      final weave = rng.nextDouble() < 0.35;
      final to = weave ? (lane + (lane == 0 ? 1 : (lane == Road.lanes - 1 ? -1 : (rng.nextBool() ? 1 : -1)))) : lane;
      for (var i = 0; i < count; i++) {
        final t = count == 1 ? 0.0 : i / (count - 1);
        final lateral = Road.laneCentre(lane) + (Road.laneCentre(to) - Road.laneCentre(lane)) * t;
        final at = x + i * 3.2;
        if (!closed(at, Road.laneAt(lateral))) out.add(Pickup(PickupKind.coin, at, lateral));
      }
      x += count * 3.2 + 18 + rng.nextDouble() * 26;
      lane = to;

      // Power-ups sit just after some trails.
      final roll = rng.nextDouble();
      final slot = Road.laneCentre(rng.nextInt(Road.lanes));
      if (roll < 0.16 && !closed(x - 8, Road.laneAt(slot))) {
        out.add(Pickup(PickupKind.magnet, x - 8, slot));
      } else if (roll < 0.30 && !closed(x - 8, Road.laneAt(slot))) {
        out.add(Pickup(PickupKind.bolt, x - 8, slot));
      }
    }
    return out;
  }

  static List<VehicleKind> kindsFor(String cityId) => switch (cityId) {
        'lahore' || 'multan' || 'peshawar' => const [
            VehicleKind.qingqi,
            VehicleKind.rickshaw,
            VehicleKind.car,
            VehicleKind.bicycle,
            VehicleKind.motorbike,
            VehicleKind.qingqi
          ],
        'karachi' => const [
            VehicleKind.bus,
            VehicleKind.rickshaw,
            VehicleKind.car,
            VehicleKind.truck,
            VehicleKind.motorbike,
            VehicleKind.qingqi
          ],
        'islamabad' => const [
            VehicleKind.car,
            VehicleKind.car,
            VehicleKind.bus,
            VehicleKind.motorbike,
            VehicleKind.bicycle
          ],
        _ => const [VehicleKind.car, VehicleKind.truck, VehicleKind.bus, VehicleKind.motorbike],
      };
}
