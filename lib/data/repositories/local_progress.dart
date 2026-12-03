import 'package:world_puzzle/core/errors/failures.dart';
import 'package:world_puzzle/core/errors/puzzle_contracts.dart';

import '../../core/constants/storage_keys.dart';
import '../../core/services/hive_storage_service.dart';

class LevelRecord {
  final String levelId;
  final String worldId;
  final int number;
  final bool unlocked;
  final bool completed;
  final int bestStars;
  final int bestMoves;
  final int bestTimeMs;

  const LevelRecord({
    required this.levelId,
    required this.worldId,
    required this.number,
    required this.unlocked,
    required this.completed,
    required this.bestStars,
    required this.bestMoves,
    required this.bestTimeMs,
  });

  LevelRecord copyWith({
    bool? unlocked,
    bool? completed,
    int? bestStars,
    int? bestMoves,
    int? bestTimeMs,
  }) {
    return LevelRecord(
      levelId: levelId,
      worldId: worldId,
      number: number,
      unlocked: unlocked ?? this.unlocked,
      completed: completed ?? this.completed,
      bestStars: bestStars ?? this.bestStars,
      bestMoves: bestMoves ?? this.bestMoves,
      bestTimeMs: bestTimeMs ?? this.bestTimeMs,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'levelId': levelId,
      'worldId': worldId,
      'number': number,
      'unlocked': unlocked,
      'completed': completed,
      'bestStars': bestStars,
      'bestMoves': bestMoves,
      'bestTimeMs': bestTimeMs,
    };
  }

  factory LevelRecord.fromMap(Map<dynamic, dynamic> map) {
    return LevelRecord(
      levelId: (map['levelId'] as String?) ?? 'ch_01',
      worldId: (map['worldId'] as String?) ?? 'world_01_crystal_haven',
      number: (map['number'] as num?)?.toInt() ?? 1,
      unlocked: (map['unlocked'] as bool?) ?? false,
      completed: (map['completed'] as bool?) ?? false,
      bestStars: (map['bestStars'] as num?)?.toInt() ?? 0,
      bestMoves: (map['bestMoves'] as num?)?.toInt() ?? 0,
      bestTimeMs: (map['bestTimeMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class PlayerProgressionSnapshot {
  final int totalXp;
  final int crystals;
  final Map<String, LevelRecord> levels;

  const PlayerProgressionSnapshot({
    required this.totalXp,
    required this.crystals,
    required this.levels,
  });

  int get playerLevel => (totalXp ~/ 100) + 1;
}

class LocalProgressRepository {
  final HiveStorageService _storage;

  const LocalProgressRepository(this._storage);

  String _walletKey(String playerId) => '${playerId}_wallet';
  String _levelKey(String playerId, String levelId) => '${playerId}_$levelId';

  Future<PlayerProgressionSnapshot> loadSnapshot({
    required String playerId,
    required List<({String levelId, String worldId, int number})> allLevels,
  }) async {
    try {
      final walletBox = _storage.mapBox(StorageKeys.walletBox);
      final levelBox = _storage.mapBox(StorageKeys.levelProgressBox);

      final walletMap = walletBox.get(_walletKey(playerId));
      final totalXp = (walletMap?['totalXp'] as num?)?.toInt() ?? 0;
      final crystals = (walletMap?['crystals'] as num?)?.toInt() ?? 0;

      final levels = <String, LevelRecord>{};
      for (var i = 0; i < allLevels.length; i++) {
        final item = allLevels[i];
        final raw = levelBox.get(_levelKey(playerId, item.levelId));
        if (raw != null) {
          levels[item.levelId] = LevelRecord.fromMap(raw);
        } else {
          final isFirstLevel = item.number == 1;
          levels[item.levelId] = LevelRecord(
            levelId: item.levelId,
            worldId: item.worldId,
            number: item.number,
            unlocked: isFirstLevel,
            completed: false,
            bestStars: 0,
            bestMoves: 0,
            bestTimeMs: 0,
          );
        }
      }

      return PlayerProgressionSnapshot(
        totalXp: totalXp,
        crystals: crystals,
        levels: levels,
      );
    } catch (e) {
      throw LocalStorageFailure(
        'Failed to load progression: $e',
        code: 'PROGRESS_LOAD_ERROR',
      );
    }
  }

  /// Idempotent level completion: first-clear XP/crystals are awarded once;
  /// replays only improve bestStars / bestMoves / bestTimeMs and unlock next level.
  Future<PlayerProgressionSnapshot> recordLevelCompletion({
    required String playerId,
    required String levelId,
    required String worldId,
    required int number,
    required String? nextLevelId,
    required PuzzleResult result,
    required List<({String levelId, String worldId, int number})> allLevels,
  }) async {
    try {
      final walletBox = _storage.mapBox(StorageKeys.walletBox);
      final levelBox = _storage.mapBox(StorageKeys.levelProgressBox);

      final existingRaw = levelBox.get(_levelKey(playerId, levelId));
      final currentRecord = existingRaw != null
          ? LevelRecord.fromMap(existingRaw)
          : LevelRecord(
              levelId: levelId,
              worldId: worldId,
              number: number,
              unlocked: true,
              completed: false,
              bestStars: 0,
              bestMoves: 0,
              bestTimeMs: 0,
            );

      final isFirstClear = !currentRecord.completed;
      final bestStars = result.stars > currentRecord.bestStars
          ? result.stars
          : currentRecord.bestStars;
      final bestMoves = currentRecord.bestMoves == 0
          ? result.moves
          : (result.moves < currentRecord.bestMoves
              ? result.moves
              : currentRecord.bestMoves);
      final elapsedMs = result.elapsed.inMilliseconds;
      final bestTimeMs = currentRecord.bestTimeMs == 0
          ? elapsedMs
          : (elapsedMs < currentRecord.bestTimeMs
              ? elapsedMs
              : currentRecord.bestTimeMs);

      final updatedCurrent = currentRecord.copyWith(
        unlocked: true,
        completed: true,
        bestStars: bestStars,
        bestMoves: bestMoves,
        bestTimeMs: bestTimeMs,
      );
      await levelBox.put(_levelKey(playerId, levelId), updatedCurrent.toMap());

      if (nextLevelId != null) {
        final nextKey = _levelKey(playerId, nextLevelId);
        final nextRaw = levelBox.get(nextKey);
        if (nextRaw != null) {
          final nextRecord = LevelRecord.fromMap(nextRaw);
          if (!nextRecord.unlocked) {
            await levelBox.put(
              nextKey,
              nextRecord.copyWith(unlocked: true).toMap(),
            );
          }
        } else {
          final nextMeta =
              allLevels.where((e) => e.levelId == nextLevelId).firstOrNull;
          if (nextMeta != null) {
            await levelBox.put(
              nextKey,
              LevelRecord(
                levelId: nextMeta.levelId,
                worldId: nextMeta.worldId,
                number: nextMeta.number,
                unlocked: true,
                completed: false,
                bestStars: 0,
                bestMoves: 0,
                bestTimeMs: 0,
              ).toMap(),
            );
          }
        }
      }

      final walletMap = walletBox.get(_walletKey(playerId));
      var totalXp = (walletMap?['totalXp'] as num?)?.toInt() ?? 0;
      var crystals = (walletMap?['crystals'] as num?)?.toInt() ?? 0;

      if (isFirstClear && result.completed) {
        totalXp += result.xp;
        crystals += result.stars * 5;
        await walletBox.put(_walletKey(playerId), {
          'totalXp': totalXp,
          'crystals': crystals,
        });
      }

      return await loadSnapshot(playerId: playerId, allLevels: allLevels);
    } catch (e) {
      throw LocalStorageFailure(
        'Failed to save level completion: $e',
        code: 'PROGRESS_SAVE_ERROR',
      );
    }
  }
}