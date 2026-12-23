import 'package:flutter/material.dart';

/// Web / unsupported platforms: no ads.
class Ads {
  static bool get supported => false;
  static bool get ready => false;
  static Future<void> init() async {}
  static Future<bool> showRewarded() async => false;
  static Future<bool> get privacyOptionsRequired async => false;
  static Future<void> showPrivacyOptions(BuildContext context) async {}
}
