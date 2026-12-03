import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:world_puzzle/core/errors/puzzle_contracts.dart';
import 'package:world_puzzle/data/repositories/local_progress.dart';
import 'package:world_puzzle/features/profile/profile_controller.dart';
import 'package:world_puzzle/features/worlds/domain/world_level_model.dart';
import 'package:world_puzzle/main.dart';
import '../../../core/constants/storage_keys.dart';

final localProgressRepositoryProvider =
    Provider<LocalProgressRepository>((ref) {
  return LocalProgressRepository(ref.watch(hiveStorageProvider));
});

final progressionProvider = StateNotifierProvider<ProgressionNotifier,
    AsyncValue<PlayerProgressionSnapshot>>((ref) {
  final repo = ref.watch(localProgressRepositoryProvider);
  final profile = ref.watch(playerProfileProvider).valueOrNull;
  final playerId = profile?.id ?? StorageKeys.defaultGuestId;
  return ProgressionNotifier(repo: repo, playerId: playerId)..load();
});

class ProgressionNotifier
    extends StateNotifier<AsyncValue<PlayerProgressionSnapshot>> {
  final LocalProgressRepository _repo;
  final String _playerId;

  ProgressionNotifier({
    required LocalProgressRepository repo,
    required String playerId,
  })  : _repo = repo,
        _playerId = playerId,
        super(const AsyncValue.loading());

  List<({String levelId, String worldId, int number})> get _levelMeta =>
      SeedCatalog.crystalHavenLevels
          .map((l) => (levelId: l.levelId, worldId: l.worldId, number: l.number))
          .toList();

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final snap = await _repo.loadSnapshot(
        playerId: _playerId,
        allLevels: _levelMeta,
      );
      state = AsyncValue.data(snap);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> completeLevel({
    required LevelDefinition level,
    required PuzzleResult result,
  }) async {
    try {
      final snap = await _repo.recordLevelCompletion(
        playerId: _playerId,
        levelId: level.levelId,
        worldId: level.worldId,
        number: level.number,
        nextLevelId: SeedCatalog.nextLevelIdFor(level.levelId),
        result: result,
        allLevels: _levelMeta,
      );
      state = AsyncValue.data(snap);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}