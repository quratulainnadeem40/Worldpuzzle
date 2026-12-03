import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:world_puzzle/features/profile/profile_controller.dart';
import 'package:world_puzzle/features/settings/setting_controller.dart';
import 'package:world_puzzle/features/worlds/domain/progression_controller.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/storage_keys.dart';
import '../../../main.dart';


class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Local Progress?'),
        content: const Text(
          'This clears completed levels, stars, XP, and crystals on this device. Your profile stays intact.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Reset',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final storage = ref.read(hiveStorageProvider);
      await storage.mapBox(StorageKeys.levelProgressBox).clear();
      await storage.mapBox(StorageKeys.walletBox).clear();
      await ref.read(progressionProvider.notifier).load();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Local progress reset.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(playerProfileProvider);
    final settingsCtrl = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.secondaryNavy,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Home',
          onPressed: () => context.go(AppRoutes.home),
        ),
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: profileAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.crystalCyan),
          ),
          error: (err, _) => Center(child: Text('Error: $err')),
          data: (profile) {
            if (profile == null) {
              return const Center(child: Text('No active profile found.'));
            }
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                SwitchListTile(
                  value: profile.soundEnabled,
                  onChanged: settingsCtrl.toggleSound,
                  title: const Text('Sound Effects'),
                  subtitle: const Text(
                    'Crystal chimes & interaction audio',
                    style: TextStyle(color: AppColors.mutedBlue),
                  ),
                  activeThumbColor: AppColors.crystalCyan,
                ),
                SwitchListTile(
                  value: profile.hapticsEnabled,
                  onChanged: settingsCtrl.toggleHaptics,
                  title: const Text('Haptic Feedback'),
                  subtitle: const Text(
                    'Tactile vibration on taps and resets',
                    style: TextStyle(color: AppColors.mutedBlue),
                  ),
                  activeThumbColor: AppColors.crystalCyan,
                ),
                SwitchListTile(
                  value: profile.reduceMotion,
                  onChanged: settingsCtrl.toggleReduceMotion,
                  title: const Text('Reduce Motion'),
                  subtitle: const Text(
                    'Limit screen & camera motion effects',
                    style: TextStyle(color: AppColors.mutedBlue),
                  ),
                  activeThumbColor: AppColors.crystalCyan,
                ),
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton(
                  onPressed: () => _confirmReset(context, ref),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                  ),
                  child: const Text('Reset Local Progress'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}