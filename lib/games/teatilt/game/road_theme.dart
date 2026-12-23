import 'dart:ui';

import '../data/cities.dart';

/// What lines the road.
enum Scenery { shops, palms, trees, tiles, stalls, rocks, pines, houses, fields }

/// Water alongside the road: Karachi's sea or a city canal.
enum Water { none, sea, canal }

/// One neighbourhood of a city. Levels take turns through a city's areas,
/// so level 1, 2, 3 and 4 of Lahore each ride through a different part of
/// town.
class Area {
  const Area(this.name, this.scenery, this.verge, this.colours, {this.water = Water.none});

  final String name;
  final Scenery scenery;
  final Color verge;
  final List<Color> colours;
  final Water water;
}

/// The look of the street on one level: the city's tarmac and walls, and
/// the level's own area beside them.
class RoadTheme {
  const RoadTheme({
    required this.tarmac,
    required this.wallFace,
    required this.wallTop,
    required this.accent,
    required this.area,
    this.lines = const Color(0xFFF2E9D8),
  });

  final Color tarmac;
  final Color wallFace;
  final Color wallTop;
  final Color accent;
  final Area area;
  final Color lines;

  Color get verge => area.verge;
  Scenery get scenery => area.scenery;
  List<Color> get sceneryColours => area.colours;
  Water get water => area.water;

  /// Water runs along the right-hand side.
  bool get hasWater => water != Water.none;

  static const _brick = [Color(0xFFD64545), Color(0xFF2E7D5B), Color(0xFFE9A23B), Color(0xFF3567A8)];
  static const _greens = [Color(0xFF2E6B2E), Color(0xFF3D8A3A), Color(0xFF5DA347)];
  static const _roofs = [Color(0xFFC9B79C), Color(0xFFB8A48A), Color(0xFFD8CBB4), Color(0xFF9C8B78)];
  static const _crops = [Color(0xFF6E9E3A), Color(0xFFB5A642), Color(0xFF4F8A35)];

  static const _cities = <String, (Color, Color, Color, List<Color>, List<Area>)>{
    'lahore': (
      Color(0xFF4A4550),
      Color(0xFFB0563C),
      Color(0xFFD9825F),
      [Color(0xFFF2E9D8), Color(0xFFE9C23B), Color(0xFF2E7D5B)],
      [
        Area('Anarkali bazaar', Scenery.shops, Color(0xFF8A4A36), _brick),
        Area('Canal road', Scenery.trees, Color(0xFF4F7A3A), _greens, water: Water.canal),
        Area('Walled city', Scenery.houses, Color(0xFF7A4A3A),
            [Color(0xFFB0563C), Color(0xFFC9846A), Color(0xFF9C5A44)]),
        Area('Jilani park', Scenery.trees, Color(0xFF557F3C), _greens),
      ],
    ),
    'karachi': (
      Color(0xFF3F4148),
      Color(0xFFCFC8BC),
      Color(0xFFE9E3D6),
      [Color(0xFFB83A3A), Color(0xFF1F6FA8), Color(0xFF2A2A2A)],
      [
        Area('Shahrah-e-Faisal', Scenery.palms, Color(0xFFCDB48A), [Color(0xFF2F7A3A), Color(0xFF3F8F45)]),
        Area('Sea view', Scenery.palms, Color(0xFFE2CFA4), [Color(0xFF2F7A3A), Color(0xFF3F8F45)], water: Water.sea),
        Area('Saddar', Scenery.shops, Color(0xFF8C7F6E), _brick),
        Area('Gulshan blocks', Scenery.houses, Color(0xFFB9AE9A), _roofs),
      ],
    ),
    'islamabad': (
      Color(0xFF34343C),
      Color(0xFFDCDCD6),
      Color(0xFFF2F2EE),
      [Color(0xFFE9C23B), Color(0xFF2A2A2A), Color(0xFF1F6FA8)],
      [
        Area('Margalla avenue', Scenery.trees, Color(0xFF4F7F3A), _greens),
        Area('F-sector homes', Scenery.houses, Color(0xFF5E8A46), _roofs),
        Area('Rawal lake road', Scenery.trees, Color(0xFF4A7A3E), _greens, water: Water.canal),
        Area('Shakarparian hills', Scenery.pines, Color(0xFF466E3A), [Color(0xFF2A5E34), Color(0xFF356B3C)]),
      ],
    ),
    'multan': (
      Color(0xFF4D4744),
      Color(0xFFF1EEE6),
      Color(0xFF2B6CB0),
      [Color(0xFF2B6CB0), Color(0xFF1B9AA0), Color(0xFF7A3B9A)],
      [
        Area('Shrine road', Scenery.tiles, Color(0xFFD2B48C), [Color(0xFF2B6CB0), Color(0xFF1B9AA0)]),
        Area('Mango orchards', Scenery.trees, Color(0xFF8A9A4A), [Color(0xFF3D7A2E), Color(0xFF4F8A35)]),
        Area('Hussain Agahi bazaar', Scenery.shops, Color(0xFFB89A70), _brick),
        Area('Cotton fields', Scenery.fields, Color(0xFFC2A878), _crops),
      ],
    ),
    'peshawar': (
      Color(0xFF4A433C),
      Color(0xFFA8875E),
      Color(0xFFC9A877),
      [Color(0xFF6B2E2E), Color(0xFF2E5E3A), Color(0xFFE9C23B)],
      [
        Area('Qissa Khwani', Scenery.stalls, Color(0xFF8C6E4E),
            [Color(0xFFE2702F), Color(0xFFC9302C), Color(0xFF8DB33A), Color(0xFFE9C23B)]),
        Area('Old city lanes', Scenery.houses, Color(0xFF7E6448),
            [Color(0xFFA8875E), Color(0xFFBFA078), Color(0xFF8C6E4E)]),
        Area('Karkhano market', Scenery.shops, Color(0xFF8A7558), _brick),
        Area('University road', Scenery.trees, Color(0xFF6E7A44), _greens),
      ],
    ),
    'quetta': (
      Color(0xFF45434A),
      Color(0xFFBDB4A6),
      Color(0xFFD7CFC2),
      [Color(0xFFB83A3A), Color(0xFF5B4A8A), Color(0xFF2A2A2A)],
      [
        Area('Hanna road', Scenery.rocks, Color(0xFF9C8B78), [Color(0xFF7D6E5E), Color(0xFF948472), Color(0xFF6A5C4E)]),
        Area('Apple orchards', Scenery.trees, Color(0xFF8C8A62), [Color(0xFF4F7A35), Color(0xFF6A8A3A)]),
        Area('Liaquat bazaar', Scenery.stalls, Color(0xFF8E8070),
            [Color(0xFFC9302C), Color(0xFFE9A23B), Color(0xFF8DB33A), Color(0xFFE2702F)]),
        Area('Mud-brick homes', Scenery.houses, Color(0xFFA0907A),
            [Color(0xFFB8A48A), Color(0xFF9C8B78), Color(0xFFC9B79C)]),
      ],
    ),
    'murree': (
      Color(0xFF2F3036),
      Color(0xFFB9BDB8),
      Color(0xFFE8ECEA),
      [Color(0xFFE9C23B), Color(0xFFB83A3A), Color(0xFFF2F2EE)],
      [
        Area('Pine forest', Scenery.pines, Color(0xFF3E5E3A), [Color(0xFF1F4A2A), Color(0xFF2A5E34)]),
        Area('Mall road', Scenery.shops, Color(0xFF6A6A66), _brick),
        Area('Hill cottages', Scenery.houses, Color(0xFF4A6A42),
            [Color(0xFFB83A3A), Color(0xFF3567A8), Color(0xFF2E7D5B)]),
        Area('Patriata slopes', Scenery.rocks, Color(0xFF5E6E58),
            [Color(0xFF8A8C86), Color(0xFF9EA19A), Color(0xFF76786F)]),
      ],
    ),
  };

  static RoadTheme of(Level level) {
    final city = _cities[level.cityId] ?? _cities['lahore']!;
    final (tarmac, wallFace, wallTop, accents, areas) = city;
    // Karachi's seaside levels ride along the sea; every other level takes
    // the next inland area in turn.
    final inland = areas.where((a) => a.water != Water.sea).toList();
    var area = inland[(level.number - 1) % inland.length];
    if (level.seaside) area = areas.firstWhere((a) => a.water == Water.sea, orElse: () => area);
    if (level.tutorial) area = areas.first;
    final shift = ((level.number % 3) - 1) * 0.05;
    return RoadTheme(
      tarmac: _shade(tarmac, shift),
      wallFace: wallFace,
      wallTop: wallTop,
      accent: accents[level.number % accents.length],
      area: area,
    );
  }

  static Color _shade(Color c, double amount) =>
      amount >= 0 ? Color.lerp(c, const Color(0xFFFFFFFF), amount)! : Color.lerp(c, const Color(0xFF000000), -amount)!;
}
