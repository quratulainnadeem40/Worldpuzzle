import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/app_text.dart';
import '../../data/cities.dart';
import '../../state/profile.dart';
import '../widgets/controls.dart';
import '../widgets/masjid.dart';
import '../widgets/ornaments.dart';
import 'order_sheet.dart';

class SheharScreen extends StatelessWidget {
  const SheharScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Text('Cities', style: AppText.display(32)),
        const SizedBox(height: 4),
        Text('${profile.totalStars} of ${Cities.allLevels.length * 3} stars collected',
            style: AppText.body(14, color: Palette.ivoryDim)),
        const SizedBox(height: 20),
        for (final city in Cities.all) ...[
          _CitySection(city: city, profile: profile),
          const SizedBox(height: 26),
        ],
      ],
    );
  }
}

class _CitySection extends StatelessWidget {
  const _CitySection({required this.city, required this.profile});

  final City city;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final unlocked = profile.isCityUnlocked(city);
    final earned = city.levels.fold<int>(0, (s, l) => s + profile.starsFor(l));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 112,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: unlocked ? [city.skyTop, city.skyBottom] : [Palette.maroonLight, Palette.maroonDeep],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: 8,
                bottom: 0,
                width: 120,
                height: 84,
                child: CustomPaint(
                  painter: MasjidPainter(city.masjid, tint: unlocked ? null : Palette.jaali),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(city.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.title(24, color: unlocked ? Palette.maroonDeep : Palette.ivory)),
                          Text(city.tagline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(13, color: unlocked ? Palette.ink : Palette.ivoryDim, weight: 700)),
                          const SizedBox(height: 2),
                          Text('Final order: ${city.landmark}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  AppText.body(12, color: unlocked ? Palette.inkSoft : Palette.ivoryDim, weight: 600)),
                        ],
                      ),
                    ),
                    if (unlocked)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Palette.maroon.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text('$earned / ${city.levels.length * 3} ★',
                            style: AppText.strong(13, color: Palette.goldSoft)),
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.lock_outline, size: 16, color: Palette.goldSoft),
                          const SizedBox(width: 4),
                          Text('${city.starsToUnlock} ★ needed', style: AppText.strong(13, color: Palette.goldSoft)),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (unlocked) ...[
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.7,
            children: [
              for (final level in city.levels)
                _LevelTile(
                  level: level,
                  stars: profile.starsFor(level),
                  unlocked: profile.isLevelUnlocked(level),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.level, required this.stars, required this.unlocked});

  final Level level;
  final int stars;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final border = level.royal ? Palette.gold : Palette.maroonLine;
    final fill = level.royal ? Palette.surfaceHigh : Palette.surface;

    return Semantics(
      button: unlocked,
      label: '${level.title}, ${unlocked ? '$stars stars' : 'locked'}',
      child: GestureDetector(
        onTap: unlocked
            ? () => showOrderSheet(context, level)
            : () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Finish the previous order to open this one')),
                ),
        child: Opacity(
          opacity: unlocked ? 1 : 0.5,
          child: ArchFrame(
            fill: fill,
            border: border,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(
                  unlocked ? (level.royal ? Icons.workspace_premium_outlined : level.weather.icon) : Icons.lock_outline,
                  color: Palette.goldSoft,
                  size: 22,
                ),
                const SizedBox(height: 8),
                Text(
                  level.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(13, weight: 800),
                ),
                const SizedBox(height: 6),
                StarRow(count: stars, size: 15),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
