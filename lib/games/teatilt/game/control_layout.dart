import 'dart:ui';

/// The on-screen controls the player can move and resize.
enum ControlPad {
  left('Steer left'),
  right('Steer right'),
  brake('Brake'),
  race('Race'),
  turbo('Turbo');

  const ControlPad(this.label);
  final String label;
}

class PadSlot {
  const PadSlot(this.position, this.scale);

  /// Centre of the pad as a fraction of the controls area (0..1 each way).
  final Offset position;

  /// 0.7 .. 1.5 times the default size.
  final double scale;

  PadSlot copyWith({Offset? position, double? scale}) => PadSlot(position ?? this.position, scale ?? this.scale);

  Map<String, double> toJson() => {'x': position.dx, 'y': position.dy, 's': scale};

  static PadSlot? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final x = (raw['x'] as num?)?.toDouble();
    final y = (raw['y'] as num?)?.toDouble();
    final s = (raw['s'] as num?)?.toDouble();
    if (x == null || y == null || s == null) return null;
    return PadSlot(Offset(x.clamp(0, 1), y.clamp(0, 1)), s.clamp(0.7, 1.5));
  }
}

/// Where every pad sits and how see-through the controls are.
class ControlLayout {
  const ControlLayout(this.slots, {this.opacity = 0.88});

  final Map<ControlPad, PadSlot> slots;
  final double opacity;

  /// Steering under the left thumb, Race under the right thumb with Brake
  /// just above it, so the right thumb rolls from one pedal to the other
  /// while the left one steers. Turbo sits beside Race.
  static const standard = ControlLayout({
    ControlPad.left: PadSlot(Offset(0.12, 0.84), 1),
    ControlPad.right: PadSlot(Offset(0.36, 0.84), 1),
    ControlPad.race: PadSlot(Offset(0.87, 0.8), 1),
    ControlPad.brake: PadSlot(Offset(0.87, 0.38), 0.9),
    ControlPad.turbo: PadSlot(Offset(0.63, 0.86), 0.85),
  });

  /// Bumped whenever [standard] changes, so every player gets the new
  /// default once; they can then move the buttons wherever they like.
  static const version = 3;

  PadSlot operator [](ControlPad pad) => slots[pad] ?? standard.slots[pad]!;

  ControlLayout withSlot(ControlPad pad, PadSlot slot) => ControlLayout({...slots, pad: slot}, opacity: opacity);

  ControlLayout withOpacity(double value) => ControlLayout(slots, opacity: value.clamp(0.3, 1.0));

  /// Swaps sides for left-handed players.
  ControlLayout mirrored() => ControlLayout(
        {
          for (final e in slots.entries)
            e.key: e.value.copyWith(position: Offset(1 - e.value.position.dx, e.value.position.dy)),
        },
        opacity: opacity,
      );

  Map<String, Object> toJson() => {
        'v': version,
        'opacity': opacity,
        for (final e in slots.entries) e.key.name: e.value.toJson(),
      };

  static ControlLayout fromJson(Object? raw) {
    if (raw is! Map || raw['v'] != version) return standard;
    final slots = <ControlPad, PadSlot>{};
    for (final pad in ControlPad.values) {
      slots[pad] = PadSlot.fromJson(raw[pad.name]) ?? standard.slots[pad]!;
    }
    final opacity = (raw['opacity'] as num?)?.toDouble() ?? 0.88;
    return ControlLayout(slots, opacity: opacity.clamp(0.3, 1.0));
  }
}
