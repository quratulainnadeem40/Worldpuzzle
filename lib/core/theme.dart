import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color midnightNavy = Color(0xFF070C1F);
  static const Color spaceAbyss = Color(0xFF030718);
  static const Color cosmicIndigo = Color(0xFF0E1738);
  static const Color secondaryNavy = Color(0xFF131D3D);
  static const Color deepSlate = Color(0xFF1F2B4D);
  static const Color glassSurface = Color(0xD90D1838);
  static const Color glassSurfaceElevated = Color(0xEB12224C);
  static const Color royalBlueTop = Color(0xFF3182CE);
  static const Color royalBlueBot = Color(0xFF153478);
  static const Color mysticPurple = Color(0xFF7C5CFA);
  static const Color crystalCyan = Color(0xFF38D4EE);
  static const Color neonCyan = Color(0xFF22D3EE);
  static const Color royalGold = Color(0xFFFFCA45);
  static const Color goldDark = Color(0xFFD97706);
  static const Color playGreenTop = Color(0xFF63E642);
  static const Color playGreenBot = Color(0xFF148A3B);
  static const Color woodLight = Color(0xFFD97724);
  static const Color woodDark = Color(0xFF78350F);
  static const Color cloudWhite = Color(0xFFF4F7FF);
  static const Color mutedBlue = Color(0xFF9FB0D6);
  static const Color success = Color(0xFF4ADE80);
  static const Color error = Color(0xFFFF6B7A);
}

class AppTheme {
  static ThemeData get darkArcadeTheme {
    final baseText =
        GoogleFonts.fredokaTextTheme(ThemeData.dark().textTheme).apply(
      bodyColor: AppColors.cloudWhite,
      displayColor: AppColors.cloudWhite,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.spaceAbyss,
      textTheme: baseText,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.mysticPurple,
        secondary: AppColors.crystalCyan,
        surface: AppColors.secondaryNavy,
        error: AppColors.error,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.glassSurfaceElevated,
        contentTextStyle: baseText.bodyMedium?.copyWith(
          color: AppColors.cloudWhite,
          fontWeight: FontWeight.w700,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: AppColors.crystalCyan.withValues(alpha: 0.45),
          ),
        ),
      ),
    );
  }
}
