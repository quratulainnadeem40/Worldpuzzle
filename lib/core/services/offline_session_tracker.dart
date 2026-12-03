import 'package:world_puzzle/core/services/release/release_readiness_check.dart';



class OfflineSessionSnapshot {
  final String appVersion;
  final int sessionCount;
  final bool offlineModeVerified;
  final String? lastCompletedLevelId;

  const OfflineSessionSnapshot({
    required this.appVersion,
    required this.sessionCount,
    required this.offlineModeVerified,
    this.lastCompletedLevelId,
  });

  OfflineSessionSnapshot copyWith({
    String? appVersion,
    int? sessionCount,
    bool? offlineModeVerified,
    String? lastCompletedLevelId,
  }) {
    return OfflineSessionSnapshot(
      appVersion: appVersion ?? this.appVersion,
      sessionCount: sessionCount ?? this.sessionCount,
      offlineModeVerified: offlineModeVerified ?? this.offlineModeVerified,
      lastCompletedLevelId: lastCompletedLevelId ?? this.lastCompletedLevelId,
    );
  }
}

abstract final class OfflineSessionTracker {
  static OfflineSessionSnapshot startSession({
    int previousSessions = 0,
    bool offlineModeVerified = true,
    String? lastCompletedLevelId,
  }) {
    final safePrevious = previousSessions < 0 ? 0 : previousSessions;
    return OfflineSessionSnapshot(
      appVersion: ReleaseReadinessCheck.suggestedVersion,
      sessionCount: safePrevious + 1,
      offlineModeVerified: offlineModeVerified,
      lastCompletedLevelId: lastCompletedLevelId,
    );
  }

  static OfflineSessionSnapshot recordLevelProgress(
    OfflineSessionSnapshot current,
    String levelId,
  ) {
    final trimmed = levelId.trim();
    return current.copyWith(
      lastCompletedLevelId:
          trimmed.isEmpty ? current.lastCompletedLevelId : trimmed,
    );
  }
}