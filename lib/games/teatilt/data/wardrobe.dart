import 'package:flutter/painting.dart';

class Swatch {
  const Swatch(this.name, this.colour, this.price);
  final String name;
  final Color colour;
  final int price;
}

enum Headwear {
  topi('Prayer cap', 0),
  none('None', 0),
  cap('Cap', 200),
  pagri('Turban', 400),
  helmet('Helmet', 600);

  const Headwear(this.label, this.price);
  final String label;
  final int price;
}

/// Everything the rider can wear. Item keys look like `outfit:3` and are
/// what the profile stores as owned.
abstract final class Wardrobe {
  static const skins = [
    Swatch('Light', Color(0xFFF1C9A5), 0),
    Swatch('Wheat', Color(0xFFD9A27C), 0),
    Swatch('Tan', Color(0xFFB07A52), 0),
    Swatch('Deep', Color(0xFF7A4E30), 0),
  ];

  static const outfits = [
    Swatch('Green', Color(0xFF1F6B52), 0),
    Swatch('White', Color(0xFFEDE6D6), 0),
    Swatch('Blue', Color(0xFF2F64B0), 150),
    Swatch('Maroon', Color(0xFF7A1B2E), 200),
    Swatch('Black', Color(0xFF26262B), 250),
    Swatch('Mustard', Color(0xFFD9B23A), 300),
    Swatch('Sky', Color(0xFF7FB8D6), 300),
    Swatch('Golden', Color(0xFFC9973A), 800),
  ];

  static const accents = [
    Swatch('Maroon', Color(0xFF5C0F1E), 0),
    Swatch('White', Color(0xFFF2F0EA), 0),
    Swatch('Red', Color(0xFFC0392B), 100),
    Swatch('Blue', Color(0xFF1F4E8C), 100),
    Swatch('Green', Color(0xFF2E8B57), 100),
    Swatch('Gold', Color(0xFFD9A94A), 500),
  ];

  static String outfitKey(int i) => 'outfit:$i';
  static String accentKey(int i) => 'accent:$i';
  static String headKey(Headwear h) => 'head:${h.name}';
}

class RiderLook {
  const RiderLook({this.skin = 1, this.outfit = 0, this.accent = 0, this.headwear = Headwear.topi});

  final int skin;
  final int outfit;
  final int accent;
  final Headwear headwear;

  Color get skinColour => Wardrobe.skins[skin.clamp(0, Wardrobe.skins.length - 1)].colour;
  Color get outfitColour => Wardrobe.outfits[outfit.clamp(0, Wardrobe.outfits.length - 1)].colour;
  Color get accentColour => Wardrobe.accents[accent.clamp(0, Wardrobe.accents.length - 1)].colour;

  RiderLook copyWith({int? skin, int? outfit, int? accent, Headwear? headwear}) => RiderLook(
        skin: skin ?? this.skin,
        outfit: outfit ?? this.outfit,
        accent: accent ?? this.accent,
        headwear: headwear ?? this.headwear,
      );

  Map<String, Object> toJson() => {'skin': skin, 'outfit': outfit, 'accent': accent, 'head': headwear.name};

  static RiderLook fromJson(Object? raw) {
    if (raw is! Map) return const RiderLook();
    return RiderLook(
      skin: (raw['skin'] as num?)?.toInt() ?? 1,
      outfit: (raw['outfit'] as num?)?.toInt() ?? 0,
      accent: (raw['accent'] as num?)?.toInt() ?? 0,
      headwear: Headwear.values.firstWhere((h) => h.name == raw['head'], orElse: () => Headwear.topi),
    );
  }
}
