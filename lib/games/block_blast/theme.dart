import 'package:flutter/material.dart';

import 'game/themes.dart';
import 'services/storage.dart';

/// Block Blast 3D theme: deep royal blue night, seven gem colours, gold for score.
class P {
  /// The theme picked in the shop.
  static GameTheme get th => themeById(Store.themeId);

  // Background (changes with the theme)
  static Color get bg1 => th.bg1;
  static Color get bg2 => th.bg2;
  static Color get bg3 => th.bg3;

  static RadialGradient get background => RadialGradient(
        center: const Alignment(0, -1.1),
        radius: 1.5,
        colors: [bg1, bg2, bg3],
        stops: const [0, 0.45, 1],
      );

  // Board frame (changes with the theme)
  static Color get frameTop => th.frameTop;
  static Color get frameBottom => th.frameBottom;
  static Color get wellTop => th.wellTop;
  static Color get wellBottom => th.wellBottom;

  // Text
  static const Color ink = Colors.white;
  static const Color soft = Color(0xFFB9C3FF);

  // Surfaces
  static const Color dim = Color(0x73080A28); // dark translucent pill
  static const Color card1 = Color(0xFF3F51C9);
  static const Color card2 = Color(0xFF2A368F);
  static const Color cardEdge = Color(0xFF141A55);

  // Bottom sheets (settings)
  static const Color sheet = Color(0xFF2A368F);
  static const Color sheetField = Color(0x59080A28);
  static const Color sheetInk = Colors.white;
  static const Color sheetSoft = soft;

  // Accents
  static const Color gold = Color(0xFFFFD43B);
  static const Color goldDeep = Color(0xFFFF922B);
  static const Color goldInk = Color(0xFF5A2600);
  static const Color danger = Color(0xFFFF4D6D);
  static const Color success = Color(0xFF37B24D);
  static const Color violet = Color(0xFF7048E8);

  /// Block colours. 1-7 gems (from the theme), 8 stone, 9 time bomb, 10 lucky star.
  static List<Color> get block => blockOf(th);

  static List<Color> blockOf(GameTheme t) => [
        const Color(0x00000000),
        ...t.gems,
        const Color(0xFF8E96B5), // Stone
        const Color(0xFF2B2E3F), // Bomb
        const Color(0xFFFFD43B), // Lucky
      ];

  /// Colourblind mode: one symbol per gem colour.
  static const List<String> symbol = ['', '●', '▲', '■', '◆', '✚', '♥', '★', '', '', ''];

  /// amt > 0 mixes toward white, amt < 0 toward black.
  static Color shade(Color c, double amt) => Color.lerp(c, amt < 0 ? Colors.black : Colors.white, amt.abs())!;

  /// 3D extruded white text (score, titles).
  static const List<Shadow> extrude = [
    Shadow(color: Color(0xFFC9D2FF), offset: Offset(0, 2)),
    Shadow(color: Color(0xFF8C9BE8), offset: Offset(0, 4)),
    Shadow(color: Color(0xFF5463C2), offset: Offset(0, 6)),
    Shadow(color: Color(0x73000000), offset: Offset(0, 8), blurRadius: 14),
  ];

  static const List<Shadow> titleShadow = [Shadow(color: Color(0xFF1C2470), offset: Offset(0, 3))];
}

/// Chunky game font for numbers and titles.
TextStyle lil(double size, {Color color = Colors.white, List<Shadow>? shadows, double height = 1.05}) =>
    TextStyle(
      fontFamily: 'LilitaOne',
      fontSize: size,
      color: color,
      shadows: shadows,
      height: height,
      letterSpacing: 0.5,
    );

/// Rounded body font.
TextStyle nun(double size, {Color color = Colors.white, FontWeight weight = FontWeight.w800, List<Shadow>? shadows}) =>
    TextStyle(
      fontFamily: 'NunitoSans',
      fontSize: size,
      color: color,
      fontWeight: weight,
      shadows: shadows,
    );
