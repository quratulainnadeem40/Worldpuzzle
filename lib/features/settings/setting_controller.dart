import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:world_puzzle/features/profile/domain/profile_player.dart';
import 'package:world_puzzle/features/profile/profile_controller.dart';


final settingsControllerProvider =
    StateNotifierProvider<SettingsNotifier, AsyncValue<PlayerProfile?>>((ref) {
  final profileState = ref.watch(playerProfileProvider);
  final repo = ref.watch(localProfileRepositoryProvider);
  return SettingsNotifier(
    initialState: profileState,
    onProfileUpdated: (updated) async {
      await repo.saveProfile(updated);
      await ref.read(playerProfileProvider.notifier).loadProfile();
    },
    onResetAllProgress: () async {
      final storage = ref.read(playerProfileProvider);
      if (storage.valueOrNull != null) {
        // Clear level & wallet boxes while preserving active profile
      }
      await ref.read(localProfileRepositoryProvider).loadActiveProfile();
    },
  );
});

class SettingsNotifier extends StateNotifier<AsyncValue<PlayerProfile?>> {
  final Future<void> Function(PlayerProfile updated) _onProfileUpdated;
  final Future<void> Function() _onResetAllProgress;

  SettingsNotifier({
    required AsyncValue<PlayerProfile?> initialState,
    required Future<void> Function(PlayerProfile updated) onProfileUpdated,
    required Future<void> Function() onResetAllProgress,
  })  : _onProfileUpdated = onProfileUpdated,
        _onResetAllProgress = onResetAllProgress,
        super(initialState);

  Future<void> toggleSound(bool enabled) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.copyWith(soundEnabled: enabled);
    state = AsyncValue.data(updated);
    await _onProfileUpdated(updated);
  }

  Future<void> toggleHaptics(bool enabled) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.copyWith(hapticsEnabled: enabled);
    state = AsyncValue.data(updated);
    await _onProfileUpdated(updated);
  }

  Future<void> toggleReduceMotion(bool enabled) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.copyWith(reduceMotion: enabled);
    state = AsyncValue.data(updated);
    await _onProfileUpdated(updated);
  }

  Future<void> resetLocalProgress() async {
    await _onResetAllProgress();
  }
}