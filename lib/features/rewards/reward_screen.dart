import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:world_puzzle/features/rewards/reward_model.dart';
import 'package:world_puzzle/features/profile/profile_controller.dart';
import 'package:world_puzzle/features/worlds/domain/progression_controller.dart';

import '../../app/router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/storage_keys.dart';
import '../../main.dart';


class RewardsStoreController
    extends StateNotifier<AsyncValue<Map<String, dynamic>>> {
  final String _playerId;
  final dynamic _storage;

  RewardsStoreController(this._playerId, this._storage)
      : super(const AsyncValue.loading()) {
    load();
  }

  String get _achKey => '${_playerId}_claimed_achievements';
  String get _invKey => '${_playerId}_inventory';

  void load() {
    try {
      final achBox = _storage.mapBox(StorageKeys.achievementsBox);
      final invBox = _storage.mapBox(StorageKeys.inventoryBox);

      final claimedIds =
          ((achBox.get(_achKey)?['ids'] as List<dynamic>?) ?? const [])
              .map((e) => e.toString())
              .toList();
      final ownedIds =
          ((invBox.get(_invKey)?['owned'] as List<dynamic>?) ?? const [])
              .map((e) => e.toString())
              .toList();
      final equippedId = invBox.get(_invKey)?['equipped'] as String?;

      state = AsyncValue.data({
        'claimed': claimedIds,
        'owned': ownedIds,
        'equipped': equippedId,
      });
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<String?> claimAchievement(
    AchievementItem item,
    int completedLevelsCount,
  ) async {
    final data = state.valueOrNull;
    if (data == null) return 'Rewards state not ready.';

    final claimed = List<String>.from(data['claimed'] as List<String>);
    if (claimed.contains(item.id)) {
      return 'Reward already claimed.';
    }
    if (completedLevelsCount < item.requiredCompletedLevels) {
      return 'Complete ${item.requiredCompletedLevels} levels to unlock.';
    }

    claimed.add(item.id);
    await _storage.mapBox(StorageKeys.achievementsBox).put(
      _achKey,
      {'ids': claimed},
    );

    final walletBox = _storage.mapBox(StorageKeys.walletBox);
    final walletKey = '${_playerId}_wallet';
    final wallet = Map<String, dynamic>.from(walletBox.get(walletKey) ?? {});
    final currentXp = (wallet['totalXp'] as num?)?.toInt() ?? 0;
    final currentCrystals = (wallet['crystals'] as num?)?.toInt() ?? 0;

    await walletBox.put(walletKey, {
      'totalXp': currentXp,
      'crystals': currentCrystals + item.crystalReward,
    });

    load();
    return null;
  }

  Future<String?> buyOrEquipCosmetic(CosmeticItem item) async {
    final data = state.valueOrNull;
    if (data == null) return 'Inventory not ready.';

    final owned = List<String>.from(data['owned'] as List<String>);
    var equipped = data['equipped'] as String?;

    if (!owned.contains(item.id)) {
      final walletBox = _storage.mapBox(StorageKeys.walletBox);
      final walletKey = '${_playerId}_wallet';
      final wallet = Map<String, dynamic>.from(walletBox.get(walletKey) ?? {});
      final currentXp = (wallet['totalXp'] as num?)?.toInt() ?? 0;
      final currentCrystals = (wallet['crystals'] as num?)?.toInt() ?? 0;

      if (currentCrystals < item.crystalCost) {
        return 'Not enough crystals (need ${item.crystalCost}).';
      }

      await walletBox.put(walletKey, {
        'totalXp': currentXp,
        'crystals': currentCrystals - item.crystalCost,
      });
      owned.add(item.id);
    }

    equipped = item.id;
    await _storage.mapBox(StorageKeys.inventoryBox).put(_invKey, {
      'owned': owned,
      'equipped': equipped,
    });

    load();
    return null;
  }
}

final rewardsStoreProvider = StateNotifierProvider<RewardsStoreController,
    AsyncValue<Map<String, dynamic>>>((ref) {
  final playerId = ref.watch(playerProfileProvider).valueOrNull?.id ??
      StorageKeys.defaultGuestId;
  final storage = ref.watch(hiveStorageProvider);
  return RewardsStoreController(playerId, storage);
});

class RewardScreen extends ConsumerWidget {
  const RewardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progAsync = ref.watch(progressionProvider);
    final rewardsAsync = ref.watch(rewardsStoreProvider);

    final completedCount = progAsync.valueOrNull?.levels.values
            .where((r) => r.completed)
            .length ??
        0;
    final claimedIds =
        ((rewardsAsync.valueOrNull?['claimed']) as List<String>?) ??
            const <String>[];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.secondaryNavy,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Home',
          onPressed: () => context.go(AppRoutes.home),
        ),
        title: const Text('Rewards & Achievements'),
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: RewardsCatalog.achievements.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final item = RewardsCatalog.achievements[index];
            final isClaimed = claimedIds.contains(item.id);
            final canClaim =
                !isClaimed && completedCount >= item.requiredCompletedLevels;

            return Card(
              child: ListTile(
                leading: Icon(
                  isClaimed ? Icons.emoji_events : Icons.emoji_events_outlined,
                  color: isClaimed ? AppColors.royalGold : AppColors.mutedBlue,
                ),
                title: Text(item.title),
                subtitle: Text(
                  '${item.description} (+${item.crystalReward} Crystals)',
                  style: const TextStyle(color: AppColors.mutedBlue),
                ),
                trailing: ElevatedButton(
                  onPressed: canClaim
                      ? () async {
                          final msg = await ref
                              .read(rewardsStoreProvider.notifier)
                              .claimAchievement(item, completedCount);
                          await ref.read(progressionProvider.notifier).load();
                          if (context.mounted && msg != null) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(msg)));
                          }
                        }
                      : null,
                  child: Text(isClaimed ? 'Claimed' : 'Claim'),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}