import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/model/hub_modal.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

class RewardsAndMoreScreen extends StatelessWidget {
  const RewardsAndMoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;
        final features = <_FeatureCardItem>[
          _FeatureCardItem(
            title: 'Achievements',
            subtitle: 'Milestone coin rewards',
            icon: Icons.emoji_events_rounded,
            color: const Color(0xFFFFD52F),
            badge: state.unclaimedAchievementsCount,
            onTap: () => showHubModal(context, const AchievementsModal()),
          ),
          _FeatureCardItem(
            title: 'Rewards',
            subtitle: 'Claim gifts & bonuses',
            icon: Icons.card_giftcard_rounded,
            color: const Color(0xFFFF6B9D),
            badge: state.unclaimedRewardsCount,
            onTap: () => showHubModal(context, const RewardsModal()),
          ),
          _FeatureCardItem(
            title: 'Shop',
            subtitle: 'Hints & Astronaut Suits',
            icon: Icons.storefront_rounded,
            color: const Color(0xFF00CFFF),
            onTap: () => showDialog(
              context: context,
              builder: (_) => const ShopModal(),
            ),
          ),
          _FeatureCardItem(
            title: 'Daily Bonus',
            subtitle: 'Day ${state.dailyStreakDay} streak reward',
            icon: Icons.calendar_today_rounded,
            color: const Color(0xFF37EFA0),
            badge: state.dailyBonusNotificationCount,
            onTap: () => showDialog(
              context: context,
              builder: (_) => const DailyBonusModal(),
            ),
          ),
          _FeatureCardItem(
            title: 'Explorer Suits',
            subtitle: 'Suits & how rewards work',
            icon: Icons.auto_awesome_rounded,
            color: const Color(0xFFD94DFF),
            onTap: () => showDialog(
              context: context,
              builder: (_) => const ExplorerSuitsModal(),
            ),
          ),
          _FeatureCardItem(
            title: 'Rate Us',
            subtitle: state.ratedApp ? 'Rated ✓' : 'Earn +100 Coins',
            icon: Icons.star_rounded,
            color: const Color(0xFFFFB51B),
            badge: state.rateUsNotificationCount,
            onTap: () => showHubModal(context, const RateUsModal()),
          ),
        ];

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF02072C),
                  Color(0xFF06134A),
                  Color(0xFF080B35),
                  Color(0xFF020622),
                ],
                stops: [0, .38, .76, 1],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Rewards & More',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF091A4A).withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFF00CFFF),
                              width: 1.4,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0xFF00CFFF),
                                blurRadius: 8,
                                spreadRadius: -3,
                              ),
                            ],
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.monetization_on_rounded,
                                  color: Color(0xFFFFB51B),
                                  size: 16,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '${state.coins}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 9),
                                const Icon(
                                  Icons.diamond_rounded,
                                  color: Color(0xFFD94DFF),
                                  size: 15,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${state.gems}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        const horizontalPadding = 14.0;
                        const topPadding = 6.0;
                        const bottomPadding = 10.0;
                        const crossSpacing = 14.0;
                        const mainSpacing = 14.0;
                        const rows = 3;
                        const cols = 2;

                        final usableWidth = constraints.maxWidth -
                            (horizontalPadding * 2) -
                            (crossSpacing * (cols - 1));
                        final usableHeight = constraints.maxHeight -
                            topPadding -
                            bottomPadding -
                            (mainSpacing * (rows - 1));

                        final cellWidth = usableWidth / cols;
                        final rawCellHeight = usableHeight / rows;
                        final cellHeight =
                            rawCellHeight > 96 ? rawCellHeight : 96.0;
                        final aspectRatio =
                            (cellWidth / cellHeight).clamp(0.55, 1.35);

                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            horizontalPadding,
                            topPadding,
                            horizontalPadding,
                            bottomPadding,
                          ),
                          physics: const BouncingScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            crossAxisSpacing: crossSpacing,
                            mainAxisSpacing: mainSpacing,
                            childAspectRatio: aspectRatio,
                          ),
                          itemCount: features.length,
                          itemBuilder: (context, idx) {
                            final item = features[idx];
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned.fill(
                                  child: ArcadeButton(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 12,
                                    ),
                                    borderRadius: 22,
                                    onTap: item.onTap,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: item.color
                                                .withValues(alpha: 0.15),
                                            borderRadius:
                                                BorderRadius.circular(15),
                                            border: Border.all(
                                              color: item.color
                                                  .withValues(alpha: 0.45),
                                            ),
                                          ),
                                          child: Icon(
                                            item.icon,
                                            color: item.color,
                                            size: 28,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          item.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFFBDEFFF),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (item.badge > 0)
                                  Positioned(
                                    right: 6,
                                    top: -5,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEF4444),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Text(
                                        '${item.badge}',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF091A4A).withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFF27DFFF),
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF00CFFF),
                            blurRadius: 10,
                            spreadRadius: -3,
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => Navigator.of(context).pop(),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.home_rounded,
                                  color: Color(0xFFFFD52F),
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Home',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FeatureCardItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final int badge;
  final VoidCallback onTap;

  const _FeatureCardItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.badge = 0,
    required this.onTap,
  });
}

/// 1. Daily Bonus Modal (Smooth Horizontal Card Flow, Zero Overflow)
class DailyBonusModal extends StatefulWidget {
  const DailyBonusModal({super.key});

  @override
  State<DailyBonusModal> createState() => _DailyBonusModalState();
}

class _DailyBonusModalState extends State<DailyBonusModal> {
  late final ScrollController _scrollController;

  static const double _cardWidth = 84;
  static const double _cardSpacing = 10;

  @override
  void initState() {
    super.initState();
    final currentDay = GameState.instance.dailyStreakDay.clamp(1, 7);
    final initialOffset =
        ((currentDay - 2).clamp(0, 6)) * (_cardWidth + _cardSpacing);
    _scrollController = ScrollController(initialScrollOffset: initialOffset);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;
        final currentDay = state.dailyStreakDay.clamp(1, 7);
        final todayCoins = currentDay * 200;
        final claimedToday = state.dailyClaimedToday;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF06134A),
                  Color(0xFF02072C),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFF27DFFF),
                width: 2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF00CFFF),
                  blurRadius: 14,
                  spreadRadius: -4,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_rounded,
                      color: Color(0xFFFFD52F),
                      size: 23,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        '7-Day Daily Bonus',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(color: Color(0xFF27DFFF), height: 1),
                const SizedBox(height: 14),
                Container(
                  height: 134,
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: const Color(0xFF020622).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF00CFFF).withValues(alpha: 0.65),
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 4,
                          color:
                              const Color(0xFF00CFFF).withValues(alpha: 0.25),
                        ),
                      ),
                      ListView.separated(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        itemCount: 7,
                        separatorBuilder: (_, __) =>
                            const SizedBox(width: _cardSpacing),
                        itemBuilder: (context, index) {
                          final day = index + 1;
                          final coins = day * 200;
                          final isClaimed = day < currentDay ||
                              (day == currentDay && claimedToday);
                          final isCurrent = day == currentDay && !claimedToday;
                          final isMegaDay = day == 7;

                          return GestureDetector(
                            onTap: isCurrent
                                ? () async {
                                    await state.claimDailyBonus();
                                  }
                                : null,
                            child: Container(
                              width: _cardWidth,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                gradient: isCurrent
                                    ? const LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0xFF00CFFF),
                                          Color(0xFF0753D7),
                                        ],
                                      )
                                    : isClaimed
                                        ? const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Color(0xFF0B3B2B),
                                              Color(0xFF062219),
                                            ],
                                          )
                                        : const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Color(0xFF091A4A),
                                              Color(0xFF040C2B),
                                            ],
                                          ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isCurrent
                                      ? const Color(0xFFFFD52F)
                                      : isClaimed
                                          ? const Color(0xFF37EFA0)
                                              .withValues(alpha: 0.75)
                                          : isMegaDay
                                              ? const Color(0xFF27DFFF)
                                                  .withValues(alpha: 0.7)
                                              : const Color(0xFF00CFFF)
                                                  .withValues(alpha: 0.25),
                                  width: isCurrent ? 2 : 1.2,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    isMegaDay ? 'Day $day ★' : 'Day $day',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: isCurrent
                                          ? Colors.white
                                          : isClaimed
                                              ? const Color(0xFF37EFA0)
                                              : const Color(0xFFBDEFFF),
                                    ),
                                  ),
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Icon(
                                        isMegaDay
                                            ? Icons.workspace_premium_rounded
                                            : Icons.monetization_on_rounded,
                                        size: 30,
                                        color: isClaimed
                                            ? const Color(0xFF37EFA0)
                                                .withValues(alpha: 0.85)
                                            : const Color(0xFFFFD52F),
                                      ),
                                      if (isClaimed)
                                        Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF08C94E),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.check_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                    ],
                                  ),
                                  Text(
                                    '$coins',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ArcadeButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  borderRadius: 16,
                  onTap: () async {
                    if (!state.dailyClaimedToday) {
                      await state.claimDailyBonus();
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                  child: Text(
                    claimedToday
                        ? 'Come Back Tomorrow ✓'
                        : 'Claim Day $currentDay (+$todayCoins)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 2. Cosmic Shop Modal (Clear Header, Coins & Gems Strip, Clean Cards)
class ShopModal extends StatelessWidget {
  const ShopModal({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;
        final items = <_ShopEntry>[
          _ShopEntry(
            title: '3x Puzzle Hints Pack',
            subtitle: 'Currently owned: ${state.hints} Hints',
            icon: Icons.lightbulb_rounded,
            iconColor: AppColors.royalGold,
            badgeText: '250',
            isCoinBadge: true,
            isGemBadge: false,
            isEquippedOrDone: false,
            onAction: () async {
              final success = await state.buyShopItem(
                coinCost: 250,
                gemCost: 0,
                addHints: 3,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? '3 hints added to your inventory.'
                        : 'Not enough coins to buy the hint pack.',
                  ),
                ),
              );
            },
          ),
          _ShopEntry(
            title: 'Golden Nova Astronaut Suit',
            subtitle: state.ownedSuits.contains(1)
                ? 'Changes your live mascot suit on Hub'
                : 'Unlock this suit for your explorer',
            icon: Icons.auto_awesome_rounded,
            iconColor: const Color(0xFFFFD52F),
            badgeText: state.equippedSuitIndex == 1
                ? 'Equipped ✓'
                : state.ownedSuits.contains(1)
                    ? 'Equip'
                    : '50',
            isCoinBadge: false,
            isGemBadge: !state.ownedSuits.contains(1),
            isEquippedOrDone: state.equippedSuitIndex == 1,
            onAction: () async {
              if (state.ownedSuits.contains(1)) {
                await state.equipSuit(1);
                return;
              }
              final success = await state.buyShopItem(
                coinCost: 0,
                gemCost: 50,
                unlockSuit: 1,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? 'Golden Nova suit unlocked and equipped.'
                        : 'Not enough gems to unlock this suit.',
                  ),
                ),
              );
            },
          ),
          _ShopEntry(
            title: 'Cyber Neon Astronaut Suit',
            subtitle: state.ownedSuits.contains(2)
                ? 'Glowing cyan & purple space armor'
                : 'Unlock this suit for your explorer',
            icon: Icons.shield_moon_rounded,
            iconColor: const Color(0xFF27DFFF),
            badgeText: state.equippedSuitIndex == 2
                ? 'Equipped ✓'
                : state.ownedSuits.contains(2)
                    ? 'Equip'
                    : '80',
            isCoinBadge: false,
            isGemBadge: !state.ownedSuits.contains(2),
            isEquippedOrDone: state.equippedSuitIndex == 2,
            onAction: () async {
              if (state.ownedSuits.contains(2)) {
                await state.equipSuit(2);
                return;
              }
              final success = await state.buyShopItem(
                coinCost: 0,
                gemCost: 80,
                unlockSuit: 2,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? 'Cyber Neon suit unlocked and equipped.'
                        : 'Not enough gems to unlock this suit.',
                  ),
                ),
              );
            },
          ),
        ];

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.78,
            ),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF06134A),
                  Color(0xFF02072C),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFF27DFFF),
                width: 2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF00CFFF),
                  blurRadius: 14,
                  spreadRadius: -4,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF27DFFF).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: Color(0xFF27DFFF),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Cosmic Shop',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF020622).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF27DFFF).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Flexible(
                        child: _CurrencyPill(
                          icon: Icons.monetization_on_rounded,
                          color: AppColors.royalGold,
                          value: '${state.coins}',
                          label: 'Coins',
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 22,
                        color: Colors.white54,
                      ),
                      Flexible(
                        child: _CurrencyPill(
                          icon: Icons.diamond_rounded,
                          color: const Color(0xFF27DFFF),
                          value: '${state.gems}',
                          label: 'Gems',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(color: Color(0xFF27DFFF), height: 1),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final entry = items[index];
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF06134A).withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: entry.isEquippedOrDone
                                ? const Color(0xFF27DFFF)
                                    .withValues(alpha: 0.65)
                                : const Color(0xFF27DFFF)
                                    .withValues(alpha: 0.25),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: entry.iconColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color:
                                      entry.iconColor.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Icon(
                                entry.icon,
                                color: entry.iconColor,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    entry.subtitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFBDEFFF),
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            ArcadeButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              borderRadius: 14,
                              onTap: entry.onAction,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (entry.isCoinBadge) ...[
                                    const Icon(
                                      Icons.monetization_on_rounded,
                                      size: 15,
                                      color: Color(0xFFFFD52F),
                                    ),
                                    const SizedBox(width: 4),
                                  ] else if (entry.isGemBadge) ...[
                                    const Icon(
                                      Icons.diamond_rounded,
                                      size: 15,
                                      color: Color(0xFF27DFFF),
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    entry.badgeText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: entry.isEquippedOrDone
                                          ? const Color(0xFF37EFA0)
                                          : Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CurrencyPill extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _CurrencyPill({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 19),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFFBDEFFF),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ShopEntry {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final String badgeText;
  final bool isCoinBadge;
  final bool isGemBadge;
  final bool isEquippedOrDone;
  final VoidCallback onAction;

  const _ShopEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.badgeText,
    required this.isCoinBadge,
    required this.isGemBadge,
    required this.isEquippedOrDone,
    required this.onAction,
  });
}

/// 3. Explorer Suits Modal + How Playing Gives Rewards Card
class ExplorerSuitsModal extends StatefulWidget {
  const ExplorerSuitsModal({super.key});

  @override
  State<ExplorerSuitsModal> createState() => _ExplorerSuitsModalState();
}

class _ExplorerSuitsModalState extends State<ExplorerSuitsModal> {
  static const _suits = <_ExplorerSuitOption>[
    _ExplorerSuitOption(
      id: 0,
      name: 'Classic Explorer Suit',
      tagline: 'Your original royal gold explorer armor',
      accent: Color(0xFFFFD52F),
      price: 0,
    ),
    _ExplorerSuitOption(
      id: 1,
      name: 'Golden Nova Astronaut Suit',
      tagline: 'A bright gold suit for your explorer',
      accent: Color(0xFF27DFFF),
      price: 50,
    ),
    _ExplorerSuitOption(
      id: 2,
      name: 'Cyber Neon Astronaut Suit',
      tagline: 'Glowing cyan & purple space armor',
      accent: Color(0xFFFB7185),
      price: 80,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final state = GameState.instance;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF06134A),
              Color(0xFF02072C),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFF27DFFF),
            width: 2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF00CFFF),
              blurRadius: 14,
              spreadRadius: -4,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFFD94DFF),
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Explorer Suits',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(color: Color(0xFF27DFFF), height: 1),
            const SizedBox(height: 12),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                children: [
                  Container(
                    padding: const EdgeInsets.all(13),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFF0753D7).withValues(alpha: 0.55),
                          const Color(0xFF02072C).withValues(alpha: 0.95),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.royalGold.withValues(alpha: 0.65),
                        width: 1.4,
                      ),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.emoji_events_rounded,
                              color: AppColors.royalGold,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'How Playing Gives Rewards',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          '• Clear levels & solve puzzles to earn bonus coins.\n'
                          '• Keep your Daily Bonus streak active for bigger rewards.\n'
                          '• Unlock milestone Achievements & spend coins on Suits or Hints.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFFBDEFFF),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ..._suits.map((suit) {
                    final isEquipped = state.equippedSuitIndex == suit.id;
                    final isOwned = state.ownedSuits.contains(suit.id);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF06134A).withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isEquipped
                              ? suit.accent
                              : const Color(0xFF27DFFF).withValues(alpha: 0.3),
                          width: isEquipped ? 1.8 : 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: suit.accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: suit.accent.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Icon(
                              Icons.shield_moon_rounded,
                              color: suit.accent,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  suit.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  suit.tagline,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFBDEFFF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          ArcadeButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            borderRadius: 14,
                            onTap: () => _equipOrBuySuit(state, suit),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!isOwned) ...[
                                  const Icon(
                                    Icons.diamond_rounded,
                                    size: 14,
                                    color: Color(0xFF27DFFF),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  isEquipped
                                      ? 'Equipped ✓'
                                      : isOwned
                                          ? 'Equip'
                                          : '${suit.price}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: isEquipped
                                        ? const Color(0xFF37EFA0)
                                        : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _equipOrBuySuit(
    GameState state,
    _ExplorerSuitOption suit,
  ) async {
    if (state.ownedSuits.contains(suit.id)) {
      await state.equipSuit(suit.id);
      if (mounted) setState(() {});
      return;
    }

    final success = await state.buyShopItem(
      coinCost: 0,
      gemCost: suit.price,
      unlockSuit: suit.id,
    );
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not enough gems to unlock this suit.')),
      );
    }
    setState(() {});
  }
}

class _ExplorerSuitOption {
  final int id;
  final String name;
  final String tagline;
  final Color accent;
  final int price;

  const _ExplorerSuitOption({
    required this.id,
    required this.name,
    required this.tagline,
    required this.accent,
    required this.price,
  });
}
