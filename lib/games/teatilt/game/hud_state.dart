import 'level_layout.dart';

enum Tone { info, good, warn, bad }

class HudMessage {
  const HudMessage(this.text, this.tone, this.id);
  final String text;
  final Tone tone;

  /// New for every post so the same text twice still animates.
  final int id;
}

enum HazardKind { breaker, pothole, signal, crossing, mud, works, finish }

class Hazard {
  const Hazard(this.kind, this.metres, this.label);
  final HazardKind kind;
  final double metres;
  final String label;
}

/// Something on the route ahead, for the route strip.
class RouteMark {
  const RouteMark(this.kind, this.metres);
  final HazardKind kind;
  final double metres;
}

/// Immutable snapshot for the Flutter HUD, rebuilt a few times a second.
class HudState {
  const HudState({
    this.chai = 1,
    this.fills = const [],
    this.progress = 0,
    this.metresLeft = 0,
    this.speedKmh = 0,
    this.forward = 0,
    this.side = 0,
    this.combo = 0,
    this.nitro = 0,
    this.nitroActive = false,
    this.nitroLeft = 0,
    this.coins = 0,
    this.magnetLeft = 0,
    this.nearMisses = 0,
    this.message,
    this.signal,
    this.hazard,
    this.lesson,
    this.coach,
    this.route = const [],
  });

  final double chai;
  final List<double> fills;
  final double progress;
  final double metresLeft;
  final double speedKmh;

  /// Tea tilt, -1..1 on each axis.
  final double forward;
  final double side;
  final int combo;

  /// 0..1 turbo meter; usable when full.
  final double nitro;
  final bool nitroActive;

  /// 0..1 share of the current turbo still to burn.
  final double nitroLeft;
  final int coins;

  /// 0..1 magnet time remaining.
  final double magnetLeft;
  final int nearMisses;
  final HudMessage? message;
  final SignalLight? signal;
  final Hazard? hazard;

  /// The tutorial's current instruction, if any.
  final String? lesson;

  /// A first-time tip from Ustad ji, if one is showing.
  final String? coach;

  /// Upcoming things on the route, nearest first.
  final List<RouteMark> route;
}
