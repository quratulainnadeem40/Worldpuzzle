import 'local_data_integrity_guard.dart';
import 'qa_execution_log.dart';
import 'store_release_metadata.dart';

class ReleaseSignOffDecision {
  final bool readyForRelease;
  final List<String> blockers;
  final String summary;

  const ReleaseSignOffDecision({
    required this.readyForRelease,
    required this.blockers,
    required this.summary,
  });
}

abstract final class ReleaseSignOffService {
  static ReleaseSignOffDecision evaluate({
    StoreReleaseMetadata metadata = StoreReleaseCatalog.defaultAndroidRelease,
    List<QaCheckEntry> qaEntries = const [],
    LocalIntegrityStatus? integrityStatus,
  }) {
    final blockers = <String>[
      ...metadata.validateReadiness(),
    ];

    if (qaEntries.isEmpty) {
      blockers.add('Offline device QA checklist has not been recorded yet.');
    } else if (!QaExecutionLog.allPassed(qaEntries)) {
      final failed = QaExecutionLog.failedEntries(qaEntries);
      blockers.add('${failed.length} offline QA check(s) failed.');
    }

    if (integrityStatus != null && !integrityStatus.isCompatible) {
      blockers.add('Local storage schema version is incompatible.');
    }

    final ready = blockers.isEmpty;
    final summary = ready
        ? 'Release Sign-Off: APPROVED for ${metadata.title} (${metadata.version}).'
        : 'Release Sign-Off: BLOCKED (${blockers.length} item(s) pending).';

    return ReleaseSignOffDecision(
      readyForRelease: ready,
      blockers: blockers,
      summary: summary,
    );
  }
}