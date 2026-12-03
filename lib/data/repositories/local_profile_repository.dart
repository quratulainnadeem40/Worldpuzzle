import 'package:world_puzzle/core/errors/failures.dart';
import 'package:world_puzzle/features/profile/domain/profile_player.dart';

import '../../core/constants/storage_keys.dart';
import '../../core/services/hive_storage_service.dart';


class LocalProfileRepository {
  final HiveStorageService _storage;

  const LocalProfileRepository(this._storage);

  Future<PlayerProfile?> loadActiveProfile() async {
    try {
      final settings = _storage.settingsBox();
      final activeId = settings.get(StorageKeys.activePlayerIdKey) as String?;
      if (activeId == null || activeId.isEmpty) {
        return null;
      }

      final box = _storage.mapBox(StorageKeys.profileBox);
      final raw = box.get(activeId);
      if (raw == null) {
        return null;
      }
      return PlayerProfile.fromMap(raw);
    } catch (e) {
      throw LocalStorageFailure(
        'Failed to load profile: $e',
        code: 'PROFILE_LOAD_ERROR',
      );
    }
  }

  Future<void> saveProfile(PlayerProfile profile) async {
    try {
      final box = _storage.mapBox(StorageKeys.profileBox);
      await box.put(profile.id, profile.toMap());

      final settings = _storage.settingsBox();
      await settings.put(StorageKeys.activePlayerIdKey, profile.id);
    } catch (e) {
      throw LocalStorageFailure(
        'Failed to save profile: $e',
        code: 'PROFILE_SAVE_ERROR',
      );
    }
  }
}