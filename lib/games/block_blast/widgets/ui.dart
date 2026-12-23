import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../util.dart';
import '../config.dart';
import '../game/progress.dart';
import '../services/music.dart';
import '../services/feedback.dart';
import '../services/storage.dart';
import '../theme.dart';

/// Glossy game icon from assets/block_blast/icons.
class GameIcon extends StatelessWidget {
  final String name;
  final double size;
  const GameIcon(this.name, {super.key, this.size = 24});

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/block_blast/icons/$name.svg', width: size, height: size);
}

/// Deep royal blue night background.
class GameBackground extends StatelessWidget {
  final Widget child;
  const GameBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: P.bg3, gradient: P.background),
      child: child,
    );
  }
}

/// Dark translucent HUD pill: icon + number.
class StatPill extends StatelessWidget {
  final String icon;
  final String text;
  const StatPill({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.only(left: 4, right: 14),
      decoration: BoxDecoration(
        color: P.dim,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        GameIcon(icon, size: 28),
        const SizedBox(width: 6),
        Text(text, style: nun(17)),
      ]),
    );
  }
}

/// Raised blue square button (pause, settings).
class RoundIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final String? tooltip;
  const RoundIconButton({super.key, required this.icon, required this.onTap, this.size = 46, this.tooltip});

  @override
  State<RoundIconButton> createState() => _RoundIconButtonState();
}

class _RoundIconButtonState extends State<RoundIconButton> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: GestureDetector(
        onTapDown: (_) => setState(() => down = true),
        onTapCancel: () => setState(() => down = false),
        onTapUp: (_) {
          setState(() => down = false);
          Fb.light();
          Fb.sfx('pick', vol: 0.4);
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 70),
          width: widget.size,
          height: widget.size,
          margin: EdgeInsets.only(top: down ? 3 : 0, bottom: down ? 0 : 3),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF5A6EE0), Color(0xFF3445B0)]),
            borderRadius: BorderRadius.circular(widget.size * 0.3),
            boxShadow: [
              BoxShadow(color: const Color(0xFF1C2470), offset: Offset(0, down ? 1 : 4)),
              const BoxShadow(color: Color(0x59000000), offset: Offset(0, 6), blurRadius: 10),
            ],
          ),
          child: Icon(widget.icon, color: Colors.white, size: widget.size * 0.55),
        ),
      ),
    );
  }
}

enum BtnStyle { gold, violet, glass, light }

/// Chunky 3D button that physically presses down.
class CandyButton extends StatefulWidget {
  final String label;
  final BtnStyle style;
  final VoidCallback onTap;
  final Widget? leading;
  final double fontSize;
  final double height;
  const CandyButton(this.label,
      {super.key, this.style = BtnStyle.gold, required this.onTap, this.leading, this.fontSize = 22, this.height = 56});

  @override
  State<CandyButton> createState() => _CandyButtonState();
}

class _CandyButtonState extends State<CandyButton> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    List<Color> grad = const [Color(0xFFFFE066), Color(0xFFFFA94D)];
    Color edge = const Color(0xFFC2410C);
    Color ink = P.goldInk;
    switch (widget.style) {
      case BtnStyle.gold:
        grad = const [Color(0xFFFFE066), Color(0xFFFFA94D)];
        edge = const Color(0xFFC2410C);
        ink = P.goldInk;
        break;
      case BtnStyle.violet:
        grad = const [Color(0xFFB197FC), Color(0xFF7048E8)];
        edge = const Color(0xFF3B1F9E);
        ink = Colors.white;
        break;
      case BtnStyle.glass:
      case BtnStyle.light:
        grad = const [Color(0xFF5A6BDB), Color(0xFF4153BF)];
        edge = const Color(0xFF1C2470);
        ink = Colors.white;
        break;
    }
    const depth = 6.0;
    return GestureDetector(
      onTapDown: (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: (_) {
        setState(() => down = false);
        Fb.sfx('pick', vol: 0.4);
        Fb.light();
        widget.onTap();
      },
      child: SizedBox(
        height: widget.height + depth,
        child: Stack(children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: widget.height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: edge,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [BoxShadow(color: Color(0x59000000), offset: Offset(0, 6), blurRadius: 12)],
              ),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 70),
            left: 0,
            right: 0,
            top: down ? depth - 1 : 0,
            height: widget.height,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: widget.label.isEmpty ? 8 : 18),
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: grad),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (widget.leading != null) widget.leading!,
                if (widget.leading != null && widget.label.isNotEmpty) const SizedBox(width: 10),
                if (widget.label.isNotEmpty)
                  Flexible(
                    child: Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: lil(widget.fontSize, color: ink)),
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Big 3D white number/title (score, logo).
class Text3D extends StatelessWidget {
  final String text;
  final double size;
  const Text3D(this.text, {super.key, required this.size});

  @override
  Widget build(BuildContext context) => Text(text, textAlign: TextAlign.center, style: lil(size, shadows: P.extrude));
}

/// Celebration word: gradient letters with a deep 3D extrusion (KING!, GREAT!, PERFECT!).
class Word3D extends StatelessWidget {
  final String text;
  final double size;
  final List<Color> fill;
  final Color edge;
  final Color edgeDeep;
  const Word3D(this.text,
      {super.key,
      required this.size,
      this.fill = const [Color(0xFFFFF6BF), Color(0xFFFFD43B), Color(0xFFFF922B)],
      this.edge = const Color(0xFFB3420A),
      this.edgeDeep = const Color(0xFF6B2400)});

  factory Word3D.styled(String text, double size, Color hint) {
    if (hint == const Color(0xFFFFFFFF)) {
      return Word3D(text,
          size: size, fill: const [Color(0xFFFFFFFF), Color(0xFFC9D2FF)], edge: const Color(0xFF5463C2), edgeDeep: const Color(0xFF2B3690));
    }
    if (hint == const Color(0xFFFF6FB5)) {
      return Word3D(text,
          size: size, fill: const [Color(0xFFFFE0F0), Color(0xFFFF6FB5), Color(0xFFC2255C)], edge: const Color(0xFF8A1A4E), edgeDeep: const Color(0xFF4A0B28));
    }
    return Word3D(text, size: size);
  }

  @override
  Widget build(BuildContext context) {
    final style = lil(size, height: 1);
    return Stack(children: [
      Transform.translate(
        offset: Offset(0, size * 0.06),
        child: Text(text,
            style: style.copyWith(color: edge, shadows: [
              Shadow(color: edgeDeep, offset: Offset(0, size * 0.06)),
              const Shadow(color: Color(0x80000000), offset: Offset(0, 10), blurRadius: 12),
            ])),
      ),
      ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: fill).createShader(r),
        child: Text(text, style: style),
      ),
    ]);
  }
}

/// White glossy orb power-up button with a red count badge.
class PowerOrb extends StatefulWidget {
  final String icon;
  final String label;
  final int count;
  final bool off;
  final bool armed;
  final VoidCallback onTap;
  const PowerOrb({super.key, required this.icon, required this.label, required this.count, required this.onTap, this.off = false, this.armed = false});

  @override
  State<PowerOrb> createState() => _PowerOrbState();
}

class _PowerOrbState extends State<PowerOrb> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: (_) {
        setState(() => down = false);
        Fb.light();
        widget.onTap();
      },
      child: SizedBox(
        width: 80,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 62,
            height: 64,
            child: Stack(clipBehavior: Clip.none, children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 70),
                left: 4,
                top: down ? 4 : 0,
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      center: Alignment(-0.3, -0.4),
                      radius: 0.9,
                      colors: [Color(0xFFFFFFFF), Color(0xFFE6EBFF), Color(0xFFAEB9F2)],
                      stops: [0, 0.35, 1],
                    ),
                    border: widget.armed ? Border.all(color: P.danger, width: 4) : null,
                    boxShadow: [
                      BoxShadow(color: const Color(0xFF26307E), offset: Offset(0, down ? 1 : 5)),
                      if (widget.armed) const BoxShadow(color: P.danger, blurRadius: 20),
                      const BoxShadow(color: Color(0x73000000), offset: Offset(0, 8), blurRadius: 12),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Opacity(opacity: widget.off ? 0.4 : 1, child: GameIcon(widget.icon, size: 32)),
                ),
              ),
              Positioned(
                right: -2,
                top: -6,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 26),
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: widget.count > 0 ? const [Color(0xFFFF6B81), Color(0xFFE03150)] : const [Color(0xFFFFE066), Color(0xFFFFA94D)],
                    ),
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: [BoxShadow(color: widget.count > 0 ? const Color(0xFF8A1029) : const Color(0xFFC2410C), offset: const Offset(0, 2))],
                  ),
                  child: widget.count > 0
                      ? Text('${widget.count}', style: nun(13))
                      : const Icon(Icons.add_rounded, size: 16, color: P.goldInk),
                ),
              ),
            ]),
          ),
          Text(widget.label, style: nun(13, color: P.soft)),
        ]),
      ),
    );
  }
}

/// Raised blue popup card with a gold badge on top.
class PopupCard extends StatelessWidget {
  final String? icon;
  final IconData? iconData;
  final String title;
  final String? subtitle;
  final List<Widget> children;
  const PopupCard({super.key, this.icon, this.iconData, required this.title, this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) {
    final hasBadge = icon != null || iconData != null;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.elasticOut,
      builder: (_, s, child) => Transform.scale(scale: s, child: Opacity(opacity: ((s - 0.6) / 0.4).clamp(0.0, 1.0), child: child)),
      child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
        Container(
          margin: EdgeInsets.only(top: hasBadge ? 46 : 0, bottom: 10),
          padding: EdgeInsets.fromLTRB(20, hasBadge ? 58 : 24, 20, 20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [P.card1, P.card2]),
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(color: P.cardEdge, offset: Offset(0, 10)),
              BoxShadow(color: Color(0x80000000), offset: Offset(0, 20), blurRadius: 40),
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, textAlign: TextAlign.center, style: lil(32, shadows: P.titleShadow)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, textAlign: TextAlign.center, style: nun(15, color: P.soft, weight: FontWeight.w700)),
            ],
            const SizedBox(height: 14),
            ...children,
          ]),
        ),
        if (hasBadge)
          Container(
            width: 92,
            height: 92,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: Alignment(-0.3, -0.4),
                colors: [Color(0xFFFFF3BF), Color(0xFFFFD43B), Color(0xFFF08C00)],
                stops: [0, 0.45, 1],
              ),
              boxShadow: [
                BoxShadow(color: Color(0xFF8F4A00), offset: Offset(0, 6)),
                BoxShadow(color: Color(0x66000000), offset: Offset(0, 10), blurRadius: 20),
              ],
            ),
            child: icon != null ? GameIcon(icon!, size: 56) : Icon(iconData, size: 48, color: const Color(0xFF8F4A00)),
          ),
      ]),
    );
  }
}

/// Dimmed full-screen layer with a centred popup.
class Veil extends StatelessWidget {
  final Widget child;
  const Veil({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: const Color(0xB8060820),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(22),
        child: SingleChildScrollView(
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380), child: child),
        ),
      ),
    );
  }
}

/// Rescue option row; the first one is highlighted in gold.
class OptionRow extends StatelessWidget {
  final String icon;
  final String title;
  final String? sub;
  final VoidCallback onTap;
  final bool highlight;
  const OptionRow({super.key, required this.icon, required this.title, this.sub, required this.onTap, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    final ink = highlight ? P.goldInk : Colors.white;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () {
          Fb.light();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: highlight ? null : P.sheetField,
            gradient: highlight
                ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE066), Color(0xFFFFA94D)])
                : null,
            borderRadius: BorderRadius.circular(18),
            boxShadow: highlight ? const [BoxShadow(color: Color(0xFFC2410C), offset: Offset(0, 4))] : null,
          ),
          child: Row(children: [
            SizedBox(width: 40, child: GameIcon(icon, size: 34)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: nun(17, color: ink)),
                if (sub != null) Text(sub!, style: nun(12, color: ink.withAlpha(190), weight: FontWeight.w700)),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: ink),
          ]),
        ),
      ),
    );
  }
}

// ---------------- sheets ----------------

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends StatefulWidget {
  const _SettingsSheet();

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late final TextEditingController name = TextEditingController(text: Store.name);

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SheetFrame(
      title: 'Settings',
      children: [
        const SheetLabel('Your name'),
        NameField(controller: name, onChanged: (v) => Store.name = v.trim()),
        const SizedBox(height: 18),
        const SettingsToggles(),
        const SizedBox(height: 18),
        const SheetLabel('Your stats'),
        const StatsGrid(),
        const SizedBox(height: 10),
        Center(child: Text('Block Blast v$kAppVersion', style: nun(12, color: const Color(0x99B9C3FF), weight: FontWeight.w700))),
      ],
    );
  }
}

class SheetFrame extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const SheetFrame({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [P.card1, P.card2]),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(
                child: Container(width: 44, height: 5, decoration: BoxDecoration(color: const Color(0x59FFFFFF), borderRadius: BorderRadius.circular(3))),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: Text(title, style: lil(26, shadows: P.titleShadow))),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: P.soft),
                  tooltip: 'Close',
                ),
              ]),
              const SizedBox(height: 8),
              ...children,
            ]),
          ),
        ),
      ),
    );
  }
}

class SheetLabel extends StatelessWidget {
  final String text;
  const SheetLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(text, style: nun(14, color: P.soft, weight: FontWeight.w700)));
}

class NameField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final String hint;
  final bool autofocus;
  const NameField({super.key, required this.controller, this.onChanged, this.hint = 'Ali', this.autofocus = false});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      autofocus: autofocus,
      maxLength: 14,
      textCapitalization: TextCapitalization.words,
      cursorColor: P.gold,
      style: nun(18),
      decoration: InputDecoration(
        counterText: '',
        hintText: hint,
        hintStyle: nun(18, color: const Color(0x66FFFFFF)),
        filled: true,
        fillColor: P.sheetField,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: P.gold, width: 2)),
      ),
    );
  }
}

class SettingsToggles extends StatelessWidget {
  const SettingsToggles({super.key});

  static const _items = [
    ['snd', 'Sound effects', Icons.volume_up_rounded],
    ['music', 'Music', Icons.music_note_rounded],
    ['vib', 'Vibration', Icons.vibration_rounded],
    ['cb', 'Colorblind mode', Icons.visibility_rounded],
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Column(
        children: _items.map((it) {
          final key = it[0] as String;
          final on = settings.value(key);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () {
                settings.toggle(key);
                if (key == 'music') Music.refresh();
                Fb.light();
              },
              child: Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(color: P.sheetField, borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  Icon(it[2] as IconData, color: P.gold, size: 24),
                  const SizedBox(width: 12),
                  Expanded(child: Text(it[1] as String, style: nun(16))),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 50,
                    height: 30,
                    padding: const EdgeInsets.all(3),
                    alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                    decoration: BoxDecoration(color: on ? P.success : const Color(0x66000000), borderRadius: BorderRadius.circular(15)),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Color(0x4D000000), blurRadius: 3, offset: Offset(0, 2))],
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class StatsGrid extends StatelessWidget {
  const StatsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      ['Games', fmt(Store.games)],
      ['Best score', fmt(Store.best)],
      ['Lines', fmt(Store.lines)],
      ['Best combo', 'x${Store.bestCombo}'],
      ['Perfect clears', fmt(Store.perfects)],
      ['Best streak', '${Streak.maxEver} days'],
    ];
    return LayoutBuilder(builder: (context, cons) {
      final w = (cons.maxWidth - 16) / 3;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: items
            .map((it) => Container(
                  width: w,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                  decoration: BoxDecoration(color: P.sheetField, borderRadius: BorderRadius.circular(14)),
                  child: Column(children: [
                    Text(it[1], style: lil(22)),
                    Text(it[0], textAlign: TextAlign.center, style: nun(12, color: P.soft, weight: FontWeight.w700)),
                  ]),
                ))
            .toList(),
      );
    });
  }
}

/// Tappable row in the settings sheet (Contact us, Privacy policy).
class LinkRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? sub;
  final VoidCallback onTap;
  const LinkRow({super.key, required this.icon, required this.title, this.sub, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () {
          Fb.light();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: P.sheetField, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Icon(icon, color: P.gold, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: nun(16)),
                if (sub != null) Text(sub!, overflow: TextOverflow.ellipsis, style: nun(12, color: P.soft, weight: FontWeight.w700)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: P.soft),
          ]),
        ),
      ),
    );
  }
}
