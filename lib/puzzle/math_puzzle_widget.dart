import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/puzzle/puzzle_snapshot.dart';
import 'package:world_puzzle/service/feedback_service.dart';

import '../../widgets/arcade_button.dart';

class MathChallengeQuestion {
  final String expression;
  final int answer;
  final List<int> distractors;

  const MathChallengeQuestion({
    required this.expression,
    required this.answer,
    required this.distractors,
  });

  List<int> get choices => [answer, ...distractors];
}

const List<List<MathChallengeQuestion>> kMathChallengeLevels = [
  [
    MathChallengeQuestion(
        expression: '2 × 3', answer: 6, distractors: [5, 8, 9]),
    MathChallengeQuestion(
        expression: '4 × 5', answer: 20, distractors: [9, 16, 25]),
  ],
  [
    MathChallengeQuestion(
        expression: '8 × 7', answer: 56, distractors: [54, 49, 63]),
    MathChallengeQuestion(
        expression: '12 × 9', answer: 108, distractors: [96, 99, 112]),
    MathChallengeQuestion(
        expression: '15 × 6', answer: 90, distractors: [75, 96, 105]),
  ],
  [
    MathChallengeQuestion(
        expression: '3 × 4 + 2', answer: 14, distractors: [12, 16, 20]),
    MathChallengeQuestion(
        expression: '5 × 3 + 7', answer: 22, distractors: [15, 25, 28]),
    MathChallengeQuestion(
        expression: '8 × 2 + 5', answer: 21, distractors: [16, 18, 26]),
  ],
  [
    MathChallengeQuestion(
        expression: '4 + 3 × 5', answer: 19, distractors: [35, 20, 23]),
    MathChallengeQuestion(
        expression: '6 + 4 × 7', answer: 34, distractors: [70, 28, 46]),
    MathChallengeQuestion(
        expression: '9 + 6 × 3', answer: 27, distractors: [45, 18, 33]),
  ],
  [
    MathChallengeQuestion(
        expression: '13 × 7 + 18', answer: 109, distractors: [91, 103, 127]),
    MathChallengeQuestion(
        expression: '16 × 9 + 27', answer: 171, distractors: [144, 165, 180]),
    MathChallengeQuestion(
        expression: '24 + 12 × 8', answer: 120, distractors: [288, 96, 132]),
  ],
  [
    MathChallengeQuestion(
        expression: '(18 + 6) × 4 − 12',
        answer: 84,
        distractors: [72, 96, 108]),
    MathChallengeQuestion(
        expression: '120 ÷ 5 + 9 × 3', answer: 51, distractors: [27, 63, 99]),
    MathChallengeQuestion(
        expression: '7 × (14 − 8) + 25', answer: 67, distractors: [42, 63, 92]),
    MathChallengeQuestion(
        expression: '90 ÷ 3 − 4 × 5', answer: 10, distractors: [30, 26, 50]),
  ],
  [
    MathChallengeQuestion(
        expression: '96 ÷ (12 − 4) + 7 × 5',
        answer: 47,
        distractors: [19, 39, 61]),
    MathChallengeQuestion(
        expression: '(18 + 6) × 3 − 5 × 4',
        answer: 52,
        distractors: [112, 62, 92]),
    MathChallengeQuestion(
        expression: '144 ÷ 12 + 8 × 6 − 9',
        answer: 51,
        distractors: [27, 60, 63]),
    MathChallengeQuestion(
        expression: '11 × (15 − 7) + 36 ÷ 6',
        answer: 94,
        distractors: [50, 88, 102]),
  ],
  [
    MathChallengeQuestion(
        expression: '(36 ÷ 6 + 5) × 4 − 7',
        answer: 37,
        distractors: [17, 41, 61]),
    MathChallengeQuestion(
        expression: '180 ÷ (3 × 4) + 11 × 5',
        answer: 70,
        distractors: [40, 65, 75]),
    MathChallengeQuestion(
        expression: '(28 + 14) ÷ 7 × 9 − 8',
        answer: 46,
        distractors: [34, 54, 62]),
    MathChallengeQuestion(
        expression: '15 × (18 − 10) + 96 ÷ 12',
        answer: 128,
        distractors: [80, 120, 144]),
    MathChallengeQuestion(
        expression: '(120 ÷ 5 − 7) × 6 + 13',
        answer: 115,
        distractors: [97, 109, 127]),
  ],
];

class MathPuzzleWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const MathPuzzleWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<MathPuzzleWidget> createState() => _MathPuzzleWidgetState();
}

class _MathPuzzleWidgetState extends State<MathPuzzleWidget> {
  late final List<MathChallengeQuestion> _questions;
  late List<int> _choices;
  int _questionIndex = 0;
  int? _selected;
  int? _hintedChoice;
  bool _completed = false;

  MathChallengeQuestion get _question => _questions[_questionIndex];

  @override
  void initState() {
    super.initState();
    _questions = mathQuestionsForStage(widget.stage);
    _shuffleChoices();
    final questionIndex = snapshotInt(widget.initialState, 'questionIndex');
    final savedChoices = snapshotInts(
      widget.initialState,
      'choices',
      length: _choices.length,
    );
    if (questionIndex != null &&
        questionIndex >= 0 &&
        questionIndex < _questions.length) {
      _questionIndex = questionIndex;
      _shuffleChoices();
    }
    if (savedChoices != null &&
        savedChoices.toSet().length == savedChoices.length &&
        savedChoices.toSet().containsAll(_question.choices)) {
      _choices = savedChoices;
    }
    _selected = snapshotInt(widget.initialState, 'selected');
    _completed = snapshotBool(widget.initialState, 'completed') ?? false;
  }

  @override
  void didUpdateWidget(covariant MathPuzzleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger && !_completed) {
      _hintedChoice = _question.answer;
    }
  }

  void _shuffleChoices() {
    _choices = List<int>.of(_question.choices)
      ..shuffle(math.Random(widget.stage * 9281 + _questionIndex));
  }

  void _pick(int value) {
    if (_completed) return;

    if (value != _question.answer) {
      setState(() {
        _selected = value;
        _hintedChoice = null;
      });
      _saveState();
      widget.onMistake?.call();
      FeedbackService.error();
      return;
    }

    if (_questionIndex == _questions.length - 1) {
      setState(() {
        _selected = value;
        _completed = true;
        _hintedChoice = null;
      });
      _saveState();
      widget.onSolved();
      return;
    }

    setState(() {
      _questionIndex++;
      _selected = null;
      _hintedChoice = null;
      _shuffleChoices();
    });
    _saveState();
    FeedbackService.success();
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'questionIndex': _questionIndex,
      'choices': _choices,
      'selected': _selected,
      'completed': _completed,
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 350;
        final cardWidth = math.min(constraints.maxWidth, 440.0);
        final answerWidth = math.min(112.0, (cardWidth - 14) / 2);

        return Center(
          child: SizedBox(
            width: cardWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 12 : 18,
                    vertical: compact ? 12 : 16,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFEF08A), Color(0xFFD97706)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF78350F),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x6678350F),
                        blurRadius: 12,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        'QUESTION ${_questionIndex + 1} OF ${_questions.length}',
                        style: TextStyle(
                          color: const Color(0xFF78350F).withValues(alpha: .8),
                          fontSize: compact ? 9 : 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${_question.expression} = ?',
                          key: ValueKey('math-expression-$_questionIndex'),
                          style: TextStyle(
                            color: const Color(0xFF451A03),
                            fontSize: compact ? 25 : 31,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 12 : 18),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: _choices.map((value) {
                    final isWrong =
                        _selected == value && value != _question.answer;
                    final isHinted = _hintedChoice == value;

                    return SizedBox(
                      width: answerWidth,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          ArcadeButton(
                            gradient: isWrong
                                ? const [Color(0xFFEF4444), Color(0xFF991B1B)]
                                : const [Color(0xFFFDE047), Color(0xFFD97706)],
                            shadowColor: isHinted
                                ? AppColors.royalGold
                                : const Color(0xFF78350F),
                            borderColor:
                                isHinted ? AppColors.royalGold : Colors.white,
                            borderRadius: 14,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            onTap: () => _pick(value),
                            child: Center(
                              child: Text(
                                '$value',
                                key: ValueKey('math-choice-$value'),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF451A03),
                                ),
                              ),
                            ),
                          ),
                          if (isHinted)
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
                SizedBox(height: compact ? 9 : 12),
                Text(
                  widget.stage == 1
                      ? 'Choose the product to solve each warm-up.'
                      : 'Use the order of operations to solve each challenge.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .82),
                    fontSize: compact ? 10 : 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

List<MathChallengeQuestion> mathQuestionsForStage(int stage) {
  if (stage < 1) {
    throw ArgumentError.value(stage, 'stage', 'Must be a positive level.');
  }
  if (stage <= kMathChallengeLevels.length) {
    return kMathChallengeLevels[stage - 1];
  }

  final questionCount = (3 + (stage - 9) ~/ 15).clamp(3, 8).toInt();
  return List<MathChallengeQuestion>.generate(questionCount, (index) {
    final first = stage * 11 + index * 7 + 4;
    final second = stage * 5 + index * 3 + 2;
    final operation = (stage + index) % 3;
    late final String expression;
    late final int answer;
    switch (operation) {
      case 0:
        expression = '$first + $second × 2';
        answer = first + second * 2;
        break;
      case 1:
        expression = '($first - $second) × 2';
        answer = (first - second) * 2;
        break;
      default:
        expression = '$first × $second + ${stage + index}';
        answer = first * second + stage + index;
    }
    return MathChallengeQuestion(
      expression: expression,
      answer: answer,
      distractors: [answer + 1, answer + 3, answer + 7],
    );
  });
}
