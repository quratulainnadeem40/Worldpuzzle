import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/audio/sound_board.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/app_text.dart';
import '../../data/cities.dart';
import '../../data/cups.dart';
import '../../data/goals.dart';
import '../../state/profile.dart';
import '../widgets/controls.dart';
import 'order_sheet.dart';

class InaamScreen extends StatelessWidget {
  const InaamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text('Rewards', style: AppText.display(32)),
          ),
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            indicatorColor: Palette.gold,
            dividerColor: Colors.transparent,
            labelColor: Palette.goldSoft,
            unselectedLabelColor: Palette.ivoryDim,
            labelStyle: AppText.strong(15),
            tabs: const [
              Tab(text: 'Achievements'),
              Tab(text: 'My records'),
              Tab(text: 'Cups'),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [_AchievementList(), _Fehrist(), _CupCollection()],
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementList extends StatelessWidget {
  const _AchievementList();

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();
    final farman = profile.todaysFarman;
    final done = profile.isFarmanDone(farman);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Palette.ivory,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Today's Royal Order", style: AppText.body(13, color: Palette.inkSoft, weight: 800)),
              const SizedBox(height: 2),
              Text(farman.level.title, style: AppText.title(20, color: Palette.ink)),
              const SizedBox(height: 4),
              Text('${farman.rule.text} · ${formatCoins(farman.reward)}',
                  style: AppText.body(14, color: Palette.inkSoft, weight: 700)),
              const SizedBox(height: 12),
              done
                  ? Text('Completed. A new Royal Order arrives tomorrow.',
                      style: AppText.strong(14, color: Palette.emerald))
                  : SizedBox(
                      height: 44,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: Palette.maroon),
                        onPressed: () => showOrderSheet(context, farman.level),
                        child: Text('Ride it', style: AppText.strong(15)),
                      ),
                    ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (final a in Achievements.all) _AchievementTile(achievement: a, profile: profile),
      ],
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.achievement, required this.profile});

  final Achievement achievement;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final a = achievement;
    final progress = (profile.stat(a.stat) / a.target).clamp(0.0, 1.0);
    final claimed = profile.isClaimed(a);
    final ready = profile.isReady(a);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ready ? Palette.maroonLight : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ready ? Palette.gold : Palette.maroonLine),
      ),
      child: Row(
        children: [
          Icon(
            claimed ? Icons.verified_rounded : Icons.emoji_events_outlined,
            color: claimed ? Palette.emeraldLight : Palette.goldSoft,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title, style: AppText.strong(16)),
                Text(a.description, style: AppText.body(13, color: Palette.ivoryDim)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    color: Palette.gold,
                    backgroundColor: Palette.maroonDeep,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (ready)
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Palette.gold,
                foregroundColor: Palette.maroonDeep,
                minimumSize: const Size(64, 44),
              ),
              onPressed: () {
                SoundBoard.instance.play(Sfx.coin);
                profile.claim(a);
              },
              child: Text('+${a.reward}', style: AppText.strong(14, color: Palette.maroonDeep)),
            )
          else
            Text(claimed ? 'Done' : formatCoins(a.reward),
                style: AppText.body(13, color: Palette.goldSoft, weight: 800)),
        ],
      ),
    );
  }
}

/// The player's own records: real numbers from their rides, per city and
/// in total. No made-up rivals.
class _Fehrist extends StatelessWidget {
  const _Fehrist();

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();
    final km = profile.stat(Stat.distance) / 1000;

    Widget tile(IconData icon, String label, String value) => Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Palette.gold.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Icon(icon, color: Palette.goldSoft, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value, style: AppText.title(18)),
                    Text(label, style: AppText.body(12, color: Palette.ivoryDim)),
                  ],
                ),
              ),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Text('Your own best rides. Beat them!', style: AppText.body(14, color: Palette.ivoryDim)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.3,
          children: [
            tile(Icons.emoji_events_outlined, 'Total best score', '${profile.totalScore}'),
            tile(Icons.star_rounded, 'Stars', '${profile.totalStars} / ${Cities.allLevels.length * 3}'),
            tile(Icons.local_cafe_outlined, 'Deliveries', '${profile.stat(Stat.deliveries)}'),
            tile(Icons.workspace_premium_outlined, '3-star deliveries', '${profile.stat(Stat.perfects)}'),
            tile(Icons.route_outlined, 'Distance ridden', '${km.toStringAsFixed(1)} km'),
            tile(Icons.paid_outlined, 'Coins earned', '${profile.stat(Stat.lifetimeCoins)}'),
          ],
        ),
        const SizedBox(height: 18),
        Text('Best score in each city', style: AppText.title(18)),
        const SizedBox(height: 8),
        for (final city in Cities.all)
          Builder(builder: (context) {
            final score = city.levels.fold(0, (sum, l) => sum + profile.bestScoreFor(l));
            final stars = city.levels.fold(0, (sum, l) => sum + profile.starsFor(l));
            final done = city.levels.where((l) => profile.starsFor(l) > 0).length;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: Palette.surface, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(city.name, style: AppText.strong(15)),
                        Text(done == 0 ? 'Not ridden yet' : '$done of ${city.levels.length} levels · ★ $stars',
                            style: AppText.body(12, color: Palette.ivoryDim)),
                      ],
                    ),
                  ),
                  Text(score == 0 ? '—' : '$score', style: AppText.strong(15, color: Palette.goldSoft)),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _CupCollection extends StatelessWidget {
  const _CupCollection();

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Text('Every cup behaves differently. New cups show up as you open new orders.',
            style: AppText.body(14, color: Palette.ivoryDim)),
        const SizedBox(height: 12),
        for (final cup in Cups.all) _CupTile(cup: cup, seen: profile.hasSeenCup(cup.id)),
      ],
    );
  }
}

class _CupTile extends StatelessWidget {
  const _CupTile({required this.cup, required this.seen});

  final CupType cup;
  final bool seen;

  @override
  Widget build(BuildContext context) {
    final firstLevel = Cities.allLevels.firstWhere((l) => l.cup.id == cup.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: seen ? Palette.gold : Palette.maroonLine),
      ),
      child: Row(
        children: [
          Icon(seen ? Icons.local_cafe : Icons.lock_outline, color: Palette.goldSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(seen ? cup.name : 'Unknown cup', style: AppText.strong(16)),
                Text(
                  seen ? cup.blurb : 'First appears in ${firstLevel.title}',
                  style: AppText.body(13, color: Palette.ivoryDim),
                ),
              ],
            ),
          ),
          if (seen)
            Text('×${cup.payMultiplier.toStringAsFixed(2)} pay',
                style: AppText.body(13, color: Palette.goldSoft, weight: 800)),
        ],
      ),
    );
  }
}
