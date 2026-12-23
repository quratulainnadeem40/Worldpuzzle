enum ControlScheme {
  buttons('Buttons', 'Steering buttons on the left, Race with Brake above it on the right.'),
  tilt('Tilt', 'Tilt the phone to steer. Race and Brake on the right.');

  const ControlScheme(this.label, this.description);
  final String label;
  final String description;

  /// How the tutorial tells you to change lanes.
  String get steerHint => switch (this) {
        ControlScheme.buttons => 'Press ◀ or ▶ to change lanes',
        ControlScheme.tilt => 'Tilt the phone left or right to change lanes',
      };

  static ControlScheme byName(String? name) =>
      values.firstWhere((s) => s.name == name, orElse: () => ControlScheme.buttons);
}

/// What the player's hands are doing right now. Written by the Flutter
/// control widgets, read by the simulation every frame.
class RideInput {
  /// 0..1 accelerator.
  double race = 0;
  bool brake = false;

  /// -1 (left) .. 1 (right), used by buttons and tilt.
  double steer = 0;

  /// A lane to steer to, or null when steering freely.
  int? targetLane;

  /// Where on the road tilt steering wants the bike, in metres from the
  /// centre. Holding the phone level keeps the bike in the middle lane.
  double? targetLateral;

  bool _nitroRequested = false;

  void requestNitro() => _nitroRequested = true;

  /// Returns true once per press.
  bool takeNitro() {
    final requested = _nitroRequested;
    _nitroRequested = false;
    return requested;
  }

  void release() {
    race = 0;
    brake = false;
    steer = 0;
    targetLateral = null;
    _nitroRequested = false;
  }
}
