import 'package:flutter/material.dart';

import '../config.dart';
import '../game/progress.dart';
import '../game/themes.dart';
import '../services/ads.dart';
import '../services/feedback.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/block_painter.dart';
import '../widgets/ui.dart';

/// Shop: themes, power-up packs and free coins.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _Pack {
  final String kind, icon, title;
  final int amount, price;
  const _Pack(this.kind, this.icon, this.title, this.amount, this.price);
}

const List<_Pack> _packs = [
  _Pack('undo', 'undo', 'Undo x3', 3, 50),
  _Pack('bomb', 'bomb', 'Bomb x2', 2, 70),
  _Pack('shuf', 'shuffle', 'Shuffle x3', 3, 70),
  _Pack('hint', 'bulb', 'Hint x5', 5, 60),
];

class _ShopScreenState extends State<ShopScreen> {
  String? toast;

  void _say(String t) {
    setState(() => toast = t);
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted && toast == t) setState(() => toast = null);
    });
  }

  void _theme(GameTheme t) {
    final owned = Store.ownedThemes.contains(t.id);
    if (!owned) {
      if (Store.coins < t.price) {
        _say('You need ${fmt(t.price - Store.coins)} more coins');
        Fb.medium();
        return;
      }
      Store.coins = Store.coins - t.price;
      Store.ownTheme(t.id);
      Fb.sfx('record');
      final a = Achievements.check();
      _say(a.isEmpty ? '${t.name} unlocked!' : '${t.name} unlocked! Achievement: ${a.first.title}');
    } else {
      Fb.sfx('pick');
    }
    Store.themeId = t.id;
    setState(() {});
  }

  void _pack(_Pack p) {
    if (Store.coins < p.price) {
      _say('You need ${fmt(p.price - Store.coins)} more coins');
      Fb.medium();
      return;
    }
    Store.coins = Store.coins - p.price;
    Store.addInv(p.kind, p.amount);
    Fb.sfx('record');
    _say('${p.title} added');
    setState(() {});
  }

  int get _adsLeft => Store.geti('adcoins_day') == today ? kAdCoinsPerDay - Store.geti('adcoins_n') : kAdCoinsPerDay;

  Future<void> _freeCoins() async {
    if (_adsLeft <= 0) {
      _say('Come back tomorrow for more free coins');
      return;
    }
    final ok = await Ads.showRewarded();
    if (!mounted) return;
    if (!ok) {
      _say('No ad available right now. Try again in a minute.');
      return;
    }
    if (Store.geti('adcoins_day') != today) {
      Store.seti('adcoins_day', today);
      Store.seti('adcoins_n', 0);
    }
    Store.addi('adcoins_n', 1);
    Store.coins = Store.coins + kAdCoins;
    Fb.sfx('record');
    _say('+$kAdCoins coins!');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: P.bg3,
      body: GameBackground(
        child: SafeArea(
          child: Stack(children: [
            Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
                child: Row(children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 28),
                  ),
                  Expanded(child: Text('Shop', style: lil(30, shadows: P.titleShadow))),
                  StatPill(icon: 'coin', text: fmt(Store.coins)),
                ]),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 28), children: [
                      if (Ads.supported) ...[
                        _freeCoinsCard(),
                        const SizedBox(height: 18),
                      ],
                      Text('Themes', style: lil(22)),
                      const SizedBox(height: 8),
                      for (final t in kThemes) _themeCard(t),
                      const SizedBox(height: 14),
                      Text('Power-ups', style: lil(22)),
                      Text('Used after your free ones run out in a game.', style: nun(13, color: P.soft, weight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      LayoutBuilder(builder: (context, cons) {
                        final w = (cons.maxWidth - 10) / 2;
                        return Wrap(spacing: 10, runSpacing: 10, children: [for (final p in _packs) SizedBox(width: w, child: _packCard(p))]);
                      }),
                    ]),
                  ),
                ),
              ),
            ]),
            if (toast != null)
              Positioned(
                left: 16,
                right: 16,
                bottom: 30,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(color: const Color(0xE6080A28), borderRadius: BorderRadius.circular(18)),
                      child: Text(toast!, textAlign: TextAlign.center, style: nun(15)),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _freeCoinsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF7048E8), Color(0xFFB197FC)]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0xFF3B1F9E), offset: Offset(0, 5))],
      ),
      child: Row(children: [
        const GameIcon('gift', size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Free coins', style: lil(22)),
            Text('Watch a short ad for +$kAdCoins coins. $_adsLeft left today.', style: nun(13, weight: FontWeight.w700)),
          ]),
        ),
        SizedBox(width: 92, child: CandyButton('Watch', height: 44, fontSize: 18, onTap: _freeCoins)),
      ]),
    );
  }

  Widget _themeCard(GameTheme t) {
    final owned = Store.ownedThemes.contains(t.id);
    final active = Store.themeId == t.id;
    final blocks = P.blockOf(t);
    return GestureDetector(
      onTap: () => _theme(t),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: RadialGradient(center: const Alignment(0, -1.2), radius: 1.6, colors: [t.bg1, t.bg2, t.bg3]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? P.gold : const Color(0x33FFFFFF), width: active ? 3 : 1.5),
          boxShadow: const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 5), blurRadius: 8)],
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [t.frameTop, t.frameBottom]),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: t.wellTop, borderRadius: BorderRadius.circular(8)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (var r = 0; r < 2; r++)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var c = 0; c < 4; c++)
                      Padding(padding: const EdgeInsets.all(1.5), child: BlockWidget(1 + ((r * 4 + c) % 7), size: 20, theme: t)),
                  ]),
              ]),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.name, style: lil(20, shadows: P.titleShadow)),
              const SizedBox(height: 2),
              Row(children: [for (var i = 1; i <= 7; i++) Container(width: 12, height: 12, margin: const EdgeInsets.only(right: 3), decoration: BoxDecoration(color: blocks[i], shape: BoxShape.circle))]),
            ]),
          ),
          SizedBox(
            width: 104,
            child: active
                ? Center(child: Text('In use', style: nun(15, color: P.gold)))
                : owned
                    ? CandyButton('Use', style: BtnStyle.light, height: 42, fontSize: 18, onTap: () => _theme(t))
                    : CandyButton(fmt(t.price), height: 42, fontSize: 18, leading: const GameIcon('coin', size: 22), onTap: () => _theme(t)),
          ),
        ]),
      ),
    );
  }

  Widget _packCard(_Pack p) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: P.dim, borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        GameIcon(p.icon, size: 44),
        const SizedBox(height: 4),
        Text(p.title, style: lil(18)),
        Text('You have ${Store.inv(p.kind)}', style: nun(12, color: P.soft, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        CandyButton(fmt(p.price), height: 40, fontSize: 17, leading: const GameIcon('coin', size: 20), onTap: () => _pack(p)),
      ]),
    );
  }
}
