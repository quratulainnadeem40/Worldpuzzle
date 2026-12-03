import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/core/services/qa_execution_log.dart';
import 'package:world_puzzle/core/services/release_sign_off_service.dart';

void main() {
  group('ReleaseSignOffService', () {
    test('blocks release when QA entries are empty', () {
      final decision = ReleaseSignOffService.evaluate();

      expect(decision.readyForRelease, isFalse);
      expect(decision.blockers, isNotEmpty);
    });

    test('approves release when metadata and all QA checks pass', () {
      const qa = [
        QaCheckEntry(
          stepId: 'QA-01',
          title: 'Offline launch and level progression',
          passed: true,
        ),
      ];

      final decision = ReleaseSignOffService.evaluate(qaEntries: qa);

      expect(decision.readyForRelease, isTrue);
      expect(decision.blockers, isEmpty);
      expect(decision.summary, contains('APPROVED'));
    });
  });
}