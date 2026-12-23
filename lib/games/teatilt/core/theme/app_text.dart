import 'package:flutter/painting.dart';

import 'palette.dart';

/// Both bundled fonts are variable fonts, so we pass the weight as a font
/// variation as well – some Android versions ignore [FontWeight] alone.
TextStyle _style(String family, double size, int weight, Color color, {double? height, double spacing = 0}) {
  return TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: FontWeight.values[(weight ~/ 100).clamp(1, 9) - 1],
    fontVariations: [FontVariation('wght', weight.toDouble())],
    color: color,
    height: height,
    letterSpacing: spacing,
  );
}

abstract final class AppText {
  /// Lilita One is a single, chunky weight: the arcade voice of the game.
  static TextStyle display(double size, {Color color = Palette.ivory}) => TextStyle(
        fontFamily: 'LilitaOne',
        fontSize: size,
        color: color,
        height: 1.05,
        shadows: const [Shadow(color: Color(0x66000000), offset: Offset(0, 2), blurRadius: 0)],
      );

  static TextStyle title(double size, {Color color = Palette.ivory}) =>
      TextStyle(fontFamily: 'LilitaOne', fontSize: size, color: color, height: 1.15, letterSpacing: 0.3);

  static TextStyle tag(double size, {Color color = Palette.goldSoft}) =>
      TextStyle(fontFamily: 'LilitaOne', fontSize: size, color: color, letterSpacing: 1.6);

  /// Cinzel stays for the few ornamental headings that want the Mughal feel.
  static TextStyle royal(double size, {Color color = Palette.ivory}) =>
      _style('Cinzel', size, 900, color, height: 1.05);

  static TextStyle body(double size, {Color color = Palette.ivory, int weight = 600}) =>
      _style('NunitoSans', size, weight, color, height: 1.35);

  static TextStyle strong(double size, {Color color = Palette.ivory}) =>
      _style('NunitoSans', size, 800, color, height: 1.2);
}
