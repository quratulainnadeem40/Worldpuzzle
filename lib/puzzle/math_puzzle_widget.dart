import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/service/feedback_service.dart';

import '../../widgets/arcade_button.dart';

class MathPuzzleWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;

  const MathPuzzleWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
  });

  @override
  State<MathPuzzleWidget> createState() => _MathPuzzleWidgetState();
}

class _MathPuzzleWidgetState extends State<MathPuzzleWidget> {
  late int _a;
  late int _b;
  late int _answer;
  late List<int> _choices;
  int? _selected;
  int? _hintedChoice;

  @override
  void initState() {
    super.initState();
    _a = 6 + widget.stage;
    _b = 4 + (widget.stage % 4);
    _answer = _a + _b;
    _choices = [_answer - 2, _answer - 1, _answer, _answer + 1];
  }

  @override
  void didUpdateWidget(covariant MathPuzzleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      if (_selected != _answer) _hintedChoice = _answer;
    }
  }

  void _pick(int val) {
    if (_selected == _answer) return;
    setState(() {
      _selected = val;
      _hintedChoice = null;
    });
    if (val == _answer) {
      widget.onSolved();
    } else {
      FeedbackService.error();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Sandstone Equation Tiles: "7 + 5 = ?"
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _SandstoneTile(text: '$_a'),
            const _SandstoneTile(text: '+'),
            _SandstoneTile(text: '$_b'),
            const _SandstoneTile(text: '='),
            _SandstoneTile(
              text: _selected == _answer ? '$_answer' : '?',
              highlight: true,
            ),
          ],
        ),
        const SizedBox(height: 22),
        // Bottom Answer Stones: 10, 11, 12, 13
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: _choices.map((val) {
            final isWrong = _selected == val && val != _answer;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ArcadeButton(
                    gradient: isWrong
                        ? const [Color(0xFFEF4444), Color(0xFF991B1B)]
                        : const [Color(0xFFFDE047), Color(0xFFD97706)],
                    shadowColor: _hintedChoice == val
                        ? AppColors.royalGold
                        : const Color(0xFF78350F),
                    borderColor: _hintedChoice == val
                        ? AppColors.royalGold
                        : Colors.white,
                    borderRadius: 14,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    onTap: () => _pick(val),
                    child: Text(
                      '$val',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF451A03),
                      ),
                    ),
                  ),
                  if (_hintedChoice == val)
                    const Positioned(
                      top: -8,
                      right: -5,
                      child: Icon(
                        Icons.lightbulb_rounded,
                        color: AppColors.royalGold,
                        size: 19,
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _SandstoneTile extends StatelessWidget {
  final String text;
  final bool highlight;
  const _SandstoneTile({required this.text, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 58,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: highlight
              ? const [Color(0xFFFEF08A), Color(0xFFF59E0B)]
              : const [Color(0xFFFDE68A), Color(0xFFD97706)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: highlight ? Colors.white : const Color(0xFF78350F),
            width: 2.5),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: Color(0xFF451A03),
          ),
        ),
      ),
    );
  }
}
