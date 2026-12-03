import 'package:flutter/services.dart';

abstract final class HapticsService {
  static Future<void> selection({required bool enabled}) async {
    if (!enabled) return;
    await HapticFeedback.selectionClick();
  }

  static Future<void> lightTap({required bool enabled}) async {
    if (!enabled) return;
    await HapticFeedback.lightImpact();
  }

  static Future<void> mediumAction({required bool enabled}) async {
    if (!enabled) return;
    await HapticFeedback.mediumImpact();
  }

  static Future<void> success({required bool enabled}) async {
    if (!enabled) return;
    await HapticFeedback.heavyImpact();
  }
}