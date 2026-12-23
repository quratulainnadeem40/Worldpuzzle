import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/audio/sound_board.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/app_text.dart';
import '../../state/profile.dart';
import '../widgets/ornaments.dart';
import 'astabal_screen.dart';
import 'darbar_screen.dart';
import 'inaam_screen.dart';
import 'shehar_screen.dart';

enum ShellTab { darbar, shehar, astabal, inaam }

class Shell extends StatefulWidget {
  const Shell({super.key, this.onExitHub});

  final VoidCallback? onExitHub;

  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell> {
  ShellTab _tab = ShellTab.darbar;

  void _open(ShellTab tab) => setState(() => _tab = tab);

  /// Switches back to the home tab if currently on another tab.
  bool handleTabBack() {
    if (_tab == ShellTab.darbar) return false;
    _open(ShellTab.darbar);
    return true;
  }

  void _onBack() {
    if (handleTabBack()) {
      return;
    }
    if (widget.onExitHub != null) {
      widget.onExitHub!();
      return;
    }
    SoundBoard.instance.stopEngine();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        body: JaaliBackground(
          child: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: IndexedStack(
                  index: _tab.index,
                  children: [
                    DarbarScreen(
                      onOpen: _open,
                      onExitHub: widget.onExitHub,
                    ),
                    const SheharScreen(),
                    const AstabalScreen(),
                    const InaamScreen(),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _NavBar(current: _tab, onSelect: _open),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.current, required this.onSelect});

  final ShellTab current;
  final ValueChanged<ShellTab> onSelect;

  static const _labels = {
    ShellTab.darbar: ('Home', Icons.mosque_outlined),
    ShellTab.shehar: ('Cities', Icons.map_outlined),
    ShellTab.astabal: ('Garage', Icons.two_wheeler_outlined),
    ShellTab.inaam: ('Rewards', Icons.emoji_events_outlined),
  };

  @override
  Widget build(BuildContext context) {
    final ready = context.select<Profile, int>((p) => p.readyCount);

    return Container(
      decoration: const BoxDecoration(
        color: Palette.ivory,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 16, offset: Offset(0, -4))],
      ),
      padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + MediaQuery.paddingOf(context).bottom),
      child: Row(
        children: [
          for (final tab in ShellTab.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _NavItem(
                  label: _labels[tab]!.$1,
                  icon: _labels[tab]!.$2,
                  selected: tab == current,
                  badge: tab == ShellTab.inaam ? ready : 0,
                  onTap: () => onSelect(tab),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Palette.maroonDeep : Palette.inkSoft;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 58,
          decoration: ShapeDecoration(
            color: selected ? Palette.gold : Colors.transparent,
            shape: const _TabArchBorder(),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22, color: color),
                  const SizedBox(height: 2),
                  Text(label, style: AppText.body(12, color: color, weight: 800)),
                ],
              ),
              if (badge > 0)
                Positioned(
                  top: 6,
                  right: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: Palette.emerald,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('$badge', style: AppText.strong(11)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Arch-topped tab shape, reusing the clipper path.
class _TabArchBorder extends ShapeBorder {
  const _TabArchBorder();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      ArchClipper.archPath(rect.size, 8).shift(rect.topLeft);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}
