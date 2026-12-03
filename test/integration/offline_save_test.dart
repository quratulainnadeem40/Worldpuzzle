import 'package:flutter_test/flutter_test.dart';

import 'package:world_puzzle/core/services/save_number_service.dart';

void main() {
  group('Offline Save & Safe Parsing', () {
    test('SafeNumberGuard handles null, int, double, numeric string, and invalid values safely', () {
      expect(SafeNumberGuard.toInt(null), 0);
      expect(SafeNumberGuard.toInt(null, fallback: 10), 10);
      expect(SafeNumberGuard.toInt(42), 42);
      expect(SafeNumberGuard.toInt(19.9), 19);
      expect(SafeNumberGuard.toInt(' 125 '), 125);
      expect(SafeNumberGuard.toInt('invalid', fallback: 7), 7);
    });
  });
}