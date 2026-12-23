import 'package:flutter/material.dart';

import '../config.dart';
import '../game/modes.dart';
import '../game/progress.dart';
import '../services/ads.dart';
import '../services/music.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/sheets.dart';
import '../widgets/ui.dart';
import 'game_screen.dart';
import 'shop_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  static bool _adsStarted = false;
  bool askExit = false;
  late final AnimationController pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    Music.start();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_adsStarted) {
        _adsStarted = true;
        await Ads.init(); // shows Google's consent form first where the law requires it
      }
      // Missed yesterday? Offer to save the streak.
      if (mounted && Streak.canSave && Store.geti('sk_offer') != today) {
        Store.seti('sk_offer', today);
        await showStreakSheet(context);
        if (mounted) setState(() {});
      }
    });
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  Future<void> _open({bool resume = false, GameMode mode = GameMode.classic}) async {
    await Navigator.of(context).push(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => GameScreen(resume: resume, mode: mode),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
    if (mounted) setState(() {});
  }

  Future<void> _sheet(Future<void> Function(BuildContext) open) async {
    await open(context);
    if (mounted) setState(() {});
  }

  Future<void> _shop() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShopScreen()));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final hasSave = Store.save != null;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: P.bg3,
        body: Stack(fit: StackFit.expand, children: [
          GameBackground(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                    child: Column(children: [
                      Row(children: [
                        RoundIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back to Hub',
                          size: 42,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 8),
                        StatPill(icon: 'coin', text: fmt(Store.coins)),
                        const SizedBox(width: 6),
                        StatPill(icon: 'flame', text: '${Streak.count}'),
                        const Spacer(),
                        RoundIconButton(icon: Icons.storefront_rounded, tooltip: 'Shop', size: 42, onTap: _shop),
                        const SizedBox(width: 6),
                        RoundIconButton(
                          icon: Icons.settings_rounded,
                          tooltip: 'Settings',
                          size: 42,
                          onTap: () => _sheet(showSettingsSheet),
                        ),
                      ]),
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const SizedBox(height: 6),
                              Image.asset('assets/block_blast/brand/logo_mark.png', height: 118, filterQuality: FilterQuality.medium),
                              const SizedBox(height: 8),
                              const FittedBox(fit: BoxFit.scaleDown, child: Word3D('BLOCK BLAST', size: 40)),
                              const SizedBox(height: 14),
                              _streakCard(),
                              const SizedBox(height: 14),
                              CandyButton(
                                hasSave ? 'Continue' : 'Play',
                                height: 62,
                                fontSize: 28,
                                leading: const Icon(Icons.play_arrow_rounded, color: P.goldInk, size: 36),
                                onTap: () => _open(resume: hasSave),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  Text('Classic best ', style: nun(13, color: P.soft)),
                                  Text(fmt(Store.best), style: nun(13)),
                                  if (hasSave) ...[
                                    const SizedBox(width: 10),
                                    GestureDetector(
                                      onTap: () {
                                        Store.save = null;
                                        _open();
                                      },
                                      child: Text('New game', style: nun(13, color: P.gold).copyWith(decoration: TextDecoration.underline, decorationColor: P.gold)),
                                    ),
                                  ],
                                ]),
                              ),
                              const SizedBox(height: 14),
                              Row(children: [
                                Expanded(child: _modeCard(GameMode.zen)),
                                const SizedBox(width: 8),
                                Expanded(child: _modeCard(GameMode.daily)),
                                const SizedBox(width: 8),
                                Expanded(child: _modeCard(GameMode.rush)),
                              ]),
                              const SizedBox(height: 12),
                              Row(children: [
                                Expanded(
                                  child: _smallButton('target', 'Missions', Missions.claimable, () => _sheet(showMissionsSheet)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _smallButton('trophy', '${Achievements.unlocked.length}/${Achievements.all.length}', 0,
                                      () => _sheet(showAchievementsSheet)),
                                ),
                              ]),
                            ]),
                          ),
                        ),
                      ),
                      Text('v$kAppVersion', style: nun(11, color: const Color(0x80B9C3FF), weight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          if (askExit) _exitPopup(),
        ]),
      ),
    );
  }

  Widget _streakCard() {
    final claim = Streak.canClaim;
    final done = Streak.doneToday;
    final lines = Streak.todayLines;
    return GestureDetector(
      onTap: () => _sheet(showStreakSheet),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
        decoration: BoxDecoration(
          color: P.dim,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: claim ? P.gold : const Color(0x26FFFFFF), width: claim ? 2.5 : 1),
        ),
        child: Row(children: [
          const GameIcon('flame', size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${Streak.count}-day streak', style: lil(19)),
              const SizedBox(height: 4),
              if (claim)
                Text('Reward ready! Tap to claim', style: nun(13, color: P.gold))
              else if (done)
                Text('Done for today. See you tomorrow!', style: nun(13, color: const Color(0xFF8CE99A)))
              else
                Row(children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: SizedBox(
                        height: 9,
                        child: Stack(children: [
                          Container(color: const Color(0x59000000)),
                          FractionallySizedBox(
                            widthFactor: (lines / Streak.goal).clamp(0.0, 1.0),
                            child: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [P.gold, P.goldDeep]))),
                          ),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('$lines/${Streak.goal} lines', style: nun(12, color: P.soft)),
                ]),
            ]),
          ),
          const SizedBox(width: 8),
          AnimatedBuilder(
            animation: pulse,
            builder: (_, child) => Transform.scale(scale: claim ? 1 + pulse.value * 0.15 : 1, child: child),
            child: Opacity(opacity: claim ? 1 : 0.7, child: const GameIcon('chest', size: 40)),
          ),
        ]),
      ),
    );
  }

  Widget _modeCard(GameMode m) {
    final info = kModes[m]!;
    String line;
    if (m == GameMode.daily) {
      line = dailyBonusClaimed ? 'Bonus won' : 'Goal ${fmt(kDailyTarget)}';
    } else {
      final b = bestFor(m);
      line = b > 0 ? 'Best ${fmt(b)}' : 'New';
    }
    return GestureDetector(
      onTap: () => _open(mode: m),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF5A6BDB), Color(0xFF4153BF)]),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Color(0xFF1C2470), offset: Offset(0, 4))],
        ),
        child: Column(children: [
          GameIcon(info.icon, size: 34),
          const SizedBox(height: 4),
          FittedBox(child: Text(info.title, style: lil(17))),
          FittedBox(child: Text(line, style: nun(11, color: P.soft))),
        ]),
      ),
    );
  }

  Widget _smallButton(String icon, String label, int badge, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(color: P.dim, borderRadius: BorderRadius.circular(16)),
        child: Stack(clipBehavior: Clip.none, children: [
          Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              GameIcon(icon, size: 28),
              const SizedBox(width: 8),
              Text(label, style: nun(15)),
            ]),
          ),
          if (badge > 0)
            Positioned(
              right: -4,
              top: -6,
              child: Container(
                constraints: const BoxConstraints(minWidth: 24),
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: P.danger, borderRadius: BorderRadius.circular(12)),
                child: Text('$badge', style: nun(13)),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _exitPopup() => Veil(
        child: PopupCard(
          iconData: Icons.logout_rounded,
          title: 'Close the app?',
          subtitle: 'Your progress is saved. See you soon!',
          children: [
            CandyButton('Stay', onTap: () => setState(() => askExit = false)),
            const SizedBox(height: 8),
            CandyButton('Back to Hub', style: BtnStyle.light, onTap: () => Navigator.of(context).pop()),
          ],
        ),
      );
}
