import 'package:flutter/material.dart';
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
  List<int> _board = [1, 2, 3, 4, 0, 5];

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
      setState(() => _board = [1, 2, 3, 4, 5, 0]);
      widget.onSolved();
    }
  }

  void _tapCell(int idx) {
    final emptyIdx = _board.indexOf(0);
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
    });
    if (_board.join(',') == '1,2,3,4,5,0') {
      widget.onSolved();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 245,
      height: 165,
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
                color: Colors.black38,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white24),
              ),
            );
          }
          final color = _gemColors[gemId]!;
          return GestureDetector(
            onTap: () => _tapCell(idx),
            child: Container(
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color, width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.diamond_rounded, color: color, size: 30),
                  Text(
                    '#$gemId',
                    style: const TextStyle(
                        fontSize: 10, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}