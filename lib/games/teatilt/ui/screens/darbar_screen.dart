import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/sprites.dart';
import '../../core/audio/sound_board.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/palette.dart';
import '../../data/bikes.dart';
import '../../data/cities.dart';
import '../../data/goals.dart';
import '../../state/profile.dart';
import '../widgets/controls.dart';
import '../widgets/controls_picker.dart';
import '../widgets/ride_hero.dart';
import '../widgets/ornaments.dart';
import 'order_sheet.dart';
import 'ride_screen.dart';
import 'settings_screen.dart';
import 'shell.dart';

class DarbarScreen extends StatelessWidget {
  const DarbarScreen({
    super.key,
    required this.onOpen,
    this.onExitHub,
  });

  final ValueChanged<ShellTab> onOpen;
  final VoidCallback? onExitHub;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();
    final next = profile.nextLevel;
    final farman = profile.todaysFarman;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Row(
          children: [
            _TopAction(
              icon: Icons.arrow_back_rounded,
              label: 'Hub',
              onTap: () {
                if (onExitHub != null) {
                  onExitHub!();
                  return;
                }
                SoundBoard.instance.stopEngine();
                Navigator.of(context).pop();
              },
            ),
            const Spacer(),
            _TopAction(
              icon: Icons.settings_outlined,
              label: 'Settings',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            InfoChip(text: formatCoins(profile.coins), coin: true),
            InfoChip(text: 'Rank ${profile.rank}'),
          ],
        ),
        const SizedBox(height: 22),
        Stack(
          children: [
            RideHero(bike: profile.bike, paint: profile.bikeColour, look: profile.look),
            Positioned(
              left: 16,
              top: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('TeaTilt', style: AppText.display(30)),
                  Text('Welcome, ${profile.playerName}', style: AppText.body(13, color: Palette.ivory, weight: 800)),
                ],
              ),
            ),
            Positioned(
              right: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xAA1C040A),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Next: ${next.title}',
                  style: AppText.strong(11, color: Palette.goldSoft),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _DailyReward(profile: profile),
        if (profile.goal ?? profile.nextBike case final target?) ...[
          const SizedBox(height: 12),
          _GoalCard(
              bike: target, profile: profile, isGoal: profile.goal != null, onOpen: () => onOpen(ShellTab.astabal)),
        ],
        if (!profile.tutorialDone) ...[
          const SizedBox(height: 22),
          _ClassCard(
              onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RideScreen(level: Cities.tutorial)),
                  )),
        ],
        const SizedBox(height: 24),
        const OrnamentTitle('Daily Royal Order'),
        const SizedBox(height: 10),
        _FarmanCard(
          farman: farman,
          done: profile.isFarmanDone(farman),
          onTap: () => showOrderSheet(context, farman.level),
        ),
        const SizedBox(height: 14),
        _NextRide(level: next, stars: profile.starsFor(next)),
        const SizedBox(height: 16),
        ShahiButton(
          label: 'Start delivery',
          onPressed: () => showOrderSheet(context, next),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ShahiButton(
                label: 'Controls',
                icon: Icons.sports_esports_outlined,
                filled: false,
                height: 50,
                onPressed: () => showControlsSheet(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ShahiButton(
                label: 'Cities',
                icon: Icons.map_outlined,
                filled: false,
                height: 50,
                onPressed: () => onOpen(ShellTab.shehar),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            _Tally(value: '${profile.totalStars}', label: 'Stars'),
            _Tally(value: '${profile.stat(Stat.deliveries)}', label: 'Deliveries'),
            _Tally(value: '${profile.stat(Stat.perfects)}', label: 'Perfect'),
          ],
        ),
      ],
    );
  }
}

class _FarmanCard extends StatelessWidget {
  const _FarmanCard({required this.farman, required this.done, required this.onTap});

  final DailyFarman farman;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final city = Cities.byId(farman.level.cityId);
    return Material(
      color: Palette.ivory,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: done ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${farman.level.title}, ${city.name}', style: AppText.title(18, color: Palette.ink)),
                    const SizedBox(height: 4),
                    Text(farman.rule.text, style: AppText.body(14, color: Palette.inkSoft, weight: 700)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              done
                  ? const Icon(Icons.verified_rounded, color: Palette.emerald, size: 30)
                  : Text('+${formatCoins(farman.reward)}', style: AppText.strong(16, color: Palette.emerald)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NextRide extends StatelessWidget {
  const _NextRide({required this.level, required this.stars});

  final Level level;
  final int stars;

  @override
  Widget build(BuildContext context) {
    final city = Cities.byId(level.cityId);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.maroonLine),
      ),
      child: Row(
        children: [
          Icon(level.weather.icon, color: Palette.goldSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Next: ${level.title}', style: AppText.strong(16)),
                Text('${city.name} · ${level.cupCount} × ${level.cup.name}',
                    style: AppText.body(13, color: Palette.ivoryDim)),
              ],
            ),
          ),
          StarRow(count: stars),
        ],
      ),
    );
  }
}

class _Tally extends StatelessWidget {
  const _Tally({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: AppText.title(24, color: Palette.goldSoft)),
          Text(label, style: AppText.body(13, color: Palette.ivoryDim)),
        ],
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.emerald,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.school_outlined, color: Palette.ivory, size: 32),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Riding School', style: AppText.title(19)),
                    const SizedBox(height: 2),
                    Text('Two minutes with the coach: race, brake, lanes, signals and turbo.',
                        style: AppText.body(14, color: Palette.ivory)),
                  ],
                ),
              ),
              const Icon(Icons.play_circle_fill_rounded, color: Palette.goldSoft, size: 36),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopAction extends StatelessWidget {
  const _TopAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.surface,
      shape: const StadiumBorder(side: BorderSide(color: Palette.gold, width: 1.5)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: Palette.goldSoft),
              const SizedBox(width: 6),
              Text(label, style: AppText.strong(14, color: Palette.goldSoft)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Seven-day login streak: a reason to open the app every day.
class _DailyReward extends StatelessWidget {
  const _DailyReward({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final ready = profile.dailyReady;
    final today = profile.dailyDay;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ready ? Palette.gold : Palette.maroonLine, width: ready ? 2 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.card_giftcard_rounded, color: Palette.goldSoft),
              const SizedBox(width: 8),
              Expanded(
                child: Text(ready ? 'Daily reward ready' : 'Come back tomorrow for day ${(today + 1) % 7 + 1}',
                    style: AppText.strong(15)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var d = 0; d < 7; d++)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: d < today || (!ready && d == today)
                          ? Palette.emerald
                          : (ready && d == today ? Palette.gold : Palette.maroon),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Text('Day ${d + 1}',
                            style: AppText.body(9,
                                color: ready && d == today ? Palette.maroonDeep : Palette.ivoryDim, weight: 800)),
                        Text('${Profile.dailyRewards[d]}',
                            style: AppText.strong(11, color: ready && d == today ? Palette.maroonDeep : Palette.ivory)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (ready) ...[
            const SizedBox(height: 10),
            ShahiButton(
              label: 'Claim ${formatCoins(Profile.dailyRewards[today])}',
              height: 46,
              onPressed: () async {
                final got = await profile.claimDaily();
                if (got > 0) {
                  SoundBoard.instance.play(Sfx.coin);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('+${formatCoins(got)} added')));
                  }
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// The bike the player is saving for, with how far along they are.
class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.bike, required this.profile, required this.isGoal, required this.onOpen});

  final Bike bike;
  final Profile profile;
  final bool isGoal;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final progress = (profile.coins / bike.price).clamp(0.0, 1.0);
    final affordable = profile.coins >= bike.price;
    final rankOk = profile.canBuy(bike);
    final status = !rankOk
        ? 'Reach rank ${bike.rank} (you are rank ${profile.rank})'
        : affordable
            ? 'You can buy it now!'
            : '${formatCoins(bike.price - profile.coins)} to go';

    return Material(
      color: Palette.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: affordable && rankOk ? Palette.gold : Palette.maroonLine),
          ),
          child: Row(
            children: [
              SizedBox(width: 96, height: 56, child: CustomPaint(painter: BikeSpritePainter(bike, bike.body))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isGoal ? 'Saving for' : 'Next bike',
                        style: AppText.body(12, color: Palette.goldSoft, weight: 800)),
                    Text(bike.name, style: AppText.strong(16)),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        color: Palette.gold,
                        backgroundColor: Palette.maroon,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(status, style: AppText.body(12, color: Palette.ivoryDim, weight: 700)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
