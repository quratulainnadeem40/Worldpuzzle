import 'package:world_puzzle/core/errors/puzzle_contracts.dart';



class PlayerProgress {
  final String playerId;
  final String currentWorldId;
  final String currentLevelId;
  final int totalXp;
  final int playerLevel;
  final DateTime updatedAt;

  const PlayerProgress({
    required this.playerId,
    required this.currentWorldId,
    required this.currentLevelId,
    required this.totalXp,
    required this.playerLevel,
    required this.updatedAt,
  });

  PlayerProgress copyWith({
    String? currentWorldId,
    String? currentLevelId,
    int? totalXp,
    int? playerLevel,
    DateTime? updatedAt,
  }) {
    return PlayerProgress(
      playerId: playerId,
      currentWorldId: currentWorldId ?? this.currentWorldId,
      currentLevelId: currentLevelId ?? this.currentLevelId,
      totalXp: totalXp ?? this.totalXp,
      playerLevel: playerLevel ?? this.playerLevel,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

abstract class ProgressRepository {
  Future<PlayerProgress> loadProgress(String playerId);
  Future<void> saveProgress(PlayerProgress progress);
  Future<void> markLevelCompleted(
    String playerId,
    String levelId,
    PuzzleResult result,
  );
}

abstract class SyncService {
  Future<void> syncPendingChanges();
}