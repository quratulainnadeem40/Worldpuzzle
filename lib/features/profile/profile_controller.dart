import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:world_puzzle/features/profile/domain/profile_player.dart';
import '../../../core/constants/storage_keys.dart';
import '../../../data/repositories/local_profile_repository.dart';
import '../../../main.dart';


final localProfileRepositoryProvider = Provider<LocalProfileRepository>((ref) {
  return LocalProfileRepository(ref.watch(hiveStorageProvider));
});

final playerProfileProvider =
    StateNotifierProvider<PlayerProfileNotifier, AsyncValue<PlayerProfile?>>(
  (ref) => PlayerProfileNotifier(ref.watch(localProfileRepositoryProvider)),
);

class PlayerProfileNotifier extends StateNotifier<AsyncValue<PlayerProfile?>> {
  final LocalProfileRepository _repository;

  PlayerProfileNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadProfile();
  }

  Future<void> loadProfile() async {
    state = const AsyncValue.loading();
    try {
      final profile = await _repository.loadActiveProfile();
      state = AsyncValue.data(profile);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<String?> saveGuestProfile({
    required String nickname,
    required String avatarId,
    required bool reduceMotion,
  }) async {
    final trimmed = nickname.trim();
    if (trimmed.length < 2) {
      return 'Nickname must be at least 2 characters.';
    }
    if (trimmed.length > 18) {
      return 'Nickname must be 18 characters or fewer.';
    }

    final existing = state.valueOrNull;
    final profile = PlayerProfile(
      id: existing?.id ?? StorageKeys.defaultGuestId,
      displayName: trimmed,
      avatarId: avatarId,
      isGuest: true,
      soundEnabled: existing?.soundEnabled ?? true,
      hapticsEnabled: existing?.hapticsEnabled ?? true,
      reduceMotion: reduceMotion,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );

    try {
      await _repository.saveProfile(profile);
      state = AsyncValue.data(profile);
      return null;
    } catch (e) {
      return 'Could not save profile: $e';
    }
  }
}