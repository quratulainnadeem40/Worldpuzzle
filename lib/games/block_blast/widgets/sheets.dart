import 'package:flutter/material.dart';

import '../game/progress.dart';
import '../services/ads.dart';
import '../services/feedback.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../util.dart';
import 'ui.dart';

Future<void> _sheet(BuildContext context, Widget child) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => child,
    );

/// Small reward chip: coin icon + amount, plus power-up badges.
class RewardChips extends StatelessWidget {
  final Reward r;
  final double size;
  const RewardChips(this.r, {super.key, this.size = 14});

  @override
  Widget build(BuildContext context) {
    Widget chip(String icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
          GameIcon(icon, size: size + 6),
          const SizedBox(width: 2),
          Text(text, style: nun(size)),
        ]);
    return Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 2, children: [
      if (r.coins > 0) chip('coin', '${r.coins}'),
      if (r.undo > 0) chip('undo', '${r.undo}'),
      if (r.bomb > 0) chip('bomb', '${r.bomb}'),
      if (r.shuf > 0) chip('shuffle', '${r.shuf}'),
      if (r.hint > 0) chip('bulb', '${r.hint}'),
    ]);
  }
}

class _Bar extends StatelessWidget {
  final double value;
  final List<Color> colors;
  const _Bar(this.value, {this.colors = const [P.gold, P.goldDeep]});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 10,
        child: Stack(children: [
          Container(color: const Color(0x59000000)),
          FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: colors))),
          ),
        ]),
      ),
    );
  }
}

// =====================================================================
// Daily streak
// =====================================================================

Future<void> showStreakSheet(BuildContext context) => _sheet(context, const _StreakSheet());

class _StreakSheet extends StatefulWidget {
  const _StreakSheet();

  @override
  State<_StreakSheet> createState() => _StreakSheetState();
}

class _StreakSheetState extends State<_StreakSheet> {
  String? msg;

  void _claim() {
    final r = Streak.claim();
    if (r.coins == 0 && r.undo == 0) return;
    Fb.sfx('record');
    Fb.heavy();
    setState(() => msg = 'You got ${r.label}!');
  }

  Future<void> _save({required bool ad}) async {
    if (ad) {
      final ok = await Ads.showRewarded();
      if (!ok) {
        setState(() => msg = 'No ad available right now. Try again in a minute.');
        return;
      }
      Streak.save(free: true);
    } else if (!Streak.save()) {
      setState(() => msg = 'You need ${Streak.saveCost} coins');
      return;
    }
    Fb.sfx('record');
    setState(() => msg = 'Streak saved! Clear ${Streak.goal} lines today to keep it going.');
  }

  @override
  Widget build(BuildContext context) {
    final done = Streak.cycleDone;
    final claimDay = Streak.canClaim ? Streak.rewardDay : -1;
    return SheetFrame(title: 'Daily streak', children: [
      Row(children: [
        const GameIcon('flame', size: 54),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${Streak.count} ${Streak.count == 1 ? 'day' : 'days'}', style: lil(30, shadows: P.titleShadow)),
            Text(Streak.doneToday ? 'Today\'s goal is done. Come back tomorrow!' : 'Clear ${Streak.goal} lines today to keep your streak',
                style: nun(13, color: P.soft, weight: FontWeight.w700)),
          ]),
        ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Text('Today', style: nun(13, color: P.soft)),
        const SizedBox(width: 8),
        Expanded(child: _Bar(Streak.todayLines / Streak.goal)),
        const SizedBox(width: 8),
        Text('${Streak.todayLines.clamp(0, Streak.goal)}/${Streak.goal} lines', style: nun(13)),
      ]),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, cons) {
        final w = (cons.maxWidth - 6 * 6) / 7;
        return Row(children: [
          for (var d = 1; d <= 7; d++) ...[
            if (d > 1) const SizedBox(width: 6),
            _DayBox(day: d, width: w, ticked: d <= done && d != claimDay, claim: d == claimDay, next: !Streak.doneToday && d == done + 1),
          ],
        ]);
      }),
      const SizedBox(height: 14),
      if (msg != null)
        Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(msg!, textAlign: TextAlign.center, style: nun(15, color: P.gold))),
      if (Streak.canClaim)
        CandyButton('Claim day ${Streak.rewardDay} reward', leading: const GameIcon('chest', size: 30), onTap: _claim)
      else if (Streak.canSave) ...[
        Text('You missed yesterday! Save your ${Store.geti('sk_count')}-day streak:', textAlign: TextAlign.center, style: nun(14)),
        const SizedBox(height: 8),
        CandyButton('Save for ${Streak.saveCost} coins', leading: const GameIcon('coin', size: 28), onTap: () => _save(ad: false)),
        if (Ads.supported) ...[
          const SizedBox(height: 8),
          CandyButton('Watch an ad to save', style: BtnStyle.violet, leading: const Icon(Icons.play_circle_fill_rounded, color: Colors.white), onTap: () => _save(ad: true)),
        ],
      ] else
        CandyButton(Streak.doneToday ? 'See you tomorrow' : 'Play now', style: BtnStyle.light, onTap: () => Navigator.of(context).pop()),
    ]);
  }
}

class _DayBox extends StatelessWidget {
  final int day;
  final double width;
  final bool ticked, claim, next;
  const _DayBox({required this.day, required this.width, required this.ticked, required this.claim, required this.next});

  @override
  Widget build(BuildContext context) {
    final r = Streak.calendar[day - 1];
    final big = day == 7;
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        gradient: claim
            ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE066), Color(0xFFFFA94D)])
            : null,
        color: claim ? null : (ticked ? const Color(0x5537B24D) : P.sheetField),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: next ? P.gold : Colors.transparent, width: 2),
      ),
      child: Column(children: [
        Text('Day $day', style: nun(10, color: claim ? P.goldInk : P.soft)),
        const SizedBox(height: 2),
        SizedBox(
          height: 30,
          child: ticked
              ? const Icon(Icons.check_circle_rounded, color: Color(0xFF8CE99A), size: 28)
              : GameIcon(big ? 'chest' : (r.undo + r.bomb + r.shuf > 0 ? 'gift' : 'coin'), size: 28),
        ),
        const SizedBox(height: 2),
        FittedBox(child: Text(big ? 'BIG' : '${r.coins}', style: nun(11, color: claim ? P.goldInk : Colors.white))),
      ]),
    );
  }
}

// =====================================================================
// Daily missions
// =====================================================================

Future<void> showMissionsSheet(BuildContext context) => _sheet(context, const _MissionsSheet());

class _MissionsSheet extends StatefulWidget {
  const _MissionsSheet();

  @override
  State<_MissionsSheet> createState() => _MissionsSheetState();
}

class _MissionsSheetState extends State<_MissionsSheet> {
  String? msg;

  @override
  Widget build(BuildContext context) {
    final v = Missions.views;
    return SheetFrame(title: 'Daily missions', children: [
      Text('New missions every day. ${Missions.reward} coins each, +${Missions.allBonus} bonus for all three.',
          style: nun(13, color: P.soft, weight: FontWeight.w700)),
      const SizedBox(height: 12),
      for (var i = 0; i < v.length; i++)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: P.sheetField, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            GameIcon(v[i].claimed ? 'star' : 'target', size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(v[i].def.text, style: nun(15)),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(child: _Bar(v[i].progress, colors: v[i].done ? const [Color(0xFF37B24D), Color(0xFF8CE99A)] : const [P.gold, P.goldDeep])),
                  const SizedBox(width: 8),
                  Text('${fmt(v[i].value > v[i].def.target ? v[i].def.target : v[i].value)}/${fmt(v[i].def.target)}', style: nun(12, color: P.soft)),
                ]),
              ]),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 86,
              child: v[i].claimed
                  ? Center(child: Text('Done', style: nun(14, color: const Color(0xFF8CE99A))))
                  : v[i].done
                      ? CandyButton('Claim', height: 40, fontSize: 17, onTap: () {
                          final c = Missions.claim(i);
                          Fb.sfx('record');
                          setState(() => msg = '+$c coins!');
                        })
                      : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const GameIcon('coin', size: 20),
                          Text(' ${Missions.reward}', style: nun(14)),
                        ]),
            ),
          ]),
        ),
      if (msg != null) Text(msg!, textAlign: TextAlign.center, style: nun(16, color: P.gold)),
    ]);
  }
}

// =====================================================================
// Achievements
// =====================================================================

Future<void> showAchievementsSheet(BuildContext context) => _sheet(context, const _AchievementsSheet());

class _AchievementsSheet extends StatelessWidget {
  const _AchievementsSheet();

  @override
  Widget build(BuildContext context) {
    final done = Achievements.unlocked;
    final list = [...Achievements.all]..sort((a, b) => (done.contains(b.id) ? 1 : 0) - (done.contains(a.id) ? 1 : 0));
    return SheetFrame(title: 'Achievements  ${done.length}/${Achievements.all.length}', children: [
      Text('Unlock them to earn coins automatically.', style: nun(13, color: P.soft, weight: FontWeight.w700)),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, cons) {
        final w = (cons.maxWidth - 8) / 2;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final a in list)
            Opacity(
              opacity: done.contains(a.id) ? 1 : 0.55,
              child: Container(
                width: w,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: P.sheetField,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: done.contains(a.id) ? P.gold : Colors.transparent, width: 2),
                ),
                child: Row(children: [
                  done.contains(a.id) ? GameIcon(a.icon, size: 34) : const Icon(Icons.lock_rounded, color: P.soft, size: 30),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: nun(14)),
                      Text(a.desc, maxLines: 2, style: nun(11, color: P.soft, weight: FontWeight.w700)),
                      Text('+${a.coins} coins', style: nun(11, color: P.gold)),
                    ]),
                  ),
                ]),
              ),
            ),
        ]);
      }),
    ]);
  }
}
