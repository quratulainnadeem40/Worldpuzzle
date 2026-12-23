import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/model/game_model.dart'
    show kAchievements, kPlanets, kRewards;
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import '../widgets/arcade_button.dart';

Future<void> showHubModal(BuildContext context, Widget child) {
  return showDialog(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      child: child,
    ),
  );
}

class _ArcadeModalFrame extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final double widthFactor;
  final double heightFactor;
  final bool fitContent;
  final List<Color> backgroundColors;

  const _ArcadeModalFrame({
    required this.title,
    required this.icon,
    required this.child,
    this.widthFactor = 0.86,
    this.heightFactor = 0.86,
    this.fitContent = false,
    this.backgroundColors = const [Color(0xFF1E293B), Color(0xFF0F172A)],
  });

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final width = (screenSize.width * widthFactor).clamp(0.0, 480.0).toDouble();
    final height = screenSize.height * heightFactor;
    return Container(
      constraints: BoxConstraints(
        maxWidth: width,
        maxHeight: height,
      ),
      width: width,
      height: fitContent ? null : height,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: backgroundColors ==
                  const [Color(0xFF1E293B), Color(0xFF0F172A)]
              ? const [Color(0xFF0D1D4A), Color(0xFF050B24)]
              : backgroundColors,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.crystalCyan.withValues(alpha: 0.78),
          width: 2.0,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.crystalCyan.withValues(alpha: 0.24),
            blurRadius: 22,
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: fitContent ? MainAxisSize.min : MainAxisSize.max,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.royalGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: AppColors.royalGold.withValues(alpha: 0.45),
                  ),
                ),
                child: Icon(icon, color: AppColors.royalGold, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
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
          const SizedBox(height: 10),
          Divider(
            color: AppColors.crystalCyan.withValues(alpha: 0.35),
            height: 1,
          ),
          const SizedBox(height: 10),
          fitContent ? child : Expanded(child: child),
        ],
      ),
    );
  }
}

class _RewardDetailCard extends StatelessWidget {
  final IconData icon;
  final bool available;
  final String title;
  final String description;
  final String progress;
  final Widget reward;
  final Widget status;

  const _RewardDetailCard({
    required this.icon,
    required this.available,
    required this.title,
    required this.description,
    required this.progress,
    required this.reward,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1833),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor:
                    available ? AppColors.royalGold : Colors.white12,
                child: Icon(
                  icon,
                  color: available ? Colors.black : Colors.white54,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  title,
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            softWrap: true,
            style: const TextStyle(
              color: Color(0xFFD4E5F5),
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            progress,
            style: const TextStyle(
              color: Color(0xFFA5B1D2),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [reward, status],
          ),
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
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 6),
            itemCount: kAchievements.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, idx) {
              final item = kAchievements[idx];
              final current = state.achievementProgress(item.id);
              final unlocked = state.isAchievementUnlocked(item.id);
              final claimed = state.claimedAchievements.contains(item.id);

              return _RewardDetailCard(
                icon: item.icon,
                available: unlocked,
                title: item.title,
                description: item.description,
                progress: 'Progress: $current / ${item.target}',
                reward: _RewardAmount(
                  coins: item.rewardCoins,
                  gems: 0,
                ),
                status: claimed
                    ? const _RewardStatus(
                        label: 'Claimed ✓',
                        color: AppColors.success,
                      )
                    : unlocked
                        ? ArcadeButton(
                            gradient: const [
                              AppColors.playGreenTop,
                              AppColors.playGreenBot,
                            ],
                            onTap: () async {
                              final claimed =
                                  await state.claimAchievement(item.id);
                              if (claimed) await FeedbackService.rewardClaim();
                            },
                            child: const Text(
                              'Claim',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          )
                        : const _RewardStatus(
                            label: 'Locked 🔒',
                            color: Colors.white54,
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
          widthFactor: 0.86,
          heightFactor: 0.70,
          backgroundColors: const [Color(0xFF1E293B), Color(0xFF101A2D)],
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
                child: ListView.separated(
                  padding: const EdgeInsets.only(bottom: 4),
                  itemCount: kRewards.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, index) {
                    final item = kRewards[index];
                    final unlocked = state.totalStars >= item.targetStars;
                    final claimed = state.claimedRewards.contains(item.id);
                    return _RewardDetailCard(
                      icon: item.icon,
                      available: unlocked,
                      title: item.title,
                      description: item.description,
                      progress:
                          'Star progress: ${state.totalStars} / ${item.targetStars}',
                      reward: _RewardAmount(
                        coins: item.rewardCoins,
                        gems: item.rewardGems,
                      ),
                      status: claimed
                          ? const _RewardStatus(
                              label: 'Claimed ✓',
                              color: AppColors.success,
                            )
                          : unlocked
                              ? ArcadeButton(
                                  gradient: const [
                                    AppColors.playGreenTop,
                                    AppColors.playGreenBot,
                                  ],
                                  onTap: () async {
                                    final claimed =
                                        await state.claimReward(item.id);
                                    if (claimed) {
                                      await FeedbackService.rewardClaim();
                                    }
                                  },
                                  child: const Text(
                                    'Claim',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                )
                              : const _RewardStatus(
                                  label: 'Locked 🔒',
                                  color: Colors.white54,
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

class _RewardAmount extends StatelessWidget {
  final int coins;
  final int gems;

  const _RewardAmount({required this.coins, required this.gems});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _RewardCurrencyAmount(
          amount: coins,
          icon: Icons.monetization_on_rounded,
          color: AppColors.royalGold,
        ),
        if (gems > 0)
          _RewardCurrencyAmount(
            amount: gems,
            icon: Icons.diamond_rounded,
            color: const Color(0xFF27DFFF),
          ),
      ],
    );
  }
}

class _RewardCurrencyAmount extends StatelessWidget {
  final int amount;
  final IconData icon;
  final Color color;

  const _RewardCurrencyAmount({
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 17),
        const SizedBox(width: 4),
        Text(
          '+$amount',
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _RewardStatus extends StatelessWidget {
  final String label;
  final Color color;

  const _RewardStatus({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        color: color,
        fontWeight: FontWeight.w800,
        fontSize: 12,
      ),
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
          title: 'Cosmic Shop',
          icon: Icons.storefront_rounded,
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF060E28),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.crystalCyan.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.monetization_on_rounded,
                          color: AppColors.royalGold,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${state.coins} Coins',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    Container(width: 1, height: 18, color: Colors.white24),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.diamond_rounded,
                          color: AppColors.crystalCyan,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${state.gems} Gems',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  children: [
                    _ShopItemCard(
                      icon: Icons.lightbulb_rounded,
                      iconColor: AppColors.royalGold,
                      title: '3x Puzzle Hints Pack',
                      subtitle: 'Currently owned: ${state.hints} Hints',
                      action: ArcadeButton(
                        onTap: () => state.buyShopItem(
                            coinCost: 250, gemCost: 0, addHints: 3),
                        child: const Text('250 🪙',
                            style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ShopItemCard(
                      icon: Icons.auto_awesome,
                      iconColor: const Color(0xFFFACC15),
                      title: 'Golden Nova Astronaut Suit',
                      subtitle: 'Changes your live mascot suit on Hub',
                      action: state.ownedSuits.contains(1)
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
                                  style:
                                      TextStyle(fontWeight: FontWeight.w900)),
                            ),
                    ),
                    const SizedBox(height: 10),
                    _ShopItemCard(
                      icon: Icons.rocket_launch_rounded,
                      iconColor: const Color(0xFF22D3EE),
                      title: 'Cyber Neon Astronaut Suit',
                      subtitle: 'Glowing cyan & purple space armor',
                      action: state.ownedSuits.contains(2)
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
                                  style:
                                      TextStyle(fontWeight: FontWeight.w900)),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ShopItemCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget action;

  const _ShopItemCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0A173B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.crystalCyan.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: iconColor.withValues(alpha: 0.45)),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.mutedBlue,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          action,
        ],
      ),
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
        final currentDay = state.dailyStreakDay.clamp(1, 7);
        final claimedToday = state.dailyClaimedToday;
        final claimedDay = claimedToday
            ? (currentDay == 7 ? 7 : (currentDay - 1).clamp(1, 7))
            : null;
        return _ArcadeModalFrame(
          title: '7-Day Daily Bonus',
          icon: Icons.calendar_month_rounded,
          widthFactor: 0.92,
          heightFactor: 0.64,
          backgroundColors: const [Color(0xFF091440), Color(0xFF030A28)],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 126,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 4,
                        color: const Color(0xFF07547A),
                      ),
                    ),
                    ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: 7,
                      separatorBuilder: (_, __) => const SizedBox(width: 9),
                      itemBuilder: (_, index) {
                        final day = index + 1;
                        final claimed = day < currentDay || day == claimedDay;
                        final active = day == currentDay && !claimedToday;
                        return Container(
                          width: 78,
                          margin: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: claimed
                                  ? const [
                                      Color(0xFF064B39),
                                      Color(0xFF062C2A),
                                    ]
                                  : const [
                                      Color(0xFF0A214C),
                                      Color(0xFF071432),
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: claimed
                                  ? const Color(0xFF30D59B)
                                  : active
                                      ? const Color(0xFFFFD638)
                                      : const Color(0xFF0D527E),
                              width: 1.4,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Text(
                                day == 7 ? 'Day 7 ★' : 'Day $day',
                                style: TextStyle(
                                  color: claimed
                                      ? const Color(0xFF35E6A3)
                                      : const Color(0xFFBDEFFF),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              if (claimed)
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF18CA72),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 19,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.monetization_on_rounded,
                                  color: Color(0xFFFFD638),
                                  size: 28,
                                ),
                              Text(
                                '${day * 200}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 44,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () async {
                      if (await state.claimDailyBonus()) {
                        await FeedbackService.dailyBonus();
                      }
                    },
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: claimedToday
                              ? const [
                                  Color(0xFF245A8C),
                                  Color(0xFF152C64),
                                ]
                              : const [
                                  Color(0xFF246CB4),
                                  Color(0xFF15366F),
                                ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: claimedToday
                              ? const Color(0xFF5EB5EF)
                              : const Color(0xFF58C9FF),
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x6655CFFF),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          claimedToday
                              ? 'Come Back Tomorrow ✓'
                              : 'Claim Day $currentDay Bonus!',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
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
      title: 'Rate Game Box',
      icon: Icons.star_rounded,
      widthFactor: 0.86,
      heightFactor: 0.72,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Enjoying Game Box?'),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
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
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;
        final activePlanet = kPlanets.firstWhere(
          (planet) =>
              planet.id == state.selectedPlanetId &&
              state.isPlanetUnlocked(planet.id),
          orElse: () => kPlanets.firstWhere(
            (planet) => state.isPlanetUnlocked(planet.id),
            orElse: () => kPlanets.first,
          ),
        );

        return _ArcadeModalFrame(
          title: 'Player Profile',
          icon: Icons.person_rounded,
          widthFactor: 0.86,
          heightFactor: 0.48,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _ctrl,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Player Name',
                  filled: true,
                  fillColor: Colors.black38,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    Icon(
                      activePlanet.emblem,
                      color: activePlanet.glowColor,
                      size: 21,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        activePlanet.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.stars_rounded,
                      color: AppColors.royalGold,
                      size: 19,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Level ${state.playerLevel}',
                      style: const TextStyle(
                        color: AppColors.royalGold,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ArcadeButton(
                gradient: const [
                  AppColors.playGreenTop,
                  AppColors.playGreenBot
                ],
                onTap: () async {
                  await state.updateProfileName(_ctrl.text);
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: const Text(
                  'Save Profile',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// 8. SETTINGS SCREEN (Music, Sound, Vibration & Reset Progress)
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
          widthFactor: 0.84,
          heightFactor: 0.84,
          fitContent: true,
          backgroundColors: const [Color(0xFF1E293B), Color(0xFF111827)],
          child: StatefulBuilder(
            builder: (context, setAudioState) {
              final audio = AudioManager.instance;
              final screenSize = MediaQuery.sizeOf(context);
              return ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: screenSize.width * 0.84 - 32,
                  maxHeight: screenSize.height * 0.84 - 120,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SettingsToggle(
                        title: 'Background Music',
                        icon: Icons.music_note_rounded,
                        badgeColor: const Color(0xFF9FA8FA),
                        value: audio.musicEnabled,
                        onChanged: (enabled) {
                          unawaited(
                            audio.setMusicEnabled(enabled).then((_) {
                              if (context.mounted) setAudioState(() {});
                            }),
                          );
                        },
                      ),
                      _SettingsVolumeControl(
                        title: 'Music Volume',
                        value: audio.musicVolume,
                        onChanged: (value) {
                          unawaited(
                            audio.setMusicVolume(value).then((_) {
                              if (context.mounted) setAudioState(() {});
                            }),
                          );
                        },
                      ),
                      const SizedBox(height: 5),
                      _SettingsToggle(
                        title: 'Sound Effects',
                        icon: Icons.volume_up_rounded,
                        badgeColor: const Color(0xFFF2AEFC),
                        value: FeedbackService.soundEnabled,
                        onChanged: (enabled) async {
                          await state.toggleSound(enabled);
                          if (context.mounted) setAudioState(() {});
                        },
                      ),
                      _SettingsVolumeControl(
                        title: 'SFX Volume',
                        value: audio.sfxVolume,
                        onChanged: (value) {
                          unawaited(
                            audio.setSfxVolume(value).then((_) {
                              if (context.mounted) setAudioState(() {});
                            }),
                          );
                        },
                      ),
                      const SizedBox(height: 5),
                      _SettingsToggle(
                        title: 'Haptic Vibration',
                        icon: Icons.auto_awesome_rounded,
                        badgeColor: const Color(0xFFF6BD4B),
                        value: FeedbackService.vibrationEnabled,
                        onChanged: (enabled) async {
                          await state.toggleVibration(enabled);
                          setAudioState(() {});
                        },
                      ),
                      const SizedBox(height: 14),
                      ArcadeButton(
                        gradient: const [Color(0xFFEF4444), Color(0xFF991B1B)],
                        onTap: () async {
                          await state.resetAllProgress();
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: const Text(
                          'Reset All Progress',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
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

class _SettingsVolumeControl extends StatelessWidget {
  final String title;
  final double value;
  final ValueChanged<double> onChanged;

  const _SettingsVolumeControl({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = value.clamp(0.0, 1.0).toDouble();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFFD4E5F5),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${(normalized * 100).round()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Slider(
            value: normalized,
            min: 0,
            max: 1,
            onChanged: onChanged,
            activeColor: const Color(0xFF7655E8),
            inactiveColor: Colors.white24,
          ),
        ],
      ),
    );
  }
}

class ResumeGameModal extends StatelessWidget {
  final Map<String, dynamic> progress;

  const ResumeGameModal({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    final planetId = progress['planetId'] as int;
    final planet = kPlanets.firstWhere((item) => item.id == planetId);
    final stage = progress['stage'] as int;
    final mistakes = progress['mistakes'] as int? ?? 0;
    return _ArcadeModalFrame(
      title: 'Resume Game',
      icon: Icons.play_circle_fill_rounded,
      fitContent: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${planet.name}  •  Level $stage',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your puzzle is waiting. Continue with $mistakes '
            '${mistakes == 1 ? 'mistake' : 'mistakes'} so far.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFD4E5F5),
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ArcadeButton(
                onTap: () => Navigator.of(context).pop(false),
                child: const Text(
                  'New Game',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 10),
              ArcadeButton(
                gradient: const [
                  AppColors.playGreenTop,
                  AppColors.playGreenBot,
                ],
                onTap: () => Navigator.of(context).pop(true),
                child: const Text(
                  'Resume',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsToggle extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color badgeColor;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsToggle({
    required this.title,
    required this.icon,
    required this.badgeColor,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.black, width: 1.5),
            ),
            child: Icon(icon, color: Colors.black87, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: const Color(0xFF7655E8),
            activeThumbColor: Colors.white,
            inactiveTrackColor: Colors.white24,
            inactiveThumbColor: Colors.white70,
          ),
        ],
      ),
    );
  }
}

// 9. EXIT CONFIRMATION SCREEN
class ExitConfirmModal extends StatelessWidget {
  const ExitConfirmModal({super.key});

  @override
  Widget build(BuildContext context) {
    return _ArcadeModalFrame(
      title: 'Exit Game Box?',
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
