import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/model/hub_modal.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

class RewardsAndMoreScreen extends StatelessWidget {
  const RewardsAndMoreScreen({super.key});

  static const Color _background = Color(0xFF02072C);
  static const Color _cyan = Color(0xFF20DFFF);
  static const Color _blue = Color(0xFF0875E8);
  static const Color _deepBlue = Color(0xFF09245D);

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
            badge: state.achievementsNotificationCount,
            onTap: () => showHubModal(
              context,
              const AchievementsModal(),
            ),
          ),
          _FeatureCardItem(
            title: 'Rewards',
            subtitle: 'Claim gifts & bonuses',
            icon: Icons.card_giftcard_rounded,
            color: const Color(0xFFFF4EAA),
            badge: state.rewardsNotificationCount,
            onTap: () => showHubModal(
              context,
              const RewardsModal(),
            ),
          ),
          _FeatureCardItem(
            title: 'Shop',
            subtitle: 'Hints & Astronaut Suits',
            icon: Icons.storefront_rounded,
            color: const Color(0xFF00DFFF),
            onTap: () => showDialog(
              context: context,
              builder: (_) => const ShopModal(),
            ),
          ),
          _FeatureCardItem(
            title: 'Daily Bonus',
            subtitle: 'Day ${state.dailyStreakDay} streak reward',
            icon: Icons.calendar_month_rounded,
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
            onTap: () => showHubModal(
              context,
              const RateUsModal(),
            ),
          ),
        ];

        return Scaffold(
          backgroundColor: _background,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF020622),
                  Color(0xFF061B50),
                  Color(0xFF020A35),
                  Color(0xFF020622),
                ],
                stops: [0, 0.35, 0.75, 1],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // HEADER
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      14,
                      16,
                      12,
                    ),
                    child: Row(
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
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),

                        // COIN BALANCE
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF073A82),
                                Color(0xFF061A4B),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: _cyan,
                              width: 1.5,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x6600DFFF),
                                blurRadius: 12,
                                spreadRadius: -3,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.monetization_on_rounded,
                                color: Color(0xFFFFC928),
                                size: 17,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${state.coins}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // REWARD CARDS
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        const horizontalPadding = 14.0;
                        const topPadding = 5.0;
                        const bottomPadding = 10.0;
                        const spacing = 14.0;

                        final availableWidth = constraints.maxWidth -
                            horizontalPadding * 2 -
                            spacing;

                        final availableHeight = constraints.maxHeight -
                            topPadding -
                            bottomPadding -
                            spacing * 2;

                        final cellWidth = availableWidth / 2;
                        final cellHeight = availableHeight / 3;

                        final ratio = (cellWidth / cellHeight)
                            .clamp(0.62, 1.15)
                            .toDouble();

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
                            crossAxisCount: 2,
                            crossAxisSpacing: spacing,
                            mainAxisSpacing: spacing,
                            childAspectRatio: ratio,
                          ),
                          itemCount: features.length,
                          itemBuilder: (context, index) {
                            final item = features[index];

                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFF1768B7),
                                          Color(0xFF10447F),
                                          Color(0xFF102E63),
                                          Color(0xFF0A2455),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(21),
                                      border: Border.all(
                                        color: const Color(0xFF52CFFF),
                                        width: 1.6,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x6600BFFF),
                                          blurRadius: 13,
                                          spreadRadius: -5,
                                          offset: Offset(0, 3),
                                        ),
                                        BoxShadow(
                                          color: Color(0x55000000),
                                          blurRadius: 9,
                                          offset: Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(20),
                                        onTap: () {
                                          FeedbackService.navigation();
                                          item.onTap();
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 10,
                                          ),
                                          child: LayoutBuilder(
                                            builder: (context, cardSize) {
                                              final iconSize =
                                                  (cardSize.maxHeight * 0.27)
                                                      .clamp(26.0, 56.0);

                                              return Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  // COLORFUL ICON
                                                  Container(
                                                    width: iconSize,
                                                    height: iconSize,
                                                    decoration: BoxDecoration(
                                                      gradient: LinearGradient(
                                                        begin:
                                                            Alignment.topLeft,
                                                        end: Alignment
                                                            .bottomRight,
                                                        colors: [
                                                          item.color.withValues(
                                                            alpha: 0.32,
                                                          ),
                                                          item.color.withValues(
                                                            alpha: 0.09,
                                                          ),
                                                        ],
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        17,
                                                      ),
                                                      border: Border.all(
                                                        color: item.color
                                                            .withValues(
                                                          alpha: 0.65,
                                                        ),
                                                        width: 1.2,
                                                      ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: item.color
                                                              .withValues(
                                                            alpha: 0.32,
                                                          ),
                                                          blurRadius: 13,
                                                          spreadRadius: -4,
                                                        ),
                                                      ],
                                                    ),
                                                    child: Icon(
                                                      item.icon,
                                                      color: item.color,
                                                      size: iconSize * 0.53,
                                                      shadows: [
                                                        Shadow(
                                                          color: item.color
                                                              .withValues(
                                                            alpha: 0.75,
                                                          ),
                                                          blurRadius: 12,
                                                        ),
                                                      ],
                                                    ),
                                                  ),

                                                  const SizedBox(height: 5),

                                                  // CARD TITLE
                                                  Text(
                                                    item.title,
                                                    maxLines: 2,
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: Colors.white,
                                                      letterSpacing: -0.2,
                                                    ),
                                                  ),

                                                  const SizedBox(height: 2),

                                                  // CARD SUBTITLE
                                                  Text(
                                                    item.subtitle,
                                                    maxLines: 2,
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      fontSize: 9.5,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: Color(0xFFD5F2FF),
                                                      height: 1.2,
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // NOTIFICATION BADGE
                                if (item.badge > 0)
                                  Positioned(
                                    right: -3,
                                    top: -5,
                                    child: Container(
                                      constraints: const BoxConstraints(
                                        minWidth: 23,
                                        minHeight: 23,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 3,
                                      ),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEF303D),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.5,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x66FF3030),
                                            blurRadius: 7,
                                          ),
                                        ],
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

                  // HOME BUTTON
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      14,
                      4,
                      14,
                      12,
                    ),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFF0A347A),
                            Color(0xFF061A4C),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(
                          color: _cyan,
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x6600DFFF),
                            blurRadius: 13,
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(19),
                          onTap: () => Navigator.of(context).pop(),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.home_rounded,
                                  color: Color(0xFFFFD52F),
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Home',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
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
        final claimedDay = claimedToday
            ? (currentDay == 7 ? 7 : (currentDay - 1).clamp(1, 7))
            : null;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: MediaQuery.sizeOf(context).height * 0.86,
            ),
            height: MediaQuery.sizeOf(context).height * 0.48,
            padding: const EdgeInsets.all(14),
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
              mainAxisSize: MainAxisSize.max,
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
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(top: 6, bottom: 4),
                    children: [
                      Container(
                        height: 134,
                        width: double.infinity,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF020622).withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color:
                                const Color(0xFF00CFFF).withValues(alpha: 0.65),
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
                                color: const Color(0xFF00CFFF)
                                    .withValues(alpha: 0.25),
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
                                final isClaimed =
                                    day < currentDay || day == claimedDay;
                                final isCurrent =
                                    day == currentDay && !claimedToday;
                                final isMegaDay = day == 7;

                                return GestureDetector(
                                  onTap: isCurrent
                                      ? () async {
                                          final claimed =
                                              await state.claimDailyBonus();
                                          if (claimed) {
                                            await FeedbackService.coin();
                                            await FeedbackService.gem();
                                          }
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
                                                        .withValues(
                                                            alpha: 0.25),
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
                                                  ? Icons
                                                      .workspace_premium_rounded
                                                  : Icons
                                                      .monetization_on_rounded,
                                              size: 30,
                                              color: isClaimed
                                                  ? const Color(0xFF37EFA0)
                                                      .withValues(alpha: 0.85)
                                                  : const Color(0xFFFFD52F),
                                            ),
                                            if (isClaimed)
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(2),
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
                            final claimed = await state.claimDailyBonus();
                            if (claimed) {
                              await FeedbackService.coin();
                              await FeedbackService.gem();
                            }
                          } else {
                            Navigator.of(context).pop();
                          }
                        },
                        child: Text(
                          claimedToday
                              ? 'Come Back Tomorrow ✓'
                              : 'Claim Day $currentDay (+$todayCoins)',
                          textAlign: TextAlign.center,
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
            isEquippedOrDone: false,
            onAction: () => state.buyShopItem(
              coinCost: 250,
              gemCost: 0,
              addHints: 3,
            ),
          ),
          _ShopEntry(
            title: 'Golden Nova Astronaut Suit',
            subtitle: 'Changes explorer suit theme',
            icon: Icons.auto_awesome_rounded,
            iconColor: const Color(0xFFFFD52F),
            badgeText: state.equippedSuitIndex == 0 ? 'Equipped ✓' : 'Equip',
            isCoinBadge: false,
            isEquippedOrDone: state.equippedSuitIndex == 0,
            onAction: () => state.equipSuit(0),
          ),
        ];

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: MediaQuery.of(context).size.height * 0.74,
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
                          label: 'Diamonds',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(color: Color(0xFF27DFFF), height: 1),
                const SizedBox(height: 10),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color:
                                        entry.iconColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(
                                      color: entry.iconColor
                                          .withValues(alpha: 0.35),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.title,
                                        softWrap: true,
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
                                        softWrap: true,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFFBDEFFF),
                                          height: 1.25,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: ArcadeButton(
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
                                    ],
                                    Text(
                                      entry.badgeText,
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
  final bool isEquippedOrDone;
  final VoidCallback onAction;

  const _ShopEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.badgeText,
    required this.isCoinBadge,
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
      id: 'golden_nova',
      name: 'Golden Nova Suit',
      tagline: 'Classic royal gold explorer armor',
      accent: Color(0xFFFFD52F),
      price: 0,
    ),
    _ExplorerSuitOption(
      id: 'nebula_pulse',
      name: 'Nebula Pulse Suit',
      tagline: 'Deep cyan & violet zero-G gear',
      accent: Color(0xFF27DFFF),
      price: 500,
    ),
    _ExplorerSuitOption(
      id: 'solar_flare',
      name: 'Solar Flare Suit',
      tagline: 'High-energy crimson starlight suit',
      accent: Color(0xFFFB7185),
      price: 900,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: MediaQuery.of(context).size.height * 0.78,
            ),
            width: MediaQuery.sizeOf(context).width * 0.92,
            height: MediaQuery.sizeOf(context).height * 0.74,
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
                    padding: const EdgeInsets.fromLTRB(1, 2, 1, 6),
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
                        final suitIndex = _suits.indexOf(suit);
                        final isEquipped = state.equippedSuitIndex == suitIndex;
                        final isOwned = suitIndex == 0 ||
                            state.ownedSuits.contains(suitIndex);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF06134A).withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isEquipped
                                  ? suit.accent
                                  : const Color(0xFF27DFFF)
                                      .withValues(alpha: 0.3),
                              width: isEquipped ? 1.8 : 1.2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color:
                                          suit.accent.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(
                                        color:
                                            suit.accent.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.shield_moon_rounded,
                                      color: suit.accent,
                                      size: 23,
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          suit.name,
                                          softWrap: true,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          suit.tagline,
                                          softWrap: true,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            height: 1.25,
                                            color: Color(0xFFBDEFFF),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ArcadeButton(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    borderRadius: 14,
                                    onTap: () {
                                      if (isOwned) {
                                        state.equipSuit(suitIndex);
                                      } else if (state.coins >= suit.price) {
                                        state.buyShopItem(
                                          coinCost: suit.price,
                                          gemCost: 0,
                                          unlockSuit: suitIndex,
                                        );
                                      }
                                    },
                                    child: Text(
                                      isEquipped
                                          ? 'Equipped ✓'
                                          : isOwned
                                              ? 'Equip'
                                              : '${suit.price} 🪙',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: isEquipped
                                            ? const Color(0xFF37EFA0)
                                            : Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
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
      },
    );
  }
}

class _ExplorerSuitOption {
  final String id;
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
