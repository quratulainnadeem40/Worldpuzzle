import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/app_text.dart';
import '../../data/cities.dart';
import '../../game/level_layout.dart';
import '../../game/road_theme.dart';
import '../../game/track.dart';
import '../../state/profile.dart';
import '../widgets/controls.dart';
import '../widgets/controls_picker.dart';
import 'ride_screen.dart';

/// The order card: everything the player needs to know before riding.
Future<void> showOrderSheet(BuildContext context, Level level) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _OrderSheet(level: level),
  );
}

class _OrderSheet extends StatelessWidget {
  const _OrderSheet({required this.level});

  final Level level;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();
    final city = Cities.byId(level.cityId);
    final farman = profile.todaysFarman;
    final isFarman = farman.level.id == level.id && !profile.isFarmanDone(farman);
    final newCup = !profile.hasSeenCup(level.cup.id);

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
      decoration: const BoxDecoration(
        color: Palette.ivory,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 14, 24, 24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(color: Palette.ivoryDim, borderRadius: BorderRadius.circular(3)),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              level.royal ? 'Royal Order · ${city.name}' : '${city.name} · Order ${level.number}',
              style: AppText.body(14, color: Palette.inkSoft, weight: 800),
            ),
            const SizedBox(height: 4),
            Text(level.title, style: AppText.display(30, color: Palette.ink)),
            const SizedBox(height: 18),
            _Row(icon: Icons.local_cafe_outlined, label: 'Order', value: '${level.cupCount} × ${level.cup.name}'),
            _Row(icon: Icons.place_outlined, label: 'Area', value: RoadTheme.of(level).area.name),
            _Row(icon: level.weather.icon, label: 'Weather', value: level.weather.label),
            _Row(icon: Icons.straighten, label: 'Distance', value: '${level.length.round()} m'),
            _Row(
              icon: Icons.star_rounded,
              label: 'Stars',
              value: '★★ ${(level.twoStarMark * 100).round()}% · ★★★ ${(level.threeStarMark * 100).round()}%',
              highlight: level.royal,
            ),
            const _Row(icon: Icons.card_giftcard_rounded, label: 'Rewards', value: 'Coins on the road + mystery gift'),
            const SizedBox(height: 12),
            _RoadPreview(level: level),
            const SizedBox(height: 10),
            _Note(text: level.weather.hint),
            if (newCup) ...[
              const SizedBox(height: 10),
              _Note(text: 'New cup — ${level.cup.name}: ${level.cup.blurb}', strong: true),
            ],
            if (isFarman) ...[
              const SizedBox(height: 10),
              _Note(
                  text: "Today's Royal Order: ${farman.rule.text} for ${formatCoins(farman.reward)} extra.",
                  strong: true),
            ],
            const SizedBox(height: 10),
            Material(
              color: const Color(0xFFEFE2C6),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => showControlsSheet(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.sports_esports_outlined, color: Palette.inkSoft),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Controls: ${profile.controls.label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.strong(15, color: Palette.ink),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('Change', style: AppText.strong(14, color: Palette.emerald)),
                      const Icon(Icons.chevron_right_rounded, color: Palette.emerald),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            ShahiButton(
              label: 'Start ride',
              icon: Icons.two_wheeler,
              onPressed: () {
                profile.markCupSeen(level.cup.id);
                Navigator.of(context)
                  ..pop()
                  ..push(MaterialPageRoute(builder: (_) => RideScreen(level: level)));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value, this.highlight = false});

  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Palette.inkSoft),
          const SizedBox(width: 12),
          Text(label, style: AppText.body(15, color: Palette.inkSoft)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppText.strong(16, color: highlight ? Palette.emerald : Palette.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: strong ? const Color(0xFFE6EFE4) : const Color(0xFFEFE2C6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: AppText.body(14, color: strong ? Palette.emerald : Palette.inkSoft, weight: 700),
      ),
    );
  }
}

/// What this road has in store, and what is new on it.
class _RoadPreview extends StatelessWidget {
  const _RoadPreview({required this.level});
  final Level level;

  @override
  Widget build(BuildContext context) {
    final track = Track.forLevel(level);
    final layout = LevelLayout.generate(level, track);
    final turns = track.pieces.where((p) => p.isTurn && p.curvature.abs() > 1 / 45 && !p.isUTurn).length;
    final uTurns = track.pieces.where((p) => p.isUTurn).length;
    int count(FeatureKind k) => layout.features.where((f) => f.kind == k).length;

    final items = <(IconData, String)>[
      if (count(FeatureKind.breaker) > 0) (Icons.speed, '${count(FeatureKind.breaker)} breakers'),
      if (count(FeatureKind.pothole) > 0) (Icons.warning_amber_rounded, '${count(FeatureKind.pothole)} potholes'),
      if (uTurns > 0) (Icons.u_turn_left, '$uTurns U-turn${uTurns > 1 ? 's' : ''}'),
      if (turns > 0) (Icons.turn_sharp_right, '$turns sharp turns'),
      if (layout.signals.isNotEmpty) (Icons.traffic, '${layout.signals.length} chowks'),
      if (layout.crossings.isNotEmpty) (Icons.directions_walk, '${layout.crossings.length} crossings'),
      if (count(FeatureKind.mud) > 0) (Icons.water_drop, '${count(FeatureKind.mud)} mud'),
      if (count(FeatureKind.works) > 0) (Icons.construction, '${count(FeatureKind.works)} lane closures'),
      if (level.cutIns) (Icons.call_split, 'Cut-ins'),
    ];

    final first = [
      ...layout.features.map((f) => (
            f.x,
            switch (f.kind) {
              FeatureKind.breaker => 'a speed breaker',
              FeatureKind.pothole => 'a pothole',
              FeatureKind.mud => 'mud',
              FeatureKind.works => 'a lane closure',
            }
          )),
      ...layout.signals.map((s) => (s.x, 'a signal')),
      ...layout.crossings.map((c) => (c.x, 'a zebra crossing')),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    final fresh = switch (level.global) {
      1 => 'Speed breakers',
      2 => 'Potholes — steer around them',
      3 => 'Traffic signals',
      4 => 'Zebra crossings',
      5 => 'Busier, faster traffic',
      6 => 'Your first Royal order: keep 95%',
      7 => 'Vehicles cutting in',
      8 => 'Riding at night',
      9 => 'Rain and mud',
      10 => 'Strong wind',
      11 => 'Construction zones',
      _ => null,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Palette.ivoryDim),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('On this road', style: AppText.body(13, color: Palette.inkSoft, weight: 800)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (icon, text) in items)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFEFE2C6), borderRadius: BorderRadius.circular(999)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: Palette.inkSoft),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(12, color: Palette.ink, weight: 800),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (first.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('First up: ${first.first.$2} after ${first.first.$1.round()} m',
                style: AppText.body(13, color: Palette.ink, weight: 700)),
          ],
          if (fresh != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.fiber_new_rounded, color: Palette.emerald, size: 20),
                const SizedBox(width: 6),
                Expanded(child: Text(fresh, style: AppText.strong(13, color: Palette.emerald))),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
