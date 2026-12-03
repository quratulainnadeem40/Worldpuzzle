import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/core/services/qa_execution_log.dart';

void main() {
  group('QaExecutionLog', () {
    test('allPassed returns true when every entry passes', () {
      const entries = [
        QaCheckEntry(
          stepId: 'QA-01',
          title: 'Launch in airplane mode',
          passed: true,
        ),
        QaCheckEntry(
          stepId: 'QA-02',
          title: 'Complete level 1 & verify stars/crystals',
          passed: true,
        ),
      ];

      expect(QaExecutionLog.allPassed(entries), isTrue);
      expect(QaExecutionLog.failedEntries(entries), isEmpty);
      expect(QaExecutionLog.summarize(entries), contains('2/2 passed'));
    });

    test('summarize lists failed entries and required action', () {
      const entries = [
        QaCheckEntry(
          stepId: 'QA-01',
          title: 'Launch in airplane mode',
          passed: true,
        ),
        QaCheckEntry(
          stepId: 'QA-03',
          title: 'Replay level without duplicate rewards',
          passed: false,
          note: 'Crystals incremented twice on replay',
        ),
      ];

      expect(QaExecutionLog.allPassed(entries), isFalse);
      expect(QaExecutionLog.failedEntries(entries).length, 1);
      expect(QaExecutionLog.summarize(entries), contains('[FAIL] QA-03'));
    });
  });
}