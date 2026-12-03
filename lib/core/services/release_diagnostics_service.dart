import 'package:world_puzzle/core/services/release/release_readiness_check.dart';
import 'package:world_puzzle/features/rewards/equipped_cosmetic_helper.dart';


import 'offline_qa_runner.dart';


class ReleaseDiagnosticsReport {
  final String appName;
  final String version;
  final bool offlineFirst;
  final bool paidDependenciesRequired;
  final String activeCosmeticLabel;
  final bool smokeCheckPassed;
  final List<String> checklist;

  const ReleaseDiagnosticsReport({
    required this.appName,
    required this.version,
    required this.offlineFirst,
    required this.paidDependenciesRequired,
    required this.activeCosmeticLabel,
    required this.smokeCheckPassed,
    required this.checklist,
  });

  String toReadableSummary() {
    final buffer = StringBuffer()
      ..writeln('$appName ($version)')
      ..writeln('Offline-First: $offlineFirst | Paid APIs: $paidDependenciesRequired')
      ..writeln('Active Cosmetic: $activeCosmeticLabel')
      ..writeln('Smoke Check Passed: $smokeCheckPassed')
      ..writeln('QA Items (${checklist.length}):');
    for (var i = 0; i < checklist.length; i++) {
      buffer.writeln('${i + 1}. ${checklist[i]}');
    }
    return buffer.toString().trimRight();
  }
}

abstract final class ReleaseDiagnosticsService {
  static Future<ReleaseDiagnosticsReport> buildReport({
    bool soundEnabled = true,
    bool hapticsEnabled = true,
    String? equippedCosmeticId,
  }) async {
    final smoke = await OfflineQaRunner.runSmokeCheck(
      soundEnabled: soundEnabled,
      hapticsEnabled: hapticsEnabled,
      equippedCosmeticId: equippedCosmeticId,
    );
    final cosmetic = EquippedCosmeticHelper.resolve(equippedCosmeticId);

    return ReleaseDiagnosticsReport(
      appName: ReleaseReadinessCheck.appName,
      version: ReleaseReadinessCheck.suggestedVersion,
      offlineFirst: ReleaseReadinessCheck.offlineFirst,
      paidDependenciesRequired: ReleaseReadinessCheck.paidDependenciesRequired,
      activeCosmeticLabel: cosmetic.label,
      smokeCheckPassed: smoke['passed'] == true,
      checklist: ReleaseReadinessCheck.offlineQaChecklist,
    );
  }
}