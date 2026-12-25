import 'package:flutter/material.dart';

/// A look for the whole game: background, board frame and the seven gem colours.
class GameTheme {
  final String id;
  final String name;
  final int price;
  final Color bg1, bg2, bg3;
  final Color frameTop, frameBottom, wellTop, wellBottom;
  final List<Color> gems; // exactly 7

  const GameTheme({
    required this.id,
    required this.name,
    required this.price,
    required this.bg1,
    required this.bg2,
    required this.bg3,
    required this.frameTop,
    required this.frameBottom,
    required this.wellTop,
    required this.wellBottom,
    required this.gems,
  });
}

const List<GameTheme> kThemes = [
  GameTheme(
    id: 'royal',
    name: 'Royal Gems',
    price: 0,
    bg1: Color(0xFF4262DC),
    bg2: Color(0xFF334DBB),
    bg3: Color(0xFF283E9E),
    frameTop: Color(0xFF1F2D75),
    frameBottom: Color(0xFF16215C),
    wellTop: Color(0xFF141C4F),
    wellBottom: Color(0xFF18225D),
    gems: [
      Color(0xFFF04444),
      Color(0xFFFF8E1C),
      Color(0xFFFFD01F),
      Color(0xFF36D95E),
      Color(0xFF27C7F5),
      Color(0xFF4677FF),
      Color(0xFFB354F7),
    ],
  ),
  GameTheme(
    id: 'candy',
    name: 'Candy Pop',
    price: 300,
    bg1: Color(0xFFE0569E),
    bg2: Color(0xFF8E3FB8),
    bg3: Color(0xFF3D1A6E),
    frameTop: Color(0xFFFF9BD2),
    frameBottom: Color(0xFFB04A9A),
    wellTop: Color(0xFF3F1A55),
    wellBottom: Color(0xFF52206A),
    gems: [Color(0xFFFF6B9A), Color(0xFFFFA45B), Color(0xFFFFE066), Color(0xFF7CE8A0), Color(0xFF6FD6FF), Color(0xFF8C9BFF), Color(0xFFD08CFF)],
  ),
  GameTheme(
    id: 'ocean',
    name: 'Deep Ocean',
    price: 500,
    bg1: Color(0xFF1E6FA8),
    bg2: Color(0xFF0F3F6E),
    bg3: Color(0xFF06203D),
    frameTop: Color(0xFF3FA9E0),
    frameBottom: Color(0xFF1B5C94),
    wellTop: Color(0xFF062844),
    wellBottom: Color(0xFF0A3356),
    gems: [Color(0xFFFF6F61), Color(0xFFFFB347), Color(0xFFFFE29A), Color(0xFF2EE6C5), Color(0xFF4DD9FF), Color(0xFF3A86FF), Color(0xFF9D7BFF)],
  ),
  GameTheme(
    id: 'neon',
    name: 'Neon Night',
    price: 800,
    bg1: Color(0xFF2A0F45),
    bg2: Color(0xFF12081F),
    bg3: Color(0xFF050208),
    frameTop: Color(0xFF7A2BFF),
    frameBottom: Color(0xFF2E0F66),
    wellTop: Color(0xFF07030F),
    wellBottom: Color(0xFF0D0619),
    gems: [Color(0xFFFF2E63), Color(0xFFFF9F1C), Color(0xFFF9F871), Color(0xFF39FF88), Color(0xFF08F7FE), Color(0xFF2D7BFF), Color(0xFFFE53BB)],
  ),
  GameTheme(
    id: 'sunset',
    name: 'Golden Sunset',
    price: 1000,
    bg1: Color(0xFFF26B3A),
    bg2: Color(0xFFA6335C),
    bg3: Color(0xFF3B1238),
    frameTop: Color(0xFFFFA36C),
    frameBottom: Color(0xFFB5485A),
    wellTop: Color(0xFF2A0E2A),
    wellBottom: Color(0xFF3A1438),
    gems: [Color(0xFFFF4D4D), Color(0xFFFF8C42), Color(0xFFFFD166), Color(0xFF06D6A0), Color(0xFF4CC9F0), Color(0xFF5E60CE), Color(0xFFC77DFF)],
  ),
];

GameTheme themeById(String id) => kThemes.firstWhere((t) => t.id == id, orElse: () => kThemes.first);
