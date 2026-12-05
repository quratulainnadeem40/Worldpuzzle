import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/core/services/elease_artifact_checker.dart';
void main() {
  group('ReleaseArtifactChecker', () {
    test('validates AAB and APK release paths cleanly', () {
      final aab = ReleaseArtifactChecker.inspectPath(
        ReleaseArtifactChecker.expectedReleaseAabPath,
      );
      final apk = ReleaseArtifactChecker.inspectPath(
        ReleaseArtifactChecker.expectedReleaseApkPath,
      );

      expect(aab.hasValidExtension, isTrue);
      expect(apk.hasValidExtension, isTrue);
      expect(aab.normalizedPath, endsWith('app-release.aab'));
      expect(apk.normalizedPath, endsWith('app-release.apk'));
    });

    test('rejects non-release artifact extensions', () {
      final invalid = ReleaseArtifactChecker.inspectPath('build/debug.txt');

      expect(invalid.hasValidExtension, isFalse);
    });
  });
}