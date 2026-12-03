import 'package:world_puzzle/core/services/release/release_readiness_check.dart';



class StoreReleaseMetadata {
  final String title;
  final String version;
  final String category;
  final bool isOfflineFirst;
  final bool containsAds;
  final bool requiresPaidBackend;
  final String shortDescription;
  final String releaseNotes;

  const StoreReleaseMetadata({
    required this.title,
    required this.version,
    required this.category,
    required this.isOfflineFirst,
    required this.containsAds,
    required this.requiresPaidBackend,
    required this.shortDescription,
    required this.releaseNotes,
  });

  List<String> validateReadiness() {
    final issues = <String>[];
    if (title.trim().isEmpty) issues.add('App title is required.');
    if (version.trim().isEmpty) issues.add('Version string is required.');
    if (shortDescription.trim().length > 80) {
      issues.add('Short description should stay within 80 characters.');
    }
    if (!isOfflineFirst) {
      issues.add('Offline-first flag is expected to be true.');
    }
    if (requiresPaidBackend) {
      issues.add('Paid backend should remain false for zero-cost architecture.');
    }
    return issues;
  }
}

abstract final class StoreReleaseCatalog {
  static const StoreReleaseMetadata defaultAndroidRelease = StoreReleaseMetadata(
    title: ReleaseReadinessCheck.appName,
    version: ReleaseReadinessCheck.suggestedVersion,
    category: 'Puzzle',
    isOfflineFirst: true,
    containsAds: false,
    requiresPaidBackend: false,
    shortDescription:
        'Offline logic & gravity path puzzles with stars, rewards, and daily challenges.',
    releaseNotes:
        'Initial release: Crystal Haven 10 levels, Gravity Paths & Daily puzzles, local Hive save, achievements, cosmetics, and haptics/sound toggles.',
  );
}