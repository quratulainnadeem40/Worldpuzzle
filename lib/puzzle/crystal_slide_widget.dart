import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/service/feedback_service.dart';

class CrystalSlideWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;

  const CrystalSlideWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
  });

  @override
  State<CrystalSlideWidget> createState() => _CrystalSlideWidgetState();
}

class _CrystalSlideWidgetState extends State<CrystalSlideWidget> {
  // 2x3 Crystal Sliding Board: 0 = Empty Slot, 1..5 = Gems (Goal: [1, 2, 3, 4, 5, 0])
  final List<int> _board = [1, 2, 3, 4, 0, 5];
  int? _hintedGemIndex;
  int? _hintedEmptyIndex;
  bool _completed = false;

  final Map<int, Color> _gemColors = const {
    1: Color(0xFFEF4444), // Red
    2: Color(0xFF38BDF8), // Blue
    3: Color(0xFF4ADE80), // Green
    4: Color(0xFF22C55E), // Emerald
    5: Color(0xFFC084FC), // Purple
  };

  @override
  void didUpdateWidget(covariant CrystalSlideWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      _showNextMoveHint();
    }
  }

  void _showNextMoveHint() {
    if (_completed) return;

    final emptyIndex = _board.indexOf(0);
    final emptyRow = emptyIndex ~/ 3;
    final emptyColumn = emptyIndex % 3;
    int? bestIndex;
    var bestDistance = _manhattanDistance(_board);

    for (var index = 0; index < _board.length; index++) {
      if (_board[index] == 0) continue;
      final row = index ~/ 3;
      final column = index % 3;
      if ((row - emptyRow).abs() + (column - emptyColumn).abs() != 1) {
        continue;
      }

      final candidate = List<int>.from(_board);
      candidate[emptyIndex] = candidate[index];
      candidate[index] = 0;
      final distance = _manhattanDistance(candidate);
      if (distance < bestDistance) {
        bestDistance = distance;
        bestIndex = index;
      }
    }

    setState(() {
      _hintedGemIndex = bestIndex;
      _hintedEmptyIndex = bestIndex == null ? null : emptyIndex;
    });
  }

  int _manhattanDistance(List<int> board) {
    var distance = 0;
    for (var index = 0; index < board.length; index++) {
      final gem = board[index];
      if (gem == 0) continue;
      final goalIndex = gem - 1;
      distance += (index ~/ 3 - goalIndex ~/ 3).abs() +
          (index % 3 - goalIndex % 3).abs();
    }
    return distance;
  }

  void _tapCell(int idx) {
    if (_completed) return;
    final emptyIdx = _board.indexOf(0);
    if (_board[idx] == 0) return;
    final r1 = idx ~/ 3, c1 = idx % 3;
    final r2 = emptyIdx ~/ 3, c2 = emptyIdx % 3;
    if ((r1 - r2).abs() + (c1 - c2).abs() != 1) {
      FeedbackService.error();
      return;
    }
    FeedbackService.tap();
    setState(() {
      _board[emptyIdx] = _board[idx];
      _board[idx] = 0;
      _hintedGemIndex = null;
      _hintedEmptyIndex = null;
      if (_board.join(',') == '1,2,3,4,5,0') {
        _completed = true;
      }
    });
    if (_board.join(',') == '1,2,3,4,5,0') {
      widget.onSolved();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boardWidth = math.min(245.0, constraints.maxWidth);
        final boardHeight = boardWidth * (165 / 245);

        return Center(
          child: Container(
            width: boardWidth,
            height: boardHeight,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF311042),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFEC4899), width: 2.5),
            ),
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: 6,
              itemBuilder: (_, idx) {
                final gemId = _board[idx];
                if (gemId == 0) {
                  return Container(
                    decoration: BoxDecoration(
                      color: _hintedEmptyIndex == idx
                          ? AppColors.royalGold.withValues(alpha: .28)
                          : Colors.black38,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _hintedEmptyIndex == idx
                            ? AppColors.royalGold
                            : Colors.white24,
                        width: _hintedEmptyIndex == idx ? 2.5 : 1,
                      ),
                    ),
                    child: _hintedEmptyIndex == idx
                        ? const Icon(
                            Icons.arrow_downward_rounded,
                            color: AppColors.royalGold,
                          )
                        : null,
                  );
                }
                final color = _gemColors[gemId]!;
                final isHinted = _hintedGemIndex == idx;
                return GestureDetector(
                  onTap: () => _tapCell(idx),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    decoration: BoxDecoration(
                      color: isHinted
                          ? AppColors.royalGold.withValues(alpha: 0.3)
                          : color.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isHinted ? AppColors.royalGold : color,
                        width: isHinted ? 3 : 2,
                      ),
                      boxShadow: isHinted
                          ? const [
                              BoxShadow(
                                color: Color(0xAAFFC857),
                                blurRadius: 9,
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isHinted
                              ? Icons.lightbulb_rounded
                              : Icons.diamond_rounded,
                          color: isHinted ? AppColors.royalGold : color,
                          size: math.min(30.0, boardWidth * .12),
                        ),
                        Text(
                          '#$gemId',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
