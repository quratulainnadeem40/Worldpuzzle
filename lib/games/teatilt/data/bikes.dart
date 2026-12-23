import 'package:flutter/painting.dart';

/// The silhouette a bike is drawn with, from humble to heavy.
enum BikeShape { commuter, scooty, cargo, standard, naked, trail, cruiser, electric, sport, tourer }

/// Garage grouping that shows the player where they are on the ladder.
enum BikeTier {
  starter('Starter'),
  city('City'),
  pro('Pro'),
  heavy('Heavy');

  const BikeTier(this.label);
  final String label;
}

/// Bike tuning values are in metres and seconds.
class Bike {
  const Bike({
    required this.id,
    required this.name,
    required this.blurb,
    required this.price,
    required this.topSpeed,
    required this.acceleration,
    required this.braking,
    required this.suspension,
    required this.handling,
    required this.body,
    required this.trim,
    required this.shape,
    required this.tier,
    this.cc = 70,
    this.rank = 1,
    this.mudGrip = 0,
    this.extraTurbo = 0,
    this.perk,
  });

  final String id;
  final String name;
  final String blurb;
  final int price;

  /// m/s
  final double topSpeed;

  /// m/s² at full throttle
  final double acceleration;

  /// m/s² at full brake
  final double braking;

  /// 0..1, share of a bump that never reaches the tray
  final double suspension;

  /// Top sideways speed in m/s when changing lanes.
  final double handling;

  final Color body;
  final Color trim;
  final BikeShape shape;
  final BikeTier tier;

  /// Engine size, shown in the garage.
  final int cc;

  /// Darja (rank) needed before it can be bought.
  final int rank;

  /// 0..1, how much of the mud slowdown this bike ignores.
  final double mudGrip;

  /// Turbo charges on top of the usual one at the start of a ride.
  final int extraTurbo;

  /// One-line description of what makes this bike special.
  final String? perk;

  /// Normalised 0..1 values for the stat bars in the garage.
  double get speedStat => ((topSpeed - 12) / 18).clamp(0.1, 1.0);
  double get accelStat => ((acceleration - 2.5) / 4).clamp(0.1, 1.0);
  double get brakeStat => ((braking - 5) / 6).clamp(0.1, 1.0);
  double get handlingStat => ((handling - 3) / 4).clamp(0.1, 1.0);
  double get comfortStat => suspension.clamp(0.1, 1.0);
  int get topKmh => (topSpeed * 3.6).round();
  String get engine => cc == 0 ? 'Electric' : '${cc}cc';
}

abstract final class Bikes {
  static const sawari = Bike(
    id: 'sawari70',
    name: 'Rider 70',
    blurb: "Dad's old bike. Slow, honest, never quits.",
    price: 0,
    topSpeed: 17,
    acceleration: 3.2,
    braking: 7.0,
    suspension: 0.25,
    handling: 4.0,
    body: Color(0xFFB33A3A),
    trim: Color(0xFFD9D2C0),
    shape: BikeShape.commuter,
    tier: BikeTier.starter,
    cc: 70,
  );

  static const chotu = Bike(
    id: 'chotu',
    name: 'Mini Scooty',
    blurb: 'Tiny, nimble and cheap. Slips between buses like a cat.',
    price: 1200,
    rank: 1,
    topSpeed: 16,
    acceleration: 3.6,
    braking: 7.5,
    suspension: 0.2,
    handling: 5.8,
    body: Color(0xFF6FB7C9),
    trim: Color(0xFFF2F0EA),
    shape: BikeShape.scooty,
    tier: BikeTier.starter,
    cc: 100,
    perk: 'Best lane-changer in the city',
  );

  static const shehri = Bike(
    id: 'shehri125',
    name: 'City 125',
    blurb: 'Smoother engine, softer seat. A city favourite.',
    price: 2500,
    rank: 2,
    topSpeed: 20,
    acceleration: 3.8,
    braking: 8.0,
    suspension: 0.4,
    handling: 4.6,
    body: Color(0xFF1F4E8C),
    trim: Color(0xFFE6E6E6),
    shape: BikeShape.standard,
    tier: BikeTier.city,
    cc: 125,
  );

  static const loader = Bike(
    id: 'loader',
    name: 'Cargo Loader',
    blurb: 'Built for crates of chai. Heavy, steady, unbothered by bumps.',
    price: 3800,
    rank: 3,
    topSpeed: 17,
    acceleration: 3.0,
    braking: 8.5,
    suspension: 0.68,
    handling: 3.6,
    body: Color(0xFF6B5B3E),
    trim: Color(0xFFC9B48A),
    shape: BikeShape.cargo,
    tier: BikeTier.city,
    cc: 150,
    perk: 'Soaks up speed breakers',
  );

  static const ghazi = Bike(
    id: 'ghazi150',
    name: 'Ghazi 150',
    blurb: 'A sharp 150 street bike. Big brakes and real shocks.',
    price: 5500,
    rank: 4,
    topSpeed: 23,
    acceleration: 4.4,
    braking: 9.0,
    suspension: 0.55,
    handling: 5.2,
    body: Color(0xFF1F6B52),
    trim: Color(0xFFCFC6B0),
    shape: BikeShape.naked,
    tier: BikeTier.city,
    cc: 150,
  );

  static const pahari = Bike(
    id: 'pahari',
    name: 'Mountain Trail',
    blurb: 'Knobbly tyres and high mudguards. Made for the hills.',
    price: 8000,
    rank: 6,
    topSpeed: 21,
    acceleration: 4.2,
    braking: 8.5,
    suspension: 0.6,
    handling: 4.8,
    body: Color(0xFFC77D2E),
    trim: Color(0xFF2B2B33),
    shape: BikeShape.trail,
    tier: BikeTier.pro,
    cc: 250,
    mudGrip: 0.8,
    perk: 'Barely slows in mud',
  );

  static const rangeela = Bike(
    id: 'rangeela',
    name: 'Classic Chrome',
    blurb: 'Chrome, tassels and a horn that plays a tune. Pure style.',
    price: 11000,
    rank: 8,
    topSpeed: 22,
    acceleration: 4.0,
    braking: 8.5,
    suspension: 0.5,
    handling: 4.6,
    body: Color(0xFFB83A5B),
    trim: Color(0xFFF2C14E),
    shape: BikeShape.cruiser,
    tier: BikeTier.pro,
    cc: 350,
    extraTurbo: 1,
    perk: 'Starts every ride with an extra turbo',
  );

  static const toofan = Bike(
    id: 'toofan',
    name: 'Storm Electric',
    blurb: 'Silent and instant. Full pull from the first metre.',
    price: 15000,
    rank: 10,
    topSpeed: 24,
    acceleration: 5.6,
    braking: 9.5,
    suspension: 0.5,
    handling: 5.4,
    body: Color(0xFF2E3A59),
    trim: Color(0xFF7FE0D0),
    shape: BikeShape.electric,
    tier: BikeTier.pro,
    cc: 0,
    perk: 'Fastest pickup',
  );

  static const turbo250 = Bike(
    id: 'turbo250',
    name: 'Turbo 600 Superbike',
    blurb: 'A 600cc superbike with a chai tray bolted on. Breathtaking, and twitchy.',
    price: 22000,
    rank: 13,
    topSpeed: 30,
    acceleration: 6.2,
    braking: 10.5,
    suspension: 0.5,
    handling: 5.8,
    body: Color(0xFF111111),
    trim: Color(0xFFE0675A),
    shape: BikeShape.sport,
    tier: BikeTier.heavy,
    cc: 600,
    perk: 'Fastest bike in the game',
  );

  static const shahiSawari = Bike(
    id: 'shahi',
    name: 'Royal 1200 Tourer',
    blurb: '1200cc of chrome, gold and air suspension. The dream bike of every chaiwala.',
    price: 35000,
    rank: 17,
    topSpeed: 29,
    acceleration: 5.6,
    braking: 11.0,
    suspension: 0.85,
    handling: 5.4,
    body: Color(0xFF5C0F1E),
    trim: Color(0xFFD9A94A),
    shape: BikeShape.tourer,
    tier: BikeTier.heavy,
    cc: 1200,
    extraTurbo: 1,
    mudGrip: 0.4,
    perk: 'Smoothest ride, extra turbo, mud grip',
  );

  static const all = [sawari, chotu, shehri, loader, ghazi, pahari, rangeela, toofan, turbo250, shahiSawari];

  static Bike byId(String id) => all.firstWhere((b) => b.id == id, orElse: () => sawari);
}

/// Paint jobs any owned bike can wear. Index 0 keeps the factory colour.
abstract final class BikePaints {
  static const colours = <Color?>[
    null,
    Color(0xFFB33A3A),
    Color(0xFF1F4E8C),
    Color(0xFF1F6B52),
    Color(0xFF111111),
    Color(0xFFF2F0EA),
    Color(0xFFD9A94A),
    Color(0xFFB83A5B),
    Color(0xFF6FB7C9),
  ];
  static const names = ['Factory', 'Red', 'Blue', 'Green', 'Black', 'White', 'Gold', 'Pink', 'Sky'];
}

abstract final class TrayUpgrades {
  static const names = ['Stock tray', 'Rubber mat', 'Spring mount', 'Gimbal tray'];
  static const prices = [0, 600, 1500, 3200];
  static const extraDamping = [0.0, 0.05, 0.10, 0.16];

  static int get maxLevel => names.length - 1;
}
