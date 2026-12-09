import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/service/feedback_service.dart';

class MagicSymbolsWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;

  const MagicSymbolsWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
  });

  @override
  State<MagicSymbolsWidget> createState() => _MagicSymbolsWidgetState();
}

class _MagicSymbolsWidgetState extends State<MagicSymbolsWidget> {
  final List<_RuneItem> _runes = const [
    _RuneItem('Star', Icons.star_rounded, Color(0xFFFACC15)),
    _RuneItem('Heart', Icons.favorite_rounded, Color(0xFFEC4899)),
    _RuneItem('Moon', Icons.nightlight_round, Color(0xFFFDE047)),
    _RuneItem('Diamond', Icons.diamond_rounded, Color(0xFFC084FC)),
  ];

  final List<int> _targetOrder = [0, 1, 2, 3];
  final List<int> _entered = [];
  int _flashingIdx = -1;
  int _demoToken = 0;
  bool _reportedSolved = false;
  bool _demoPlaying = false;

  @override
  void initState() {
    super.initState();
    _playDemo();
  }

  Future<void> _playDemo() async {
    final token = ++_demoToken;
    _demoPlaying = true;
    for (int i in _targetOrder) {
      if (!mounted || token != _demoToken) return;
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted || token != _demoToken) return;
      setState(() => _flashingIdx = i);
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted || token != _demoToken) return;
      setState(() => _flashingIdx = -1);
    }
    if (mounted && token == _demoToken) {
      setState(() => _demoPlaying = false);
    }
  }

  @override
  void didUpdateWidget(covariant MagicSymbolsWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      _playDemo();
    }
  }

  void _tapRune(int idx) {
    if (_reportedSolved || _demoPlaying) return;
    final expected = _targetOrder[_entered.length];
    if (idx == expected) {
      FeedbackService.tap();
      setState(() => _entered.add(idx));
      if (_entered.length == _targetOrder.length && !_reportedSolved) {
        _reportedSolved = true;
        widget.onSolved();
      }
    } else {
      FeedbackService.error();
      setState(() => _entered.clear());
      _playDemo();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = constraints.maxWidth < 320 ? 4.0 : 6.0;
        final tileWidth =
            math.min(68.0, (constraints.maxWidth - spacing * 8) / 4);
        final tileHeight = math.min(74.0, tileWidth * 1.1);

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Repeat the Castle Sequence (${_entered.length}/4)',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFFF5D0FE),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                final r = _runes[i];
                final lit = _flashingIdx == i || _entered.contains(i);
                return GestureDetector(
                  onTap: () => _tapRune(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: tileWidth,
                    height: tileHeight,
                    margin: EdgeInsets.symmetric(horizontal: spacing),
                    decoration: BoxDecoration(
                      color: lit
                          ? r.color.withValues(alpha: 0.35)
                          : const Color(0xFF3B0764),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color:
                            lit ? AppColors.royalGold : const Color(0xFFD946EF),
                        width: lit ? 3 : 2,
                      ),
                    ),
                    child: Icon(
                      r.icon,
                      color: r.color,
                      size: math.min(38.0, tileWidth * 0.56),
                    ),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }
}

class _RuneItem {
  final String name;
  final IconData icon;
  final Color color;
  const _RuneItem(this.name, this.icon, this.color);
}
