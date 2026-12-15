import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/puzzle/puzzle_snapshot.dart';
import 'package:world_puzzle/service/feedback_service.dart';

import '../../widgets/arcade_button.dart';

class GalaxySequenceLevel {
  final List<int> sequence;
  final int answer;
  final List<int> options;
  final String rule;
  final String difficulty;

  const GalaxySequenceLevel({
    required this.sequence,
    required this.answer,
    required this.options,
    required this.rule,
    required this.difficulty,
  });
}

GalaxySequenceLevel galaxySequenceForStage(int stage) {
  if (stage < 1) {
    throw ArgumentError.value(stage, 'stage', 'Must be a positive level.');
  }
  if (stage <= 8) {
    final step = stage + 1;
    final answer = step * 4;
    return GalaxySequenceLevel(
      sequence: [step, step * 2, step * 3],
      answer: answer,
      options: [answer, answer + 2, answer + 4, answer + 6],
      rule: 'Find the next number in the sequence.',
      difficulty: difficultyLabelForStage(stage),
    );
  }

  late List<int> sequence;
  late int answer;
  late List<int> distractors;
  late String rule;
  switch (stage % 4) {
    case 0:
      final first = stage * 2 + 1;
      final step = stage + 1;
      sequence = [first, first + step, first + step * 2];
      answer = first + step * 3;
      distractors = [answer - step, answer + step, answer + step * 2];
      rule = 'Add the same interval each time.';
    case 1:
      final firstRoot = stage - 5;
      sequence = [
        firstRoot * firstRoot,
        (firstRoot + 1) * (firstRoot + 1),
        (firstRoot + 2) * (firstRoot + 2),
      ];
      final nextRoot = firstRoot + 3;
      answer = nextRoot * nextRoot;
      final nextGap = nextRoot * 2 + 1;
      distractors = [
        answer - nextGap,
        answer + nextGap,
        answer + nextGap * 2,
      ];
      rule = 'Follow the consecutive square numbers.';
    case 2:
      final first = stage + 1;
      final second = stage * 2 + 1;
      sequence = [first, second, first + second];
      answer = first + second * 2;
      distractors = [answer + first, answer + second, answer + stage];
      rule = 'Each number combines the two before it.';
    default:
      final first = stage + 3;
      final offset = stage + 2;
      final second = first * 2 + offset;
      final third = second * 2 + offset;
      sequence = [first, second, third];
      answer = third * 2 + offset;
      distractors = [answer - offset, answer + offset, answer + offset * 2];
      rule = 'Double the number, then add the interval.';
  }

  final options = [answer, ...distractors]
    ..shuffle(math.Random(stage * 7919 + 17));
  return GalaxySequenceLevel(
    sequence: List.unmodifiable(sequence),
    answer: answer,
    options: List.unmodifiable(options),
    rule: rule,
    difficulty: difficultyLabelForStage(stage),
  );
}

class GalaxyNumberWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const GalaxyNumberWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<GalaxyNumberWidget> createState() => _GalaxyNumberWidgetState();
}

class _GalaxyNumberWidgetState extends State<GalaxyNumberWidget> {
  late String _rule;
  late String _difficulty;
  late List<int> _seq;
  late int _answer;
  late List<int> _options;
  int? _picked;
  int? _hintedOption;

  @override
  void initState() {
    super.initState();
    final level = galaxySequenceForStage(widget.stage);
    _seq = level.sequence;
    _answer = level.answer;
    _options = level.options;
    _rule = level.rule;
    _difficulty = level.difficulty;
    _picked = snapshotInt(widget.initialState, 'picked');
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
    widget.onStateChanged?.call({
      'picked': _picked,
      'completed': _picked == _answer,
    });
    if (v == _answer) {
      FeedbackService.success();
      widget.onSolved();
    } else {
      widget.onMistake?.call();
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
            Text(
              'GALACTIC SEQUENCE  •  $_difficulty',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFBFDBFE),
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              _rule,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFE0E7FF),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: compact ? 10 : 14),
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
