import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/audio/sound_board.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/palette.dart';
import '../../core/sprites.dart';
import '../../data/bikes.dart';
import '../../data/wardrobe.dart';
import '../../state/profile.dart';
import '../widgets/controls.dart';
import '../widgets/ornaments.dart';

/// Astabal — the royal stable. Bikes, the rider's look and tray upgrades.
class AstabalScreen extends StatelessWidget {
  const AstabalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final coins = context.select<Profile, int>((p) => p.coins);
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Row(
              children: [
                Text('Garage', style: AppText.display(32)),
                const Spacer(),
                InfoChip(text: formatCoins(coins), coin: true),
              ],
            ),
          ),
          TabBar(
            indicatorColor: Palette.gold,
            dividerColor: Colors.transparent,
            labelColor: Palette.goldSoft,
            unselectedLabelColor: Palette.ivoryDim,
            labelStyle: AppText.strong(15),
            tabs: const [Tab(text: 'Bikes'), Tab(text: 'Rider'), Tab(text: 'Tray')],
          ),
          const Expanded(
            child: TabBarView(children: [_BikesTab(), _RiderTab(), _TrayTab()]),
          ),
        ],
      ),
    );
  }
}

void _toast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

// ------------------------------------------------------------------- bikes

class _BikesTab extends StatefulWidget {
  const _BikesTab();

  @override
  State<_BikesTab> createState() => _BikesTabState();
}

class _BikesTabState extends State<_BikesTab> {
  late final PageController _pages = PageController(
    viewportFraction: 0.82,
    initialPage: Bikes.all.indexOf(context.read<Profile>().bike),
  );
  late int _index = Bikes.all.indexOf(context.read<Profile>().bike);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();
    final bike = Bikes.all[_index];
    final equipped = profile.bike;
    final owned = profile.ownsBike(bike);
    final paint = profile.paintFor(bike);

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 28),
      children: [
        SizedBox(
          height: 270,
          child: PageView.builder(
            controller: _pages,
            itemCount: Bikes.all.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) {
              final b = Bikes.all[i];
              final colour = BikePaints.colours[profile.paintFor(b)] ?? b.body;
              final locked = !profile.ownsBike(b) && !profile.canBuy(b);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ArchFrame(
                  fill: i == _index ? Palette.surfaceHigh : Palette.surface,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _tierColour(b.tier),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child:
                            Text('${b.tier.label} · ${b.engine}', style: AppText.strong(11, color: Palette.maroonDeep)),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 110,
                        width: 200,
                        child: Opacity(
                          opacity: locked ? 0.35 : 1,
                          child: CustomPaint(painter: BikeSpritePainter(b, colour)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(b.name, style: AppText.title(21)),
                      const SizedBox(height: 2),
                      Text(
                        profile.ownsBike(b)
                            ? (b.id == equipped.id ? 'Riding now' : 'In your stable')
                            : locked
                                ? 'Rank ${b.rank} needed'
                                : formatCoins(b.price),
                        style: AppText.body(14, color: Palette.goldSoft, weight: 800),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < Bikes.all.length; i++)
                  Container(
                    width: i == _index ? 18 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: profile.ownsBike(Bikes.all[i]) ? Palette.gold : Palette.maroonLine,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(bike.blurb, style: AppText.body(15, color: Palette.ivoryDim)),
              const SizedBox(height: 4),
              Text('${bike.engine} · ${bike.topKmh} km/h top speed',
                  style: AppText.strong(14, color: Palette.goldSoft)),
              if (bike.perk != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.auto_awesome, size: 16, color: Palette.gold),
                    const SizedBox(width: 6),
                    Expanded(child: Text(bike.perk!, style: AppText.strong(14, color: Palette.goldSoft))),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              StatBar(label: 'Top speed', value: bike.speedStat, compare: equipped.speedStat),
              StatBar(label: 'Pickup', value: bike.accelStat, compare: equipped.accelStat),
              StatBar(label: 'Brakes', value: bike.brakeStat, compare: equipped.brakeStat),
              StatBar(label: 'Handling', value: bike.handlingStat, compare: equipped.handlingStat),
              StatBar(label: 'Comfort', value: bike.comfortStat, compare: equipped.comfortStat),
              const SizedBox(height: 14),
              if (!owned && !profile.canBuy(bike))
                ShahiButton(label: 'Reach rank ${bike.rank} to unlock', filled: false, height: 50, onPressed: null)
              else if (!owned)
                ShahiButton(
                  label: 'Buy for ${formatCoins(bike.price)}',
                  onPressed: profile.coins >= bike.price
                      ? () async {
                          if (await profile.buyBike(bike)) {
                            SoundBoard.instance.play(Sfx.coin);
                            if (context.mounted) _toast(context, '${bike.name} is yours. Mubarak!');
                          }
                        }
                      : null,
                )
              else if (bike.id != equipped.id)
                ShahiButton(label: 'Ride this bike', onPressed: () => profile.selectBike(bike))
              else
                const ShahiButton(label: 'Riding now', filled: false, height: 50, onPressed: null),
              if (!owned && profile.coins < bike.price) ...[
                const SizedBox(height: 8),
                Text('You need ${formatCoins(bike.price - profile.coins)} more.',
                    style: AppText.body(13, color: Palette.ivoryDim)),
              ],
              if (!owned) ...[
                const SizedBox(height: 10),
                profile.goalBikeId == bike.id
                    ? ShahiButton(
                        label: 'Saving for this bike ✓',
                        filled: false,
                        height: 46,
                        onPressed: () => profile.setGoal(null),
                      )
                    : ShahiButton(
                        label: 'Set as saving goal',
                        icon: Icons.flag_outlined,
                        filled: false,
                        height: 46,
                        onPressed: () {
                          profile.setGoal(bike);
                          _toast(context, 'Goal set. Track it on the Home screen.');
                        },
                      ),
              ],
              if (owned) ...[
                const SizedBox(height: 22),
                const OrnamentTitle('Paint'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < BikePaints.colours.length; i++)
                      _Swatch(
                        colour: BikePaints.colours[i] ?? bike.body,
                        label: BikePaints.names[i],
                        selected: paint == i,
                        onTap: () => profile.paintBike(bike, i),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------- rider

class _RiderTab extends StatelessWidget {
  const _RiderTab();

  Future<void> _wear(BuildContext context, String key, int price, RiderLook next) async {
    final profile = context.read<Profile>();
    final hadIt = profile.ownsLook(key, price);
    if (!await profile.wear(key, price, next)) {
      if (context.mounted) _toast(context, 'You need ${formatCoins(price - profile.coins)} more');
      return;
    }
    if (!hadIt) SoundBoard.instance.play(Sfx.coin);
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();
    final look = profile.look;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Center(
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              color: const Color(0xFF4A4550),
              shape: BoxShape.circle,
              border: Border.all(color: Palette.gold, width: 3),
            ),
            child: CustomPaint(painter: _RiderPreview(look, profile.bikeColour, profile.bike)),
          ),
        ),
        const SizedBox(height: 22),
        const OrnamentTitle('Skin tone'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < Wardrobe.skins.length; i++)
              _Swatch(
                colour: Wardrobe.skins[i].colour,
                label: Wardrobe.skins[i].name,
                selected: look.skin == i,
                onTap: () => _wear(context, 'skin:$i', 0, look.copyWith(skin: i)),
              ),
          ],
        ),
        const SizedBox(height: 20),
        const OrnamentTitle('Outfit'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < Wardrobe.outfits.length; i++)
              _Swatch(
                colour: Wardrobe.outfits[i].colour,
                label: Wardrobe.outfits[i].name,
                price: profile.ownsLook(Wardrobe.outfitKey(i), Wardrobe.outfits[i].price)
                    ? null
                    : Wardrobe.outfits[i].price,
                selected: look.outfit == i,
                onTap: () => _wear(context, Wardrobe.outfitKey(i), Wardrobe.outfits[i].price, look.copyWith(outfit: i)),
              ),
          ],
        ),
        const SizedBox(height: 20),
        const OrnamentTitle('Headwear'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final h in Headwear.values)
              ChoiceChip(
                label: Text(
                  profile.ownsLook(Wardrobe.headKey(h), h.price) ? h.label : '${h.label} · ${formatCoins(h.price)}',
                  style: AppText.strong(14, color: look.headwear == h ? Palette.maroonDeep : Palette.ivory),
                ),
                selected: look.headwear == h,
                selectedColor: Palette.gold,
                backgroundColor: Palette.maroonDeep,
                side: const BorderSide(color: Palette.gold),
                showCheckmark: false,
                onSelected: (_) => _wear(context, Wardrobe.headKey(h), h.price, look.copyWith(headwear: h)),
              ),
          ],
        ),
        if (look.headwear != Headwear.none) ...[
          const SizedBox(height: 14),
          Text('${look.headwear.label} colour', style: AppText.strong(14, color: Palette.goldSoft)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < Wardrobe.accents.length; i++)
                _Swatch(
                  colour: Wardrobe.accents[i].colour,
                  label: Wardrobe.accents[i].name,
                  price: profile.ownsLook(Wardrobe.accentKey(i), Wardrobe.accents[i].price)
                      ? null
                      : Wardrobe.accents[i].price,
                  selected: look.accent == i,
                  onTap: () =>
                      _wear(context, Wardrobe.accentKey(i), Wardrobe.accents[i].price, look.copyWith(accent: i)),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _RiderPreview extends CustomPainter {
  const _RiderPreview(this.look, this.bodyColour, this.bike);
  final RiderLook look;
  final Color bodyColour;
  final Bike bike;

  @override
  void paint(Canvas canvas, Size size) =>
      BikeSpritePainter(bike, bodyColour, rider: look, sideways: false).paint(canvas, size);

  @override
  bool shouldRepaint(covariant _RiderPreview old) =>
      old.look != look || old.bodyColour != bodyColour || old.bike.id != bike.id;
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.colour, required this.label, required this.selected, required this.onTap, this.price});

  final Color colour;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? price;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 64,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: colour,
                  shape: BoxShape.circle,
                  border: Border.all(color: selected ? Palette.ivory : Palette.maroonLine, width: selected ? 3 : 1.5),
                ),
                child: price != null ? const Icon(Icons.lock_outline, size: 18, color: Color(0xCCFFFFFF)) : null,
              ),
              const SizedBox(height: 4),
              Text(label,
                  style: AppText.body(11, color: Palette.ivoryDim, weight: 700), overflow: TextOverflow.ellipsis),
              if (price != null)
                Text(formatCoins(price!), style: AppText.body(10, color: Palette.goldSoft, weight: 800)),
            ],
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------- tray

class _TrayTab extends StatelessWidget {
  const _TrayTab();

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        _TrayCard(profile: profile, onMessage: (t) => _toast(context, t)),
      ],
    );
  }
}

class _TrayCard extends StatelessWidget {
  const _TrayCard({required this.profile, required this.onMessage});

  final Profile profile;
  final ValueChanged<String> onMessage;

  @override
  Widget build(BuildContext context) {
    final level = profile.trayLevel;
    final maxed = level >= TrayUpgrades.maxLevel;
    final price = maxed ? 0 : TrayUpgrades.prices[level + 1];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.maroonLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(TrayUpgrades.names[level], style: AppText.title(18)),
          const SizedBox(height: 4),
          Text('A steadier tray calms every cup. Matters most for glass and karak.',
              style: AppText.body(14, color: Palette.ivoryDim)),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 1; i <= TrayUpgrades.maxLevel; i++)
                Expanded(
                  child: Container(
                    height: 8,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: i <= level ? Palette.gold : Palette.maroonDeep,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (maxed)
            Text('Fully upgraded', style: AppText.strong(15, color: Palette.goldSoft))
          else
            ShahiButton(
              label: 'Upgrade to ${TrayUpgrades.names[level + 1]} · ${formatCoins(price)}',
              height: 52,
              onPressed: profile.coins >= price
                  ? () async {
                      if (await profile.upgradeTray()) {
                        SoundBoard.instance.play(Sfx.coin);
                        onMessage('Tray upgraded');
                      }
                    }
                  : null,
            ),
        ],
      ),
    );
  }
}

Color _tierColour(BikeTier t) => switch (t) {
      BikeTier.starter => const Color(0xFFCFC6B0),
      BikeTier.city => const Color(0xFF8CC7A8),
      BikeTier.pro => const Color(0xFF8FB8E6),
      BikeTier.heavy => Palette.gold,
    };
