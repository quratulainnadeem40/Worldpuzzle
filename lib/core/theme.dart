import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color midnightNavy = Color(0xFF0B1026);
  static const Color secondaryNavy = Color(0xFF18213D);
  static const Color deepSlate = Color(0xFF252E4D);
  static const Color royalBlueTop = Color(0xFF2B6CB0);
  static const Color royalBlueBot = Color(0xFF132D63);
  static const Color mysticPurple = Color(0xFF7657E8);
  static const Color crystalCyan = Color(0xFF36C9D5);
  static const Color royalGold = Color(0xFFFFC857);
  static const Color goldDark = Color(0xFFD97706);
  static const Color playGreenTop = Color(0xFF6EE73B);
  static const Color playGreenBot = Color(0xFF15803D);
  static const Color woodLight = Color(0xFFD97724);
  static const Color woodDark = Color(0xFF78350F);
  static const Color cloudWhite = Color(0xFFF5F6FF);
  static const Color mutedBlue = Color(0xFFA5B1D2);
  static const Color success = Color(0xFF55D6A5);
  static const Color error = Color(0xFFFF6B7A);
}

class AppTheme {
  static ThemeData get darkArcadeTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.midnightNavy,
      textTheme: GoogleFonts.fredokaTextTheme(ThemeData.dark().textTheme).apply(
        bodyColor: AppColors.cloudWhite,
        displayColor: AppColors.cloudWhite,
      ),
      colorScheme: const ColorScheme.dark(
        primary: AppColors.mysticPurple,
        secondary: AppColors.crystalCyan,
        surface: AppColors.secondaryNavy,
      ),
    );
  }
}
