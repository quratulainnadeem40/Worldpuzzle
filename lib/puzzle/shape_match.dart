import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/service/feedback_service.dart';


class ShapeMatchWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;

  const ShapeMatchWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
  });

  @override
  State<ShapeMatchWidget> createState() => _ShapeMatchWidgetState();
}

class _ShapeMatchWidgetState extends State<ShapeMatchWidget> {
  final List<bool> _matched = [false, false, false, false];
  int? _pickedShape;

  final List<_ShapeSpec> _shapes = const [
    _ShapeSpec('Circle', Icons.circle, Color(0xFFEC4899)),
    _ShapeSpec('Triangle', Icons.change_history_rounded, Color(0xFFFACC15)),
    _ShapeSpec('Star', Icons.star_rounded, Color(0xFF4ADE80)),
    _ShapeSpec('Square', Icons.square_rounded, Color(0xFF38BDF8)),
  ];

  @override
  void didUpdateWidget(covariant ShapeMatchWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      final idx = _matched.indexOf(false);
      if (idx != -1) _match(idx);
    }
  }

  void _match(int idx) {
    setState(() {
      _matched[idx] = true;
      _pickedShape = null;
    });
    FeedbackService.tap();
    if (_matched.every((e) => e)) widget.onSolved();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Reef Board with Silhouette Slots
        Container(
          width: 220,
          height: 185,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0284C7), Color(0xFF1E3A8A)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF38BDF8), width: 2.5),
          ),
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: 4,
            itemBuilder: (_, idx) {
              final s = _shapes[idx];
              final done = _matched[idx];
              return GestureDetector(
                onTap: () {
                  if (done) return;
                  if (_pickedShape == idx) {
                    _match(idx);
                  } else {
                    FeedbackService.error();
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: done ? s.color.withValues(alpha: 0.3) : Colors.black38,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: done ? s.color : Colors.white38,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    s.icon,
                    size: 42,
                    color: done ? s.color : Colors.white24,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 20),
        // Right Vertical Shape Dock (Exact Mockup Match)
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF38BDF8), width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [0, 1, 2, 3].map((i) {
              final s = _shapes[i];
              final done = _matched[i];
              final active = _pickedShape == i;
              return GestureDetector(
                onTap: done
                    ? null
                    : () {
                        FeedbackService.tap();
                        setState(() => _pickedShape = i);
                      },
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 3),
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: active ? AppColors.royalGold.withValues(alpha: 0.25) : null,
                    borderRadius: BorderRadius.circular(10),
                    border: active
                        ? Border.all(color: AppColors.royalGold, width: 2)
                        : null,
                  ),
                  child: Icon(
                    s.icon,
                    size: 26,
                    color: done ? Colors.white12 : s.color,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _ShapeSpec {
  final String name;
  final IconData icon;
  final Color color;
  const _ShapeSpec(this.name, this.icon, this.color);
}