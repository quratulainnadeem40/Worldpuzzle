import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/app_text.dart';
import '../../data/cities.dart';
import '../../data/delivery_result.dart';
import '../../state/profile.dart';
import '../widgets/controls.dart';
import '../widgets/ornaments.dart';
import 'ride_screen.dart';
import 'shehar_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.outcome, this.onExitHub});

  final RideOutcome outcome;
  final VoidCallback? onExitHub;

  DeliveryResult get r => outcome.result;

  Level _nextLevel() => Cities.levelForGlobal(r.level.global + 1);

  void _exitHub(BuildContext context) {
    if (onExitHub != null) {
      onExitHub!();
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _openLevels(BuildContext context) async {
    final picked = await Navigator.of(context).push<Level>(
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          body: JaaliBackground(
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.arrow_back_rounded, color: Palette.ivory),
                        ),
                        Text('Select Order', style: AppText.title(20)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SheharScreen(
                      onPickLevel: (lvl) => Navigator.of(ctx).pop(lvl),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (picked != null && context.mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RideScreen(level: picked, onExitHub: onExitHub),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();
    final next = _nextLevel();
    final canGoNext = r.passed && profile.isLevelUnlocked(next);
    if (r.level.tutorial) return _TutorialDone(outcome: outcome, onExitHub: onExitHub);
    final cancelled = r.reason == EndReason.quit;
    final headline = switch (r.grade) {
      _ when cancelled => 'Cancelled by rider',
      Grade.failed => 'Chai spilled',
      _ => r.level.royal ? 'The Emperor is pleased' : 'Well done!',
    };

    return Scaffold(
      body: JaaliBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            children: [
              Text(headline, textAlign: TextAlign.center, style: AppText.tag(14)),
              const SizedBox(height: 8),
              Text(
                cancelled ? 'Delivery Cancelled' : r.grade.label,
                textAlign: TextAlign.center,
                style: AppText.display(34, color: r.passed ? Palette.ivory : Palette.danger),
              ),
              if (!cancelled) ...[
                const SizedBox(height: 12),
                Center(child: StarRow(count: r.stars, size: 40)),
              ],
              const SizedBox(height: 18),
              if (r.gift.amount > 0) ...[
                _GiftReveal(gift: r.gift),
                const SizedBox(height: 14),
              ],
              _Receipt(outcome: outcome),
              const SizedBox(height: 14),
              _Quote(text: r.customerLine),
              if (outcome.isNewBest) ...[
                const SizedBox(height: 10),
                const _Banner(icon: Icons.trending_up, text: 'New best score on this road'),
              ],
              if (outcome.farmanCompleted) ...[
                const SizedBox(height: 10),
                _Banner(
                    icon: Icons.verified_outlined,
                    text: "Today's Royal Order complete · +${formatCoins(outcome.farmanReward)}"),
              ],
              if (outcome.unlockedCity != null) ...[
                const SizedBox(height: 10),
                _Banner(icon: Icons.lock_open_rounded, text: '${outcome.unlockedCity!.name} is now open'),
              ],
              for (final a in outcome.readyAchievements) ...[
                const SizedBox(height: 10),
                _Banner(
                    icon: Icons.emoji_events_outlined, text: 'Reward ready: ${a.title}. Claim it in the Rewards tab.'),
              ],
              const SizedBox(height: 24),
              if (canGoNext)
                ShahiButton(
                  label: 'Next order',
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => RideScreen(level: next, onExitHub: onExitHub),
                      ),
                    );
                  },
                ),
              if (!r.passed)
                ShahiButton(
                  label: 'Try again',
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => RideScreen(level: r.level, onExitHub: onExitHub),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (r.passed) ...[
                    Expanded(
                      child: ShahiButton(
                        label: 'Ride again',
                        filled: false,
                        height: 50,
                        onPressed: () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => RideScreen(level: r.level, onExitHub: onExitHub),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: ShahiButton(
                      label: 'Levels',
                      filled: false,
                      height: 50,
                      onPressed: () => _openLevels(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ShahiButton(
                      label: 'Hub',
                      filled: false,
                      height: 50,
                      onPressed: () => _exitHub(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Receipt extends StatelessWidget {
  const _Receipt({required this.outcome});

  final RideOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final r = outcome.result;
    final secs = r.seconds.round();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Palette.ivory,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.gold, width: 3),
      ),
      child: Column(
        children: [
          if (r.reason == EndReason.quit) ...[
            // Nothing was delivered, so show how far the ride got instead.
            Text(_distance(r.distance), style: AppText.display(46, color: Palette.inkSoft)),
            Text('of ${_distance(r.level.length)} ridden before cancelling',
                textAlign: TextAlign.center, style: AppText.body(14, color: Palette.inkSoft, weight: 800)),
          ] else ...[
            Text('${r.chaiPercent}%', style: AppText.display(54, color: r.passed ? Palette.emerald : Palette.danger)),
            Text('chai delivered', style: AppText.body(14, color: Palette.inkSoft, weight: 800)),
          ],
          const SizedBox(height: 14),
          const Divider(color: Palette.gold, height: 1),
          const SizedBox(height: 10),
          _line('Time', '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}'),
          if (r.reason != EndReason.quit) _line('Delivery fare', formatCoins(r.basePay)),
          if (r.coins > 0) _line('Coins collected × ${r.coins}', formatCoins(r.coinPay)),
          if (r.gift.amount > 0) _line('Gift: ${r.gift.name}', formatCoins(r.gift.amount)),
          if (r.tip > 0) _line('Tip', formatCoins(r.tip)),
          if (r.streakBonus > 0) _line('Smooth streak ×${r.bestCombo}', formatCoins(r.streakBonus)),
          if (r.nearMissPay > 0) _line('Near misses × ${r.nearMisses}', formatCoins(r.nearMissPay)),
          if (r.challans > 0) _line('Fines × ${r.challans}', '− ${formatCoins(r.fines)}', bad: true),
          if (r.crashes > 0) _line('Accidents', '${r.crashes}', bad: true),
          if (outcome.farmanReward > 0) _line('Royal Order bonus', formatCoins(outcome.farmanReward)),
          const SizedBox(height: 8),
          const Divider(color: Palette.gold, height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('Total', style: AppText.title(22, color: Palette.ink)),
              const Spacer(),
              Text(formatCoins(r.total + outcome.farmanReward), style: AppText.title(22, color: Palette.ink)),
            ],
          ),
          if (r.passed) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text('Score ${r.score}', style: AppText.body(13, color: Palette.inkSoft, weight: 800)),
            ),
          ],
        ],
      ),
    );
  }

  static String _distance(double metres) =>
      metres >= 1000 ? '${(metres / 1000).toStringAsFixed(1)} km' : '${metres.round()} m';

  Widget _line(String label, String value, {bool bad = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: AppText.body(15, color: Palette.inkSoft, weight: 700)),
          const Spacer(),
          Text(value, style: AppText.strong(15, color: bad ? const Color(0xFFA2352A) : Palette.ink)),
        ],
      ),
    );
  }
}

class _Quote extends StatelessWidget {
  const _Quote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.maroonLine),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 20,
            backgroundColor: Color(0xFFD9A27C),
            child: Icon(Icons.person_rounded, color: Palette.maroon, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text('“$text”', style: AppText.body(15, weight: 700))),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.emerald,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Palette.ivory, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppText.strong(14))),
        ],
      ),
    );
  }
}

class _TutorialDone extends StatelessWidget {
  const _TutorialDone({required this.outcome, this.onExitHub});
  final RideOutcome outcome;
  final VoidCallback? onExitHub;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();
    final finished = outcome.result.reason == EndReason.delivered;
    return Scaffold(
      body: JaaliBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.school_outlined, size: 56, color: Palette.goldSoft),
                  const SizedBox(height: 12),
                  Text(finished ? 'Class complete' : 'Class left early',
                      textAlign: TextAlign.center, style: AppText.display(32)),
                  const SizedBox(height: 10),
                  Text(
                    finished
                        ? 'The coach says you are ready for real orders. Remember: smooth hands, slow over bumps, stop on red.'
                        : 'You can come back to Riding School any time from Home or Settings.',
                    textAlign: TextAlign.center,
                    style: AppText.body(16),
                  ),
                  if (outcome.tutorialReward > 0) ...[
                    const SizedBox(height: 18),
                    _Banner(
                        icon: Icons.payments_outlined,
                        text: 'The coach gave you ${formatCoins(outcome.tutorialReward)} to get started'),
                  ],
                  const SizedBox(height: 28),
                  ShahiButton(
                    label: 'Take the first order',
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => RideScreen(
                            level: profile.nextLevel,
                            onExitHub: onExitHub,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  ShahiButton(
                    label: 'Back to Hub',
                    filled: false,
                    height: 50,
                    onPressed: () {
                      if (onExitHub != null) {
                        onExitHub!();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The customer's gift pops out of a box when the result opens.
class _GiftReveal extends StatelessWidget {
  const _GiftReveal({required this.gift});
  final Gift gift;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.elasticOut,
      builder: (context, t, child) => Transform.scale(scale: 0.4 + 0.6 * t, child: child),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors:
                gift.rare ? const [Color(0xFFFFD86B), Color(0xFFE09A2C)] : const [Palette.surfaceHigh, Palette.surface],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Palette.gold, width: 2),
          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 6))],
        ),
        child: Row(
          children: [
            Icon(Icons.card_giftcard_rounded, size: 40, color: gift.rare ? Palette.maroonDeep : Palette.goldSoft),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mystery gift',
                      style: AppText.body(12, color: gift.rare ? Palette.maroonDeep : Palette.ivoryDim, weight: 800)),
                  Text(gift.name, style: AppText.display(22, color: gift.rare ? Palette.maroonDeep : Palette.ivory)),
                ],
              ),
            ),
            Text('+${formatCoins(gift.amount)}',
                style: AppText.display(22, color: gift.rare ? Palette.maroonDeep : Palette.goldSoft)),
          ],
        ),
      ),
    );
  }
}
