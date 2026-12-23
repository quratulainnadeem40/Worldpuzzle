import 'dart:math';

import '../../data/cups.dart';

/// One cup of tea. The liquid surface tilts on two axes: [forward] (from
/// throttle and brakes) and [side] (from steering). Each axis is a damped
/// pendulum; tea goes over the rim when the combined tilt is too steep.
class Cup {
  Cup(this.sensitivity);

  /// Small per-cup variation so identical cups never move in lockstep.
  final double sensitivity;

  double forward = 0;
  double forwardVelocity = 0;
  double side = 0;
  double sideVelocity = 0;
  double fill = 1;

  double get tilt => sqrt(forward * forward + side * side);
}

class TeaTray {
  TeaTray({
    required this.cupType,
    required int count,
    double extraDamping = 0,
    Random? random,
  })  : _random = random ?? Random(),
        _damping = cupType.damping + extraDamping {
    cups = List.generate(
      count,
      (i) => Cup(cupType.sensitivity * (0.9 + _random.nextDouble() * 0.2)),
    );
  }

  static const _omega = 2 * pi * 1.4;
  static const _stiffness = _omega * _omega;

  /// m/s² to angular push. Steady 3 m/s² sits at about half a normal rim.
  static const _push = 4.6;

  /// Sideways forces reach the tray through the rider's body and the bike's
  /// lean, so only part of the lateral acceleration gets to the tea.
  static const _sideShare = 0.2;

  final CupType cupType;
  final Random _random;
  final double _damping;
  late final List<Cup> cups;

  /// Tea lost during the last [step], as a share of the full tray.
  double lastSpill = 0;

  double get chai => cups.fold<double>(0, (s, c) => s + c.fill) / cups.length;

  /// -1..1 on each axis: how close the average cup is to its rim.
  /// Negative forward = leaning back (accelerating).
  double get forwardBalance => _avg((c) => c.forward);
  double get sideBalance => _avg((c) => c.side);

  double _avg(double Function(Cup) pick) {
    final mean = cups.fold<double>(0, (s, c) => s + pick(c)) / cups.length;
    return (mean / cupType.lip).clamp(-1.0, 1.0);
  }

  double _rimFor(Cup c) => cupType.lip * (1 + (1 - c.fill) * 3);

  /// [accel] forward acceleration, [lateral] sideways acceleration and
  /// [disturbance] random push from wind or a rough road, all in m/s².
  void step(
    double dt, {
    required double accel,
    double lateral = 0,
    double disturbance = 0,
  }) {
    final damping = 2 * _damping * _omega;
    var spilled = 0.0;

    for (final cup in cups) {
      final f = -(accel + disturbance) * _push * cup.sensitivity;
      cup.forwardVelocity += (-_stiffness * cup.forward - damping * cup.forwardVelocity + f) * dt;
      cup.forward += cup.forwardVelocity * dt;

      final s = -(lateral * _sideShare + disturbance * 0.5) * _push * cup.sensitivity;
      cup.sideVelocity += (-_stiffness * cup.side - damping * cup.sideVelocity + s) * dt;
      cup.side += cup.sideVelocity * dt;

      final over = cup.tilt - _rimFor(cup);
      if (over > 0 && cup.fill > 0) {
        final loss = min(cup.fill, over * 0.9 * dt + 0.0015);
        cup.fill -= loss;
        spilled += loss;
        cup.forwardVelocity *= 0.92;
        cup.sideVelocity *= 0.92;
      }
    }
    lastSpill = spilled / cups.length;
  }

  /// A jolt from a speed breaker or pothole. [speed] in m/s, [severity]
  /// about 1 for a breaker, more for a pothole, [suspension] 0..1.
  void bump(double speed, double severity, double suspension, {bool splash = true}) {
    final soak = 1 - suspension;
    for (final cup in cups) {
      final dir = _random.nextBool() ? 1 : -1;
      cup.forwardVelocity += dir * speed * 0.55 * severity * soak * cup.sensitivity;
      cup.sideVelocity += (_random.nextDouble() - 0.5) * speed * 0.3 * severity * soak;
      // Above walking pace the vertical jolt splashes tea out regardless.
      if (splash) {
        final loss = max(0.0, speed - 4) * 0.012 * severity * soak * cup.sensitivity;
        cup.fill = max(0, cup.fill - loss);
      }
    }
  }

  /// A collision: big slosh and a guaranteed loss. [force] 1 = normal hit.
  void crash([double force = 1]) {
    for (final cup in cups) {
      cup.forwardVelocity += (_random.nextBool() ? 1 : -1) * 4 * force;
      cup.sideVelocity += (_random.nextBool() ? 1 : -1) * 3 * force;
      cup.fill = max(0, cup.fill - (0.08 + _random.nextDouble() * 0.08) * force);
    }
  }
}
