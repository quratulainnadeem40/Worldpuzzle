import 'dart:math';

import 'package:flutter/material.dart';

import 'cups.dart';

enum Weather {
  sunny('Sunny', Icons.wb_sunny_outlined),
  rainy('Rain', Icons.water_drop_outlined),
  foggy('Fog', Icons.cloud_outlined),
  windy('Windy', Icons.air),
  night('Night', Icons.nightlight_outlined);

  const Weather(this.label, this.icon);
  final String label;
  final IconData icon;

  String get hint => switch (this) {
        Weather.sunny => 'Clear roads. Watch the traffic.',
        Weather.rainy => 'Wet road: brakes grip less, plan your stops early.',
        Weather.foggy => 'Fog hides what is ahead. Ride slow.',
        Weather.windy => 'Gusts push the tea around even when you ride straight.',
        Weather.night => 'Dark streets. Signals and headlights only.',
      };
}

/// How the roadside is drawn.
enum Skyline { fort, coastal, modern, hills }

/// Each city's landmark masjid, used across the app's artwork.
enum MasjidStyle {
  /// Badshahi: red sandstone, three marble domes, four minarets.
  badshahi,

  /// Faisal: a tent-like hall between four pencil minarets.
  faisal,

  /// One great white dome flanked by two minarets.
  whiteDome,

  /// Shah Rukn-e-Alam: an octagonal brick tower under a dome.
  octagon,

  /// Mahabat Khan: white facade, three domes, two tall minarets.
  mahabat,

  /// A small hill mosque with a green roof.
  hill,
}

class City {
  const City({
    required this.id,
    required this.name,
    required this.tagline,
    required this.starsToUnlock,
    required this.skyline,
    required this.masjid,
    required this.landmark,
    required this.skyTop,
    required this.skyBottom,
    required this.near,
    required this.levels,
  });

  final String id;
  final String name;
  final String tagline;
  final int starsToUnlock;
  final Skyline skyline;
  final MasjidStyle masjid;

  /// Name of the masjid shown on the city card.
  final String landmark;
  final Color skyTop;
  final Color skyBottom;
  final Color near;
  final List<Level> levels;
}

class Level {
  const Level({
    required this.cityId,
    required this.number,
    required this.title,
    required this.length,
    required this.weather,
    required this.cup,
    required this.cupCount,
    required this.traffic,
    required this.signals,
    required this.breakers,
    required this.potholes,
    required this.mud,
    required this.crossings,
    required this.reward,
    this.works = 0,
    this.oncoming = true,
    this.cutIns = true,
    this.global = 0,
    this.royal = false,
    this.tutorial = false,
    this.endless = false,
  });

  final String cityId;
  final int number;
  final String title;

  /// Delivery distance in metres.
  final double length;
  final Weather weather;
  final CupType cup;
  final int cupCount;

  /// Overall traffic density; more means a busier street.
  final int traffic;
  final int signals;
  final int breakers;
  final int potholes;
  final int mud;
  final int crossings;

  /// Construction zones that close one lane.
  final int works;
  final bool oncoming;
  final bool cutIns;
  final int reward;

  /// 1-based position in the whole campaign, used to pace new ideas.
  final int global;

  /// Shahi Farman orders ask for a fuller tray before they give stars.
  final bool royal;

  /// The guided first ride. Never fails and earns no stars.
  final bool tutorial;

  /// Endless procedural stage beyond the 84 campaign orders.
  final bool endless;

  String get id => endless ? 'endless-$global' : '$cityId-$number';

  /// The ride only ends early when the cups are as good as empty.
  double get passMark => tutorial ? 0 : 0.02;

  /// Chai needed for two and for three stars. Any chai at all earns one.
  double get twoStarMark => royal ? 0.70 : 0.50;
  double get threeStarMark => royal ? 0.95 : 0.85;
  bool get seaside => cityId == 'karachi' && const {3, 5, 7, 11}.contains(number);

  /// Stable seed so a level always lays out the same way.
  int get seed {
    var h = 0x811c9dc5;
    for (final unit in id.codeUnits) {
      h = ((h ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return h;
  }
}

/// Builds every level from its place in the campaign. Each new idea shows up
/// on its own level first, so players learn one thing at a time:
///
///  1 breakers · 2 potholes · 3 signals · 4 crossings · 5 oncoming traffic
///  6 first Shahi Farman · 7 cut-ins · 8 night · 9 mud & rain · 10 wind
///  11 construction · then everything, steadily harder.
Level _level(String cityId, int number, String title, int g, {List<Weather> weathers = const [Weather.sunny]}) {
  final royal = number == 6 || number == 12;

  Weather weather;
  if (g < 8) {
    weather = Weather.sunny;
  } else if (g == 8) {
    weather = Weather.night;
  } else if (g == 9) {
    weather = Weather.rainy;
  } else if (g == 10) {
    weather = Weather.windy;
  } else {
    weather = weathers[(number + g) % weathers.length];
  }

  final cup = royal
      ? Cups.ceramic
      : switch (g) {
          <= 3 => Cups.steel,
          <= 8 => Cups.normal,
          <= 14 => Cups.matka,
          <= 24 => [Cups.normal, Cups.glass, Cups.matka][g % 3],
          _ => [Cups.glass, Cups.karak, Cups.matka, Cups.normal][g % 4],
        };

  int after(int from, int count) => g >= from ? count : 0;

  return Level(
    cityId: cityId,
    number: number,
    title: title,
    global: g,
    length: min(2200, 520 + g * 24).toDouble(),
    weather: weather,
    cup: cup,
    cupCount: min(5, 2 + g ~/ 14),
    traffic: 4 + min(g, 60),
    breakers: 2 + min(g, 60) ~/ 8,
    potholes: after(2, 1 + min(g, 60) ~/ 10),
    signals: after(3, 1 + g ~/ 10),
    crossings: after(4, 1 + g ~/ 12),
    mud: after(9, 1 + (cityId == 'murree' ? 2 : 0) + g ~/ 20),
    works: after(11, 1 + g ~/ 18),
    oncoming: g >= 5,
    cutIns: g >= 7,
    reward: ((80 + g * 12) * (royal ? 2.5 : 1)).round(),
    royal: royal,
  );
}

List<Level> _city(String id, int firstGlobal, List<String> names, List<Weather> weathers) => [
      for (var i = 0; i < names.length; i++) _level(id, i + 1, names[i], firstGlobal + i, weathers: weathers),
    ];

abstract final class Cities {
  static final lahore = City(
    id: 'lahore',
    name: 'Lahore',
    tagline: 'Bazaars, food streets and the old city',
    landmark: 'Badshahi Masjid',
    starsToUnlock: 0,
    skyline: Skyline.fort,
    masjid: MasjidStyle.badshahi,
    skyTop: const Color(0xFFF2B872),
    skyBottom: const Color(0xFFF7D9A6),
    near: const Color(0xFF8E3B2A),
    levels: _city('lahore', 1, const [
      'Anarkali Bazaar',
      'Mall Road',
      'Food Street',
      'Liberty Market',
      'Old City',
      'Lahore Fort',
      'Gulberg Main',
      'Ichhra Bazaar',
      'Model Town Link',
      'Data Darbar Chowk',
      'Canal Road',
      'Badshahi Masjid',
    ], const [
      Weather.sunny,
      Weather.night,
      Weather.rainy,
      Weather.sunny
    ]),
  );

  static final karachi = City(
    id: 'karachi',
    name: 'Karachi',
    tagline: 'Fast roads, sea breeze, no mercy',
    landmark: 'Masjid-e-Tooba',
    starsToUnlock: 16,
    skyline: Skyline.coastal,
    masjid: MasjidStyle.whiteDome,
    skyTop: const Color(0xFF8FC3D9),
    skyBottom: const Color(0xFFE8D9B5),
    near: const Color(0xFF3F5462),
    levels: _city('karachi', 13, const [
      'Saddar',
      'Burns Road',
      'Sea View',
      'Tariq Road',
      'Boat Basin',
      'Mazar-e-Quaid',
      'Clifton Bridge',
      'Empress Market',
      'Shahrah-e-Faisal',
      'Bahadurabad',
      'Do Darya',
      'Masjid-e-Tooba',
    ], const [
      Weather.sunny,
      Weather.windy,
      Weather.night,
      Weather.windy
    ]),
  );

  static final islamabad = City(
    id: 'islamabad',
    name: 'Islamabad',
    tagline: 'Wide avenues, strict signals',
    landmark: 'Faisal Masjid',
    starsToUnlock: 40,
    skyline: Skyline.modern,
    masjid: MasjidStyle.faisal,
    skyTop: const Color(0xFFA9CFE0),
    skyBottom: const Color(0xFFDCEBD8),
    near: const Color(0xFF3E6B53),
    levels: _city('islamabad', 25, const [
      'F-7 Markaz',
      'Blue Area',
      'Margalla Road',
      'Kohsar Market',
      'Jinnah Avenue',
      'Pakistan Monument',
      'Aabpara',
      'F-6 Supermarket',
      'Srinagar Highway',
      'Lake View',
      'Pir Sohawa',
      'Faisal Masjid',
    ], const [
      Weather.sunny,
      Weather.rainy,
      Weather.foggy,
      Weather.night
    ]),
  );

  static final multan = City(
    id: 'multan',
    name: 'Multan',
    tagline: 'City of saints, heat and blue tiles',
    landmark: 'Shah Rukn-e-Alam',
    starsToUnlock: 64,
    skyline: Skyline.fort,
    masjid: MasjidStyle.octagon,
    skyTop: const Color(0xFFF0C27A),
    skyBottom: const Color(0xFFF6E2B8),
    near: const Color(0xFF9C5B2E),
    levels: _city('multan', 37, const [
      'Hussain Agahi',
      'Ghanta Ghar',
      'Bohar Gate',
      'Cantt Bazaar',
      'Nishtar Road',
      'Qila Kohna',
      'Bosan Road',
      'Chowk Kumharan',
      'Gulgasht',
      'Shah Shams',
      'Northern Bypass',
      'Shah Rukn-e-Alam',
    ], const [
      Weather.sunny,
      Weather.windy,
      Weather.sunny,
      Weather.night
    ]),
  );

  static final peshawar = City(
    id: 'peshawar',
    name: 'Peshawar',
    tagline: 'Old bazaars and the busiest chowks',
    landmark: 'Mahabat Khan Masjid',
    starsToUnlock: 88,
    skyline: Skyline.fort,
    masjid: MasjidStyle.mahabat,
    skyTop: const Color(0xFFE6C9A0),
    skyBottom: const Color(0xFFF2E4CC),
    near: const Color(0xFF7A5A3C),
    levels: _city('peshawar', 49, const [
      'Qissa Khwani',
      'Chowk Yadgar',
      'Saddar Peshawar',
      'University Road',
      'Namak Mandi',
      'Bala Hisar',
      'Karkhano Market',
      'Hayatabad',
      'Ring Road',
      'Sethi House',
      'Jamrud Road',
      'Mahabat Khan Masjid',
    ], const [
      Weather.sunny,
      Weather.night,
      Weather.rainy,
      Weather.windy
    ]),
  );

  static final quetta = City(
    id: 'quetta',
    name: 'Quetta',
    tagline: 'Cold winds and mountain roads',
    landmark: 'Quetta Jamia Masjid',
    starsToUnlock: 112,
    skyline: Skyline.hills,
    masjid: MasjidStyle.whiteDome,
    skyTop: const Color(0xFFB9C7D6),
    skyBottom: const Color(0xFFE6E2D6),
    near: const Color(0xFF6B6255),
    levels: _city('quetta', 61, const [
      'Jinnah Road',
      'Liaquat Bazaar',
      'Hanna Lake',
      'Sariab Road',
      'Spinny Road',
      'Askari Park',
      'Airport Road',
      'Urak Valley',
      'Brewery Road',
      'Zarghoon Road',
      'Kirani Road',
      'Jamia Masjid',
    ], const [
      Weather.windy,
      Weather.foggy,
      Weather.sunny,
      Weather.night
    ]),
  );

  static final murree = City(
    id: 'murree',
    name: 'Murree',
    tagline: 'Steep, foggy and slippery',
    landmark: 'Hill Masjid, Mall Road',
    starsToUnlock: 136,
    skyline: Skyline.hills,
    masjid: MasjidStyle.hill,
    skyTop: const Color(0xFFC7D3D9),
    skyBottom: const Color(0xFFEDEFEA),
    near: const Color(0xFF4F6B5C),
    levels: _city('murree', 73, const [
      'Mall Road Murree',
      'Kashmir Point',
      'Pindi Point',
      'Patriata',
      'Bhurban',
      'Nathia Gali',
      'Ghora Gali',
      'Changla Gali',
      'Dunga Gali',
      'Khanspur',
      'Ayubia',
      'Ayubia Summit',
    ], const [
      Weather.foggy,
      Weather.rainy,
      Weather.foggy,
      Weather.night,
      Weather.windy
    ]),
  );

  static final all = [lahore, karachi, islamabad, multan, peshawar, quetta, murree];

  static City byId(String id) => all.firstWhere((c) => c.id == id);

  static Level level(String levelId) {
    final parts = levelId.split('-');
    if (parts.first == 'endless') {
      return levelForGlobal(int.parse(parts.last));
    }
    final city = byId(parts.first);
    return city.levels[int.parse(parts.last) - 1];
  }

  static Iterable<Level> get allLevels => all.expand((c) => c.levels);

  /// Returns campaign level 1..84 or an endless progressive level for 85+.
  /// Complexity and difficulty keep climbing as [globalNumber] increases.
  static Level levelForGlobal(int globalNumber) {
    if (globalNumber <= 0) return tutorial;
    final campaign = allLevels.toList();
    if (globalNumber <= campaign.length) {
      return campaign[globalNumber - 1];
    }

    final extra = globalNumber - campaign.length;
    final cycleCity = all[(extra - 1) % all.length];
    const hardWeathers = [
      Weather.rainy,
      Weather.foggy,
      Weather.windy,
      Weather.night,
      Weather.sunny,
    ];
    final weather = hardWeathers[(globalNumber * 3 + extra) % hardWeathers.length];
    final royal = extra % 5 == 0;
    const cups = [Cups.glass, Cups.karak, Cups.matka, Cups.normal];
    final cup = royal ? Cups.ceramic : cups[globalNumber % cups.length];

    return Level(
      cityId: cycleCity.id,
      number: globalNumber,
      title: 'Endless #$extra · ${cycleCity.name}',
      global: globalNumber,
      length: min(3400, 2240 + extra * 35).toDouble(),
      weather: weather,
      cup: cup,
      cupCount: min(6, 4 + extra ~/ 12),
      traffic: min(140, 66 + extra * 2),
      signals: min(18, 9 + extra ~/ 5),
      breakers: min(24, 10 + extra ~/ 3),
      potholes: min(26, 8 + extra ~/ 3),
      mud: min(14, 7 + extra ~/ 6),
      crossings: min(18, 8 + extra ~/ 5),
      works: min(12, 5 + extra ~/ 7),
      oncoming: true,
      cutIns: true,
      reward: ((80 + globalNumber * 12) * (royal ? 2.5 : 1)).round(),
      royal: royal,
      endless: true,
    );
  }

  /// Ustad ki Class: the road is built step by step by the tutorial itself.
  static const tutorial = Level(
    cityId: 'lahore',
    number: 0,
    title: 'Riding School',
    length: 2000,
    weather: Weather.sunny,
    cup: Cups.steel,
    cupCount: 2,
    traffic: 0,
    signals: 0,
    breakers: 0,
    potholes: 0,
    mud: 0,
    crossings: 0,
    reward: 150,
    tutorial: true,
  );
}
