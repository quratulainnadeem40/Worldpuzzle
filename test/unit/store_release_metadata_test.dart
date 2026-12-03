import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/core/services/store_release_metadata.dart';

void main() {
  group('StoreReleaseMetadata', () {
    test('defaultAndroidRelease passes readiness validation with zero issues', () {
      const meta = StoreReleaseCatalog.defaultAndroidRelease;
      final issues = meta.validateReadiness();

      expect(issues, isEmpty);
      expect(meta.isOfflineFirst, isTrue);
      expect(meta.requiresPaidBackend, isFalse);
    });

    test('validateReadiness flags overly long shortDescription', () {
      const longDesc =
          'This short description intentionally exceeds eighty characters to test validation rules cleanly.';
      const meta = StoreReleaseMetadata(
        title: 'WorldPuzzle Master',
        version: '1.0.0+1',
        category: 'Puzzle',
        isOfflineFirst: true,
        containsAds: false,
        requiresPaidBackend: false,
        shortDescription: longDesc,
        releaseNotes: 'Notes',
      );

      final issues = meta.validateReadiness();
      expect(issues, isNotEmpty);
    });
  });
}
