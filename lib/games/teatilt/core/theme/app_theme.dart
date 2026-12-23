import 'package:flutter/material.dart';

import 'palette.dart';
import 'app_text.dart';

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Palette.maroon,
    fontFamily: 'NunitoSans',
    colorScheme: const ColorScheme.dark(
      primary: Palette.gold,
      onPrimary: Palette.maroonDeep,
      secondary: Palette.emerald,
      surface: Palette.maroon,
      onSurface: Palette.ivory,
      error: Palette.danger,
    ),
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: Palette.ivory,
      displayColor: Palette.ivory,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Palette.ivory,
      contentTextStyle: AppText.body(15, color: Palette.ink, weight: 700),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.gold : Palette.ivoryDim,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.goldDark : Palette.maroonLight,
      ),
    ),
  );
}
