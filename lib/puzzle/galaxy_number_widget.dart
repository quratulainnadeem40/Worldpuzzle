import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/service/feedback_service.dart';

import '../../widgets/arcade_button.dart';

class GalaxyNumberWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;

  const GalaxyNumberWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
  });

  @override
  State<GalaxyNumberWidget> createState() => _GalaxyNumberWidgetState();
}

class _GalaxyNumberWidgetState extends State<GalaxyNumberWidget> {
  late int _step;
  late List<int> _seq;
  late int _answer;
  late List<int> _options;
  int? _picked;
  int? _hintedOption;

  @override
  void initState() {
    super.initState();
    _step = widget.stage + 1;
    _seq = [_step, _step * 2, _step * 3];
    _answer = _step * 4;
    _options = [_answer, _answer + 2, _answer + 4, _answer + 6];
  }

  @override
  void didUpdateWidget(covariant GalaxyNumberWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      if (_picked != _answer) _hintedOption = _answer;
    }
  }

  void _choose(int v) {
    if (_picked == _answer) return;
    setState(() {
      _picked = v;
      _hintedOption = null;
    });
    if (v == _answer) {
      widget.onSolved();
    } else {
      FeedbackService.error();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final pillWidth =
            math.min(52.0, (constraints.maxWidth - 90) / 4).clamp(36.0, 52.0);
        final compact = pillWidth < 48;
        final answerPadding =
            ((constraints.maxWidth - 224) / 8).clamp(0.0, 20.0);

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ..._seq.expand((n) => [
                      _CosmicNumPill(
                        text: '$n',
                        width: pillWidth,
                        height: compact ? pillWidth : 54,
                        fontSize: compact ? 17 : 22,
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: const Color(0xFF38BDF8),
                        size: compact ? 17 : 22,
                      ),
                    ]),
                _CosmicNumPill(
                  text: _picked == _answer ? '$_answer' : '?',
                  highlight: true,
                  width: pillWidth,
                  height: compact ? pillWidth : 54,
                  fontSize: compact ? 17 : 22,
                ),
              ],
            ),
            SizedBox(height: compact ? 14 : 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: _options.map((v) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ArcadeButton(
                        gradient: const [Color(0xFF4F46E5), Color(0xFF1E1B4B)],
                        borderColor: _hintedOption == v
                            ? AppColors.royalGold
                            : const Color(0xFF818CF8),
                        shadowColor: _hintedOption == v
                            ? AppColors.royalGold
                            : const Color(0xFF091636),
                        padding: EdgeInsets.symmetric(
                          horizontal: answerPadding,
                          vertical: 12,
                        ),
                        onTap: () => _choose(v),
                        child: Text(
                          '$v',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (_hintedOption == v)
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
      },
    );
  }
}

class _CosmicNumPill extends StatelessWidget {
  final String text;
  final bool highlight;
  final double width;
  final double height;
  final double fontSize;

  const _CosmicNumPill({
    required this.text,
    this.highlight = false,
    this.width = 52,
    this.height = 54,
    this.fontSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFF4338CA) : const Color(0xFF1E1B4B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight ? const Color(0xFFFACC15) : const Color(0xFF818CF8),
          width: 2.5,
        ),
      ),
      child: Center(
        child: Text(
          text,
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }
}
