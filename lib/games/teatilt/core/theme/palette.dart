import 'package:flutter/painting.dart';

/// The Shahi palette. Every colour in the app comes from here so the look
/// stays consistent when we tweak it later.
abstract final class Palette {
  static const night = Color(0xFF1A0409);
  static const maroonDeep = Color(0xFF2A0710);
  static const maroon = Color(0xFF3B0814);
  static const maroonLight = Color(0xFF5C0F1E);
  static const maroonLine = Color(0xFF8A4A55);
  static const jaali = Color(0xFF4A0E1C);

  // Surfaces, from the page up. Cards sit visibly above the background and
  // the navigation bar is light, so every layer is easy to tell apart.
  static const backgroundTop = Color(0xFF3A0A18);
  static const background = Color(0xFF1C040A);
  static const surface = Color(0xFF441021);
  static const surfaceHigh = Color(0xFF5E1629);
  static const outline = Color(0x66D9A94A);

  static const gold = Color(0xFFD9A94A);
  static const goldSoft = Color(0xFFE8C170);
  static const goldDark = Color(0xFF9C7425);

  static const ivory = Color(0xFFF6EBD3);
  static const ivoryDim = Color(0xFFE3D3B2);
  static const ink = Color(0xFF3B0814);
  static const inkSoft = Color(0xFF6A3A44);

  static const emerald = Color(0xFF1F6B52);
  static const emeraldLight = Color(0xFF3E9C7C);
  static const danger = Color(0xFFE0675A);

  static const chai = Color(0xFFB5652C);
  static const chaiLight = Color(0xFFD08A4C);
}
