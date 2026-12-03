import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/core/services/local_data_integrity_guard.dart';

void main() {
  group('LocalDataIntegrityGuard', () {
    test('normalizes valid and malformed counts without errors', () {
      final status = LocalDataIntegrityGuard.inspectSnapshot(
        storedSchemaVersion: 1,
        rawStars: '12',
        rawCrystals: -50,
      );

      expect(status.schemaVersion, 1);
      expect(status.isCompatible, isTrue);
      expect(status.normalizedStars, 12);
      expect(status.normalizedCrystals, 0);
    });

    test('flags newer schema version safely without throwing', () {
      final status = LocalDataIntegrityGuard.inspectSnapshot(
        storedSchemaVersion: 99,
        rawStars: 5,
        rawCrystals: 20,
      );

      expect(status.isCompatible, isFalse);
      expect(status.notes, isNotEmpty);
    });
  });
}