import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/model/game_model.dart'
    show kAchievements, kRewards;
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import '../../widgets/arcade_button.dart';

Future<void> showHubModal(BuildContext context, Widget child) {
  return showDialog(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      child: child,
    ),
  );
}

class _ArcadeModalFrame extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _ArcadeModalFrame({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 480, maxHeight: 340),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF38BDF8), width: 2.5),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.royalGold, size: 24),
              const SizedBox(width: 8),
              Text(
                title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              ArcadeButton(
                padding: const EdgeInsets.all(6),
                borderRadius: 12,
                gradient: const [Color(0xFFEF4444), Color(0xFF991B1B)],
                borderColor: Colors.white70,
                onTap: () => Navigator.of(context).pop(),
                child: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
          const Divider(color: Colors.white24),
          Expanded(child: child),
        ],
      ),
    );
  }
}

// 1. ACHIEVEMENTS SCREEN
class AchievementsModal extends StatelessWidget {
  const AchievementsModal({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (_, __) {
        final state = GameState.instance;
        return _ArcadeModalFrame(
          title: 'Achievements',
          icon: Icons.emoji_events_rounded,
          child: ListView.builder(
            itemCount: kAchievements.length,
            itemBuilder: (_, idx) {
              final item = kAchievements[idx];
              final current = state.achievementProgress(item.id);
              final unlocked = state.isAchievementUnlocked(item.id);
              final claimed = state.claimedAchievements.contains(item.id);

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      unlocked ? AppColors.royalGold : Colors.white12,
                  child: Icon(item.icon,
                      color: unlocked ? Colors.black : Colors.white54),
                ),
                title: Text(item.title,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${item.description} ($current/${item.target})'),
                trailing: claimed
                    ? const Text(
                        'Claimed ✓',
                        style: TextStyle(
                          color: AppColors.success,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : unlocked
                        ? ArcadeButton(
                            gradient: const [
                              AppColors.playGreenTop,
                              AppColors.playGreenBot,
                            ],
                            onTap: () async {
                              await state.claimAchievement(item.id);
                            },
                            child: Text(
                              'Claim +${item.rewardCoins} 🪙',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          )
                        : const Text(
                            'Locked 🔒',
                            style: TextStyle(
                              color: Colors.white54,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
              );
            },
          ),
        );
      },
    );
  }
}

// 2. REWARDS SCREEN
class RewardsModal extends StatelessWidget {
  const RewardsModal({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (_, __) {
        final state = GameState.instance;
        return _ArcadeModalFrame(
          title: 'Explorer Rewards',
          icon: Icons.card_giftcard_rounded,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Star Milestone Rewards  ★ ${state.totalStars}',
                  style: const TextStyle(
                    color: AppColors.royalGold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: kRewards.length,
                  itemBuilder: (_, index) {
                    final item = kRewards[index];
                    final unlocked = state.totalStars >= item.targetStars;
                    final claimed =
                        state.claimedRewards.contains(item.id);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 3,
                      ),
                      leading: CircleAvatar(
                        backgroundColor:
                            unlocked ? AppColors.royalGold : Colors.white12,
                        child: Icon(
                          item.icon,
                          color: unlocked ? Colors.black : Colors.white54,
                        ),
                      ),
                      title: Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${item.description} (${state.totalStars}/${item.targetStars})',
                      ),
                      trailing: claimed
                          ? const Text(
                              'Claimed ✓',
                              style: TextStyle(
                                color: AppColors.success,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : unlocked
                              ? ArcadeButton(
                                  gradient: const [
                                    AppColors.playGreenTop,
                                    AppColors.playGreenBot,
                                  ],
                                  onTap: () async {
                                    await state.claimReward(item.id);
                                  },
                                  child: Text(
                                    'Claim +${item.rewardCoins} 🪙 +${item.rewardGems} 💎',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                )
                              : const Text(
                                  'Locked 🔒',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// 3. SHOP SCREEN (Boosters, Suits & Coin/Gem Vault)
class ShopModal extends StatelessWidget {
  const ShopModal({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (_, __) {
        final state = GameState.instance;
        return _ArcadeModalFrame(
          title: 'Cosmic Shop (🪙 ${state.coins} | 💎 ${state.gems})',
          icon: Icons.storefront_rounded,
          child: ListView(
            children: [
              ListTile(
                leading: const Icon(Icons.lightbulb_rounded,
                    color: AppColors.royalGold, size: 30),
                title: const Text('3x Puzzle Hints Pack',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('Currently owned: ${state.hints} Hints'),
                trailing: ArcadeButton(
                  onTap: () => state.buyShopItem(
                      coinCost: 250, gemCost: 0, addHints: 3),
                  child: const Text('250 🪙',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome,
                    color: Color(0xFFFACC15), size: 30),
                title: const Text('Golden Nova Astronaut Suit',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Changes your live mascot suit on Hub'),
                trailing: state.ownedSuits.contains(1)
                    ? ArcadeButton(
                        onTap: () => state.equipSuit(1),
                        child: Text(state.equippedSuitIndex == 1
                            ? 'Equipped ✓'
                            : 'Equip'),
                      )
                    : ArcadeButton(
                        onTap: () => state.buyShopItem(
                            coinCost: 0, gemCost: 50, unlockSuit: 1),
                        child: const Text('50 💎',
                            style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
              ),
              ListTile(
                leading: const Icon(Icons.rocket_launch_rounded,
                    color: Color(0xFF22D3EE), size: 30),
                title: const Text('Cyber Neon Astronaut Suit',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Glowing cyan & purple space armor'),
                trailing: state.ownedSuits.contains(2)
                    ? ArcadeButton(
                        onTap: () => state.equipSuit(2),
                        child: Text(state.equippedSuitIndex == 2
                            ? 'Equipped ✓'
                            : 'Equip'),
                      )
                    : ArcadeButton(
                        onTap: () => state.buyShopItem(
                            coinCost: 0, gemCost: 80, unlockSuit: 2),
                        child: const Text('80 💎',
                            style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// 4. DAILY BONUS SCREEN (7-Day Streak)
class DailyBonusModal extends StatelessWidget {
  const DailyBonusModal({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (_, __) {
        final state = GameState.instance;
        return _ArcadeModalFrame(
          title: '7-Day Daily Bonus',
          icon: Icons.calendar_month_rounded,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(7, (i) {
                  final day = i + 1;
                  final active = day == state.dailyStreakDay;
                  return Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: active ? AppColors.mysticPurple : Colors.black38,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: active ? AppColors.royalGold : Colors.white24,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text('Day $day',
                            style: const TextStyle(
                                fontSize: 10, fontWeight: FontWeight.w800)),
                        const Icon(Icons.monetization_on,
                            color: AppColors.royalGold, size: 18),
                        Text('${day * 200}',
                            style: const TextStyle(fontSize: 10)),
                      ],
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),
              ArcadeButton(
                gradient: state.dailyClaimedToday
                    ? const [Colors.grey, Colors.blueGrey]
                    : const [AppColors.playGreenTop, AppColors.playGreenBot],
                onTap: () => state.claimDailyBonus(),
                child: Text(
                  state.dailyClaimedToday
                      ? 'Come Back Tomorrow ✓'
                      : 'Claim Day ${state.dailyStreakDay} Bonus!',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// 5. LEADERBOARD SCREEN
class LeaderboardModal extends StatelessWidget {
  const LeaderboardModal({super.key});

  @override
  Widget build(BuildContext context) {
    final state = GameState.instance;
    final entries = [
      ('1. Nova_Zara', 142),
      ('2. Astro_Hamza', 118),
      ('3. ${state.playerName} (You)', state.totalStars + 45),
      ('4. Star_Ayesha', 38),
    ];
    return _ArcadeModalFrame(
      title: 'Galactic Leaderboard',
      icon: Icons.leaderboard_rounded,
      child: ListView.builder(
        itemCount: entries.length,
        itemBuilder: (_, idx) {
          final e = entries[idx];
          return ListTile(
            title: Text(e.$1,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: idx == 2 ? AppColors.royalGold : Colors.white,
                )),
            trailing: Text('★ ${e.$2}',
                style: const TextStyle(
                    fontWeight: FontWeight.w900, color: AppColors.royalGold)),
          );
        },
      ),
    );
  }
}

// 6. RATE US SCREEN (+100 Coins)
class RateUsModal extends StatefulWidget {
  const RateUsModal({super.key});

  @override
  State<RateUsModal> createState() => _RateUsModalState();
}

class _RateUsModalState extends State<RateUsModal> {
  int _stars = 5;

  @override
  Widget build(BuildContext context) {
    final state = GameState.instance;
    return _ArcadeModalFrame(
      title: 'Rate World Puzzle',
      icon: Icons.star_rounded,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Enjoying the 8 Planets Adventure?'),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              return IconButton(
                onPressed: () {
                  FeedbackService.tap();
                  setState(() => _stars = i + 1);
                },
                icon: Icon(
                  Icons.star_rounded,
                  size: 36,
                  color: i < _stars ? AppColors.royalGold : Colors.white24,
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          ArcadeButton(
            gradient: const [AppColors.playGreenTop, AppColors.playGreenBot],
            onTap: () {
              state.submitRating();
              Navigator.of(context).pop();
            },
            child: Text(
              state.ratedApp
                  ? 'Thank You for Rating! ✓'
                  : 'Submit Rating (+100 Coins)',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

// 7. PROFILE EDIT SCREEN
class ProfileEditModal extends StatefulWidget {
  const ProfileEditModal({super.key});

  @override
  State<ProfileEditModal> createState() => _ProfileEditModalState();
}

class _ProfileEditModalState extends State<ProfileEditModal> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: GameState.instance.playerName);
  }

  @override
  Widget build(BuildContext context) {
    return _ArcadeModalFrame(
      title: 'Astronaut Profile',
      icon: Icons.person_rounded,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextField(
            controller: _ctrl,
            decoration: InputDecoration(
              labelText: 'Explorer Nickname',
              filled: true,
              fillColor: Colors.black38,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 16),
          ArcadeButton(
            gradient: const [AppColors.playGreenTop, AppColors.playGreenBot],
            onTap: () {
              GameState.instance.updateProfileName(_ctrl.text);
              Navigator.of(context).pop();
            },
            child: const Text('Save Profile',
                style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

// 8. SETTINGS SCREEN (Sound, Vibration & Reset Progress)
class SettingsModal extends StatelessWidget {
  const SettingsModal({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (_, __) {
        final state = GameState.instance;
        return _ArcadeModalFrame(
          title: 'Game Settings',
          icon: Icons.settings_rounded,
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Sound Effects',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                value: FeedbackService.soundEnabled,
                onChanged: (v) => state.toggleSound(v),
              ),
              SwitchListTile(
                title: const Text('Haptic Vibration',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                value: FeedbackService.vibrationEnabled,
                onChanged: (v) => state.toggleVibration(v),
              ),
              const Spacer(),
              ArcadeButton(
                gradient: const [Color(0xFFEF4444), Color(0xFF991B1B)],
                onTap: () async {
                  await state.resetAllProgress();
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: const Text('Reset All Progress',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        );
      },
    );
  }
}

// 9. EXIT CONFIRMATION SCREEN
class ExitConfirmModal extends StatelessWidget {
  const ExitConfirmModal({super.key});

  @override
  Widget build(BuildContext context) {
    return _ArcadeModalFrame(
      title: 'Exit World Puzzle?',
      icon: Icons.exit_to_app_rounded,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('All your stars, coins, and progress are saved offline.'),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ArcadeButton(
                onTap: () => Navigator.of(context).pop(),
                child: const Text('Stay & Play'),
              ),
              const SizedBox(width: 16),
              ArcadeButton(
                gradient: const [Color(0xFFEF4444), Color(0xFF991B1B)],
                onTap: () => SystemNavigator.pop(),
                child: const Text('Exit Game'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}