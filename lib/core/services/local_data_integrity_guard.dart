import 'package:world_puzzle/core/services/save_number_service.dart';



class LocalIntegrityStatus {
  final int schemaVersion;
  final bool isCompatible;
  final int normalizedStars;
  final int normalizedCrystals;
  final List<String> notes;

  const LocalIntegrityStatus({
    required this.schemaVersion,
    required this.isCompatible,
    required this.normalizedStars,
    required this.normalizedCrystals,
    required this.notes,
  });
}

abstract final class LocalDataIntegrityGuard {
  static const int currentSchemaVersion = 1;

  static LocalIntegrityStatus inspectSnapshot({
    int? storedSchemaVersion,
    dynamic rawStars,
    dynamic rawCrystals,
  }) {
    final version = storedSchemaVersion ?? currentSchemaVersion;
    final compatible = version <= currentSchemaVersion;
    final stars = SafeNumberGuard.toInt(rawStars, fallback: 0);
    final crystals = SafeNumberGuard.toInt(rawCrystals, fallback: 0);
    final notes = <String>[];

    if (storedSchemaVersion == null) {
      notes.add('No prior schema version found; initialized to v$currentSchemaVersion.');
    } else if (!compatible) {
      notes.add('Stored schema v$version is newer than v$currentSchemaVersion; guarded read applied.');
    }

    if (rawStars != null && rawStars is! int) {
      notes.add('Coerced non-int stars value safely.');
    }
    if (rawCrystals != null && rawCrystals is! int) {
      notes.add('Coerced non-int crystals value safely.');
    }

    return LocalIntegrityStatus(
      schemaVersion: version,
      isCompatible: compatible,
      normalizedStars: stars < 0 ? 0 : stars,
      normalizedCrystals: crystals < 0 ? 0 : crystals,
      notes: notes,
    );
  }
}