import 'package:flutter/material.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import '../../widgets/arcade_button.dart';

class MazePuzzleWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;

  const MazePuzzleWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
  });

  @override
  State<MazePuzzleWidget> createState() => _MazePuzzleWidgetState();
}

class _MazePuzzleWidgetState extends State<MazePuzzleWidget> {
  // 0 = Ice Path, 1 = Snow Wall
  final List<List<int>> _grid = const [
    [0, 0, 1, 0, 0],
    [1, 0, 1, 0, 1],
    [0, 0, 0, 0, 0],
    [0, 1, 1, 1, 0],
    [0, 0, 0, 1, 0],
  ];

  int _r = 0;
  int _c = 0;

  @override
  void didUpdateWidget(covariant MazePuzzleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      setState(() {
        _r = 4;
        _c = 4;
      });
      widget.onSolved();
    }
  }

  void _move(int dr, int dc) {
    final nr = _r + dr;
    final nc = _c + dc;
    if (nr < 0 || nr >= 5 || nc < 0 || nc >= 5 || _grid[nr][nc] == 1) {
      FeedbackService.error();
      return;
    }
    FeedbackService.tap();
    setState(() {
      _r = nr;
      _c = nc;
    });
    if (_r == 4 && _c == 4) {
      widget.onSolved();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // 5x5 Ice Maze Grid
        Container(
          width: 190,
          height: 190,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFF0C4A6E),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF7DD3FC), width: 2.5),
          ),
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              crossAxisSpacing: 3,
              mainAxisSpacing: 3,
            ),
            itemCount: 25,
            itemBuilder: (_, idx) {
              final r = idx ~/ 5;
              final c = idx % 5;
              final isWall = _grid[r][c] == 1;
              final isPlayer = r == _r && c == _c;
              final isGoal = r == 4 && c == 4;

              return Container(
                decoration: BoxDecoration(
                  color: isWall
                      ? const Color(0xFFBAE6FD)
                      : const Color(0xFF0369A1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: isPlayer
                      ? const Text('🐧', style: TextStyle(fontSize: 18))
                      : isGoal
                          ? const Icon(Icons.flag_rounded,
                              color: Color(0xFFEF4444), size: 20)
                          : null,
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 24),
        // D-Pad Controls
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ArcadeButton(
              padding: const EdgeInsets.all(10),
              onTap: () => _move(-1, 0),
              child: const Icon(Icons.keyboard_arrow_up_rounded, size: 24),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                ArcadeButton(
                  padding: const EdgeInsets.all(10),
                  onTap: () => _move(0, -1),
                  child: const Icon(Icons.keyboard_arrow_left_rounded, size: 24),
                ),
                const SizedBox(width: 28),
                ArcadeButton(
                  padding: const EdgeInsets.all(10),
                  onTap: () => _move(0, 1),
                  child: const Icon(Icons.keyboard_arrow_right_rounded, size: 24),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ArcadeButton(
              padding: const EdgeInsets.all(10),
              onTap: () => _move(1, 0),
              child: const Icon(Icons.keyboard_arrow_down_rounded, size: 24),
            ),
          ],
        ),
      ],
    );
  }
}