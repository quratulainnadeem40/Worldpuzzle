import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/core/services/offline_qa_runner.dart';
import 'package:world_puzzle/core/services/release_diagnostics_service.dart';

void main() {
  group('Release Diagnostics & Offline QA', () {
    test('OfflineQaRunner passes smoke check with equipped cosmetic', () async {
      final result = await OfflineQaRunner.runSmokeCheck(
        soundEnabled: false,
        hapticsEnabled: false,
        equippedCosmeticId: 'cos_trail_cyan',
      );

      expect(result['passed'], isTrue);
      expect(result['offlineFirst'], isTrue);
      expect(result['paidDependenciesRequired'], isFalse);
      expect(result['cosmeticActive'], 'Cyan Crystal Trail');
    });

    test('ReleaseDiagnosticsService builds non-empty readable summary', () async {
      final report = await ReleaseDiagnosticsService.buildReport(
        equippedCosmeticId: 'cos_trail_gold',
      );

      expect(report.smokeCheckPassed, isTrue);
      expect(report.activeCosmeticLabel, 'Royal Gold Aura');
      expect(report.checklist, isNotEmpty);
      expect(report.toReadableSummary(), contains('WorldPuzzle Master'));
    });
  });
}