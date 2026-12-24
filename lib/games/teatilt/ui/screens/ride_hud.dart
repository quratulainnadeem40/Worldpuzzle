import 'package:flutter/material.dart';

import '../../core/sprites.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/palette.dart';
import '../../data/cities.dart';
import '../../game/hud_state.dart';
import '../../game/level_layout.dart';

/// Everything drawn over the street except the controls.
class RideHud extends StatelessWidget {
  const RideHud({
    super.key,
    required this.state,
    required this.level,
    required this.showTips,
    required this.onPause,
  });

  final HudState state;
  final Level level;
  final bool showTips;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    // One slim, see-through bar at the very top so the road ahead stays
    // clear. Messages float above the rider instead of covering the road.
    final showCoach = state.coach != null && level.global <= 4;
    final slosh = (state.forward.abs() > state.side.abs() ? state.forward.abs() : state.side.abs()).clamp(0.0, 1.0);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
              decoration: BoxDecoration(
                color: const Color(0xB31A0610),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: slosh > 0.72
                      ? Palette.danger
                      : Palette.gold.withValues(alpha: 0.6),
                  width: slosh > 0.72 ? 1.8 : 1.2,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      _RoundButton(icon: Icons.pause_rounded, label: 'Pause', onTap: onPause),
                      const SizedBox(width: 8),
                      Expanded(child: _ChaiMeter(chai: state.chai, level: level)),
                      const SizedBox(width: 8),
                      _CoinCount(coins: state.coins, magnetLeft: state.magnetLeft),
                      const SizedBox(width: 6),
                      if (state.signal != null)
                        _SignalLamp(light: state.signal!)
                      else
                        _Speed(kmh: state.speedKmh, nitro: state.nitroActive),
                    ],
                  ),
                  if (!level.tutorial) ...[
                    const SizedBox(height: 5),
                    _Progress(
                      level: level,
                      progress: state.progress,
                      metresLeft: state.metresLeft,
                    ),
                  ],
                ],
              ),
            ),
            if (state.hazard != null && !level.tutorial) ...[
              const SizedBox(height: 5),
              Align(
                alignment: Alignment.centerLeft,
                child: _HazardChip(hazard: state.hazard!),
              ),
            ],
            if (state.lesson != null) ...[
              const SizedBox(height: 6),
              _Lesson(text: state.lesson!),
            ] else if (showCoach) ...[
              const SizedBox(height: 6),
              _Lesson(text: state.coach!, title: 'Coach'),
            ],
          ],
        ),
      ),
    );
  }
}

class _HazardChip extends StatelessWidget {
  const _HazardChip({required this.hazard});
  final Hazard hazard;

  @override
  Widget build(BuildContext context) {
    final isFinish = hazard.kind == HazardKind.finish;
    final bg = isFinish ? Palette.emerald : const Color(0xCC1A0610);
    final border = isFinish ? Palette.goldSoft : Palette.gold;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hazardIcon(hazard.kind),
            size: 14,
            color: isFinish ? Palette.ivory : Palette.goldSoft,
          ),
          const SizedBox(width: 5),
          Text(
            '${hazard.label} · ${hazard.metres.round()} m',
            style: AppText.strong(11.5, color: Palette.ivory),
          ),
        ],
      ),
    );
  }
}

/// Speed as a small number, glowing orange during turbo.
class _Speed extends StatelessWidget {
  const _Speed({required this.kmh, required this.nitro});

  final double kmh;
  final bool nitro;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${kmh.round()}', style: AppText.title(18, color: nitro ? const Color(0xFFFFB27A) : Palette.ivory)),
          Text('km/h', style: AppText.body(9, color: Palette.goldSoft, weight: 800)),
        ],
      ),
    );
  }
}

/// Coins picked up this ride, with the magnet's remaining time as a ring.
class _CoinCount extends StatelessWidget {
  const _CoinCount({required this.coins, required this.magnetLeft});

  final int coins;
  final double magnetLeft;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.fromLTRB(4, 3, 10, 3),
      decoration: BoxDecoration(
        color: const Color(0xCC1A0610),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: magnetLeft > 0 ? const Color(0xFF6FD3FF) : Palette.gold, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (magnetLeft > 0)
                  CircularProgressIndicator(
                    value: magnetLeft,
                    strokeWidth: 2.5,
                    color: const Color(0xFF6FD3FF),
                    backgroundColor: Colors.transparent,
                  ),
                RawImage(image: Sprites.coin, width: 18, height: 18, filterQuality: FilterQuality.medium),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Text('$coins', style: AppText.title(16, color: Palette.goldSoft)),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.maroon,
      shape: const CircleBorder(side: BorderSide(color: Palette.gold, width: 2)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 36, height: 36, child: Icon(icon, size: 20, color: Palette.ivory, semanticLabel: label)),
      ),
    );
  }
}

class _ChaiMeter extends StatelessWidget {
  const _ChaiMeter({required this.chai, required this.level});

  final double chai;
  final Level level;

  int get _stars => chai >= level.threeStarMark
      ? 3
      : chai >= level.twoStarMark
          ? 2
          : 1;

  @override
  Widget build(BuildContext context) {
    final tutorial = level.tutorial;
    final danger = !tutorial && chai < 0.2;
    return Padding(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Row(
            children: [
              Text('Chai', style: AppText.body(13, color: Palette.goldSoft, weight: 800)),
              const SizedBox(width: 8),
              if (!tutorial)
                for (var i = 0; i < 3; i++)
                  Icon(Icons.star_rounded, size: 15, color: i < _stars ? Palette.gold : Palette.maroonLight),
              const Spacer(),
              Text('${(chai * 100).round()}%',
                  style: AppText.strong(15, color: danger ? Palette.danger : Palette.ivory)),
            ],
          ),
          const SizedBox(height: 4),
          LayoutBuilder(builder: (context, c) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                    height: 6,
                    decoration: BoxDecoration(color: Palette.maroonLight, borderRadius: BorderRadius.circular(4))),
                Container(
                  height: 6,
                  width: c.maxWidth * chai.clamp(0, 1),
                  decoration: BoxDecoration(
                      color: danger ? Palette.danger : Palette.gold, borderRadius: BorderRadius.circular(4)),
                ),
                // Ticks where the second and third star are lost.
                if (!tutorial)
                  for (final mark in [level.twoStarMark, level.threeStarMark])
                    Positioned(
                        left: c.maxWidth * mark - 1,
                        top: -3,
                        child: Container(width: 2, height: 12, color: Palette.ivory)),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({
    required this.level,
    required this.progress,
    required this.metresLeft,
  });

  final Level level;
  final double progress;
  final double metresLeft;

  @override
  Widget build(BuildContext context) {
    final orderLabel = level.global > 0 ? 'Order ${level.global} · ${level.title}' : level.title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                orderLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.strong(11, color: Palette.goldSoft),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.flag_rounded, size: 12, color: Palette.gold),
            const SizedBox(width: 3),
            Text(
              'Finish: ${metresLeft.round()} m',
              style: AppText.strong(11, color: Palette.ivory),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: Palette.maroon.withValues(alpha: 0.85),
                  color: Palette.gold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SignalLamp extends StatelessWidget {
  const _SignalLamp({required this.light});
  final SignalLight light;

  @override
  Widget build(BuildContext context) {
    Widget bulb(SignalLight l, Color c) => Container(
          width: 14,
          height: 14,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: light == l ? c : const Color(0xFF45454D),
            boxShadow: light == l ? [BoxShadow(color: c.withValues(alpha: 0.6), blurRadius: 8)] : null,
          ),
        );
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(color: const Color(0xFF2A2A30), borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          bulb(SignalLight.red, const Color(0xFFFF4D3D)),
          bulb(SignalLight.yellow, const Color(0xFFFFC23D)),
          bulb(SignalLight.green, const Color(0xFF3DDC84)),
        ],
      ),
    );
  }
}

class _Lesson extends StatelessWidget {
  const _Lesson({required this.text, this.title});
  final String text;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Container(
        key: ValueKey(text),
        padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
        decoration: BoxDecoration(
          color: Palette.ivory.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Palette.gold, width: 2),
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 14,
              backgroundColor: Palette.maroon,
              child: Icon(Icons.school_outlined, color: Palette.goldSoft, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) Text(title!, style: AppText.body(12, color: Palette.inkSoft, weight: 800)),
                  Text(text, style: AppText.strong(13.5, color: Palette.ink)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData hazardIcon(HazardKind kind) => switch (kind) {
      HazardKind.breaker => Icons.speed,
      HazardKind.pothole => Icons.warning_amber_rounded,
      HazardKind.signal => Icons.traffic,
      HazardKind.crossing => Icons.directions_walk,
      HazardKind.mud => Icons.water_drop,
      HazardKind.works => Icons.construction,
      HazardKind.finish => Icons.flag_rounded,
    };
