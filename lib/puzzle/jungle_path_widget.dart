import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'dart:collection';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/service/feedback_service.dart';

class JunglePathWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;

  const JunglePathWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
  });

  @override
  State<JunglePathWidget> createState() => _JunglePathWidgetState();
}

class _JunglePathWidgetState extends State<JunglePathWidget> {
  // 3x3 Glowing Vine Nodes: Start (0) -> Target (8)
  final List<int> _path = [0];
  int? _hintNode;
  bool _completed = false;

  @override
  void didUpdateWidget(covariant JunglePathWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      _showNextMoveHint();
    }
  }

  void _showNextMoveHint() {
    if (_completed) return;
    final route = _findRoute();
    final hint = route != null && route.length > _path.length
        ? route[_path.length]
        : _path.length > 1
            ? _path[_path.length - 2]
            : null;
    setState(() => _hintNode = hint);
  }

  List<int>? _findRoute() {
    final queue = Queue<List<int>>()..add(List<int>.from(_path));
    while (queue.isNotEmpty) {
      final route = queue.removeFirst();
      final current = route.last;
      if (current == 8) return route;

      final row = current ~/ 3;
      final column = current % 3;
      for (final next in [
        if (row > 0) current - 3,
        if (row < 2) current + 3,
        if (column > 0) current - 1,
        if (column < 2) current + 1,
      ]) {
        if (!route.contains(next)) queue.add([...route, next]);
      }
    }
    return null;
  }

  void _tapNode(int idx) {
    if (_completed) return;
    if (_path.length > 1 && idx == _path[_path.length - 2]) {
      FeedbackService.tap();
      setState(() {
        _path.removeLast();
        _hintNode = null;
      });
      return;
    }
    if (_path.contains(idx)) return;

    final last = _path.last;
    final r1 = last ~/ 3, c1 = last % 3;
    final r2 = idx ~/ 3, c2 = idx % 3;
    final isAdjacent = (r1 - r2).abs() + (c1 - c2).abs() == 1;
    if (!isAdjacent) {
      FeedbackService.error();
      return;
    }
    FeedbackService.tap();
    setState(() {
      _path.add(idx);
      _hintNode = null;
      if (idx == 8 && _path.length >= 5) _completed = true;
    });
    if (idx == 8 && _path.length >= 5) {
      widget.onSolved();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 320;
        final iconSize = compact ? 30.0 : 38.0;
        final sideGap = compact ? 8.0 : 14.0;
        final boardSize = math.min(
          190.0,
          constraints.maxWidth - 2 * iconSize - 2 * sideGap,
        );
        final cellGap = compact ? 8.0 : 14.0;
        final boardPadding = compact ? 8.0 : 10.0;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('🐒', style: TextStyle(fontSize: iconSize)),
            SizedBox(width: sideGap),
            Container(
              width: boardSize,
              height: boardSize,
              padding: EdgeInsets.all(boardPadding),
              decoration: BoxDecoration(
                color: const Color(0xFF14532D),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF84CC16), width: 2.5),
              ),
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: cellGap,
                  mainAxisSpacing: cellGap,
                ),
                itemCount: 9,
                itemBuilder: (_, idx) {
                  final active = _path.contains(idx);
                  final hinted = _hintNode == idx;
                  return GestureDetector(
                    onTap: () => _tapNode(idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: hinted
                            ? AppColors.royalGold
                            : active
                                ? const Color(0xFFA3E635)
                                : const Color(0xFF052E16),
                        border: Border.all(
                          color: hinted
                              ? Colors.white
                              : active
                                  ? AppColors.royalGold
                                  : Colors.white38,
                          width: hinted ? 3 : 2.5,
                        ),
                        boxShadow: active || hinted
                            ? [
                                BoxShadow(
                                  color: hinted
                                      ? AppColors.royalGold
                                      : const Color(0xFFA3E635),
                                  blurRadius: 10,
                                ),
                              ]
                            : [],
                      ),
                      child: Center(
                        child: Text(
                          hinted
                              ? 'GO'
                              : idx == 0
                                  ? 'START'
                                  : idx == 8
                                      ? 'GOAL'
                                      : '${idx + 1}',
                          style: TextStyle(
                            fontSize: compact ? 8 : 9,
                            fontWeight: FontWeight.w900,
                            color: active || hinted
                                ? const Color(0xFF052E16)
                                : Colors.white60,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(width: sideGap),
            Text('🍌', style: TextStyle(fontSize: iconSize)),
          ],
        );
      },
    );
  }
}
