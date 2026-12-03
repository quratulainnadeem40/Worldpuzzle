import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double minTouchTarget = 48;
  static const double cardRadius = 16;
}

abstract final class AppTheme {
  static ThemeData darkTheme() {
    final baseTextTheme = GoogleFonts.outfitTextTheme(
      ThemeData.dark().textTheme,
    ).apply(
      bodyColor: AppColors.cloudWhite,
      displayColor: AppColors.cloudWhite,
    );

    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.mysticPurple,
      onPrimary: AppColors.cloudWhite,
      secondary: AppColors.crystalCyan,
      onSecondary: AppColors.midnightNavy,
      tertiary: AppColors.royalGold,
      onTertiary: AppColors.midnightNavy,
      error: AppColors.error,
      onError: AppColors.cloudWhite,
      surface: AppColors.secondaryNavy,
      onSurface: AppColors.cloudWhite,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.midnightNavy,
      textTheme: baseTextTheme,
      cardTheme: CardThemeData(
        color: AppColors.deepSlate,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: BorderSide(
            color: AppColors.mutedBlue.withValues(alpha: 0.16),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.minTouchTarget,
          ),
          backgroundColor: AppColors.mysticPurple,
          foregroundColor: AppColors.cloudWhite,
          disabledBackgroundColor: AppColors.deepSlate,
          disabledForegroundColor: AppColors.mutedBlue,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          textStyle: baseTextTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.minTouchTarget,
          ),
          foregroundColor: AppColors.cloudWhite,
          side: const BorderSide(color: AppColors.mutedBlue),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.deepSlate,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        ),
      ),
    );
  }
}