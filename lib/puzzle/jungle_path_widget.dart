import 'package:flutter/material.dart';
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

  @override
  void didUpdateWidget(covariant JunglePathWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      setState(() => _path..clear()..addAll([0, 1, 4, 7, 8]));
      widget.onSolved();
    }
  }

  void _tapNode(int idx) {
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
    setState(() => _path.add(idx));
    if (idx == 8 && _path.length >= 5) {
      widget.onSolved();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('🐒', style: TextStyle(fontSize: 38)),
        const SizedBox(width: 14),
        Container(
          width: 190,
          height: 185,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF14532D),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF84CC16), width: 2.5),
          ),
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
            ),
            itemCount: 9,
            itemBuilder: (_, idx) {
              final active = _path.contains(idx);
              return GestureDetector(
                onTap: () => _tapNode(idx),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active
                        ? const Color(0xFFA3E635)
                        : const Color(0xFF052E16),
                    border: Border.all(
                      color: active ? AppColors.royalGold : Colors.white38,
                      width: 2.5,
                    ),
                    boxShadow: active
                        ? [
                            const BoxShadow(
                              color: Color(0xFFA3E635),
                              blurRadius: 10,
                            )
                          ]
                        : [],
                  ),
                  child: Center(
                    child: Text(
                      idx == 0
                          ? 'START'
                          : idx == 8
                              ? 'GOAL'
                              : '${idx + 1}',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: active ? const Color(0xFF052E16) : Colors.white60,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 14),
        const Text('🍌', style: TextStyle(fontSize: 38)),
      ],
    );
  }
}