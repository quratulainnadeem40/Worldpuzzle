import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/core/services/offline_session_tracker.dart';

void main() {
  group('OfflineSessionTracker', () {
    test('startSession increments sessionCount safely and sets current version', () {
      final snap = OfflineSessionTracker.startSession(previousSessions: 2);

      expect(snap.sessionCount, 3);
      expect(snap.appVersion, '1.0.0+1');
      expect(snap.offlineModeVerified, isTrue);
    });

    test('startSession clamps negative previousSessions to zero', () {
      final snap = OfflineSessionTracker.startSession(previousSessions: -5);

      expect(snap.sessionCount, 1);
    });

    test('recordLevelProgress updates non-empty levelId', () {
      final initial = OfflineSessionTracker.startSession(previousSessions: 0);
      final updated =
          OfflineSessionTracker.recordLevelProgress(initial, 'crystal_03');

      expect(updated.lastCompletedLevelId, 'crystal_03');
    });
  });
}