import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

class EquippedCosmeticVisual {
  final String id;
  final String label;
  final Color accentColor;

  const EquippedCosmeticVisual({
    required this.id,
    required this.label,
    required this.accentColor,
  });
}

abstract final class EquippedCosmeticHelper {
  static EquippedCosmeticVisual resolve(String? equippedId) {
    switch (equippedId) {
      case 'cos_trail_cyan':
        return const EquippedCosmeticVisual(
          id: 'cos_trail_cyan',
          label: 'Cyan Crystal Trail',
          accentColor: AppColors.crystalCyan,
        );
      case 'cos_trail_gold':
        return const EquippedCosmeticVisual(
          id: 'cos_trail_gold',
          label: 'Royal Gold Aura',
          accentColor: AppColors.royalGold,
        );
      case 'cos_frame_mystic':
        return const EquippedCosmeticVisual(
          id: 'cos_frame_mystic',
          label: 'Mystic Seal Frame',
          accentColor: Color(0xFF9D4EDD),
        );
      default:
        return const EquippedCosmeticVisual(
          id: 'none',
          label: 'Standard Haven',
          accentColor: AppColors.mutedBlue,
        );
    }
  }
}