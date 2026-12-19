import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/puzzle/puzzle_snapshot.dart';
import 'package:world_puzzle/service/feedback_service.dart';

@immutable
class MagicRune {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  const MagicRune(this.id, this.name, this.icon, this.color);
}

MagicRune magicRuneFor(String id) {
  final rune = kMagicRunes[id];
  if (rune != null) return rune;
  final match = RegExp(r'^generated-(\d+)-(\d+)$').firstMatch(id);
  if (match == null) {
    throw ArgumentError.value(id, 'id', 'Unknown magic rune.');
  }
  final stage = int.parse(match.group(1)!);
  final index = int.parse(match.group(2)!);
  final template = kMagicRunes.values.elementAt(index % kMagicRunes.length);
  final hue = (stage * 67 + index * 137) % 360;
  return MagicRune(
    id,
    'Rune ${index + 1}',
    template.icon,
    HSVColor.fromAHSV(1, hue.toDouble(), .68, .96).toColor(),
  );
}

@immutable
class MagicSpellLevel {
  final String objective;
  final String description;
  final String rewardLabel;
  final IconData objectiveIcon;
  final Color glowColor;
  final List<String> recipe;
  final List<String> choices;

  const MagicSpellLevel({
    required this.objective,
    required this.description,
    required this.rewardLabel,
    required this.objectiveIcon,
    required this.glowColor,
    required this.recipe,
    required this.choices,
  });
}

const Map<String, MagicRune> kMagicRunes = {
  'star': MagicRune('star', 'Star', Icons.star_rounded, Color(0xFFFFD34D)),
  'heart':
      MagicRune('heart', 'Heart', Icons.favorite_rounded, Color(0xFFFF5CA8)),
  'moon': MagicRune('moon', 'Moon', Icons.nightlight_round, Color(0xFFB7A2FF)),
  'diamond':
      MagicRune('diamond', 'Diamond', Icons.diamond_rounded, Color(0xFF59E3F2)),
  'flame': MagicRune(
      'flame', 'Flame', Icons.local_fire_department_rounded, Color(0xFFFF944D)),
  'leaf': MagicRune('leaf', 'Leaf', Icons.eco_rounded, Color(0xFF82E879)),
  'shield':
      MagicRune('shield', 'Shield', Icons.shield_rounded, Color(0xFF65C8FF)),
  'key': MagicRune('key', 'Key', Icons.key_rounded, Color(0xFFFFCE68)),
  'crown': MagicRune(
      'crown', 'Crown', Icons.workspace_premium_rounded, Color(0xFFFFC857)),
  'crystal':
      MagicRune('crystal', 'Crystal', Icons.hexagon_rounded, Color(0xFF6FE7FF)),
  'dragon':
      MagicRune('dragon', 'Dragon', Icons.pets_rounded, Color(0xFFFF806E)),
  'sun': MagicRune('sun', 'Sun', Icons.wb_sunny_rounded, Color(0xFFFFD65A)),
  'wave': MagicRune('wave', 'Wave', Icons.waves_rounded, Color(0xFF6CBFFF)),
  'spiral':
      MagicRune('spiral', 'Spiral', Icons.cyclone_rounded, Color(0xFFD49AFF)),
  'bolt': MagicRune('bolt', 'Bolt', Icons.bolt_rounded, Color(0xFFFFFF78)),
};

const List<MagicSpellLevel> kMagicSpellLevels = [
  MagicSpellLevel(
    objective: 'Activate the Magic Star',
    description: 'Light the star beacon.',
    rewardLabel: 'Star Beacon',
    objectiveIcon: Icons.auto_awesome_rounded,
    glowColor: Color(0xFFFFD34D),
    recipe: ['star', 'flame'],
    choices: ['heart', 'flame', 'star'],
  ),
  MagicSpellLevel(
    objective: 'Restore the Crystal Heart',
    description: 'Mend the heart crystal.',
    rewardLabel: 'Crystal Heart',
    objectiveIcon: Icons.favorite_rounded,
    glowColor: Color(0xFFFF5CA8),
    recipe: ['heart', 'leaf', 'wave'],
    choices: ['diamond', 'moon', 'heart', 'leaf', 'wave'],
  ),
  MagicSpellLevel(
    objective: 'Unlock the Moon Portal',
    description: 'Open the sleepy moon gate.',
    rewardLabel: 'Moon Portal',
    objectiveIcon: Icons.door_sliding_rounded,
    glowColor: Color(0xFFB7A2FF),
    recipe: ['moon', 'key', 'star'],
    choices: ['sun', 'diamond', 'moon', 'heart', 'key', 'star'],
  ),
  MagicSpellLevel(
    objective: 'Create a Magical Shield',
    description: 'Build a shield of bright runes.',
    rewardLabel: 'Magic Shield',
    objectiveIcon: Icons.shield_rounded,
    glowColor: Color(0xFF65C8FF),
    recipe: ['shield', 'diamond', 'bolt', 'heart'],
    choices: ['flame', 'shield', 'leaf', 'diamond', 'heart', 'wave', 'bolt'],
  ),
  MagicSpellLevel(
    objective: 'Restore the Enchanted Castle',
    description: 'Rebuild the castle’s magic.',
    rewardLabel: 'Enchanted Castle',
    objectiveIcon: Icons.castle_rounded,
    glowColor: Color(0xFFFFC857),
    recipe: ['crown', 'key', 'crystal', 'star'],
    choices: [
      'moon',
      'crown',
      'heart',
      'key',
      'diamond',
      'crystal',
      'star',
      'leaf'
    ],
  ),
  MagicSpellLevel(
    objective: 'Awaken the Dragon Crystal',
    description: 'Wake the dragon with five runes.',
    rewardLabel: 'Dragon Crystal',
    objectiveIcon: Icons.diamond_rounded,
    glowColor: Color(0xFFFF806E),
    recipe: ['dragon', 'flame', 'crystal', 'moon', 'heart'],
    choices: [
      'flame',
      'dragon',
      'crystal',
      'bolt',
      'moon',
      'star',
      'heart',
      'diamond',
      'wave'
    ],
  ),
  MagicSpellLevel(
    objective: 'Complete the Ancient Spell',
    description: 'Match the five ancient marks.',
    rewardLabel: 'Ancient Spell',
    objectiveIcon: Icons.auto_awesome_rounded,
    glowColor: Color(0xFFD49AFF),
    recipe: ['sun', 'moon', 'spiral', 'wave', 'star'],
    choices: [
      'dragon',
      'sun',
      'moon',
      'heart',
      'spiral',
      'leaf',
      'wave',
      'key',
      'star',
      'crystal'
    ],
  ),
  MagicSpellLevel(
    objective: 'Master the Ultimate Magic Spell',
    description: 'Bring the six master runes together.',
    rewardLabel: 'Ultimate Spell',
    objectiveIcon: Icons.stars_rounded,
    glowColor: Color(0xFFFFC857),
    recipe: ['crown', 'sun', 'diamond', 'dragon', 'moon', 'star'],
    choices: [
      'flame',
      'crown',
      'heart',
      'sun',
      'key',
      'diamond',
      'spiral',
      'dragon',
      'shield',
      'moon',
      'crystal',
      'star',
    ],
  ),
];

class MagicSymbolsWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const MagicSymbolsWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<MagicSymbolsWidget> createState() => _MagicSymbolsWidgetState();
}

class _MagicSymbolsWidgetState extends State<MagicSymbolsWidget> {
  late List<String?> _placedRunes;
  int _hintedSlot = -1;
  String? _wrongRuneId;
  String? _message;
  bool _spellActivated = false;
  bool _completionReported = false;

  MagicSpellLevel get _level => widget.stage <= kMagicSpellLevels.length
      ? kMagicSpellLevels[widget.stage - 1]
      : magicLevelForStage(widget.stage);

  int get _nextSlot => _placedRunes.indexWhere((rune) => rune == null);

  @override
  void initState() {
    super.initState();
    _resetPuzzle();
    final runes = snapshotNullableStrings(
      widget.initialState,
      'placedRunes',
      _level.recipe.length,
    );
    if (runes != null &&
        runes.every((rune) => rune == null || _level.recipe.contains(rune))) {
      _placedRunes = runes;
      _spellActivated = snapshotBool(widget.initialState, 'spellActivated') ??
          _placedRunes.every((rune) => rune != null);
      _completionReported = _spellActivated;
    }
  }

  @override
  void didUpdateWidget(covariant MagicSymbolsWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stage != oldWidget.stage) {
      _resetPuzzle();
    } else if (widget.hintTrigger != oldWidget.hintTrigger &&
        !_spellActivated) {
      setState(() {
        _hintedSlot = _nextSlot;
        _message = _nextSlot >= 0
            ? 'Try the glowing rune for the next empty slot.'
            : null;
      });
    }
  }

  void _resetPuzzle() {
    _placedRunes = List<String?>.filled(_level.recipe.length, null);
    _hintedSlot = -1;
    _wrongRuneId = null;
    _message = null;
    _spellActivated = false;
    _completionReported = false;
  }

  void _selectRune(String runeId) {
    if (_spellActivated || _completionReported) return;
    final slot = _level.recipe.indexWhere(
      (candidate) =>
          candidate == runeId &&
          _placedRunes[_level.recipe.indexOf(candidate)] == null,
    );
    if (slot < 0) {
      widget.onMistake?.call();
      FeedbackService.error();
      setState(() {
        _wrongRuneId = runeId;
        _message =
            'Not quite! Look for the rune that matches the glowing slot.';
      });
      Future<void>.delayed(const Duration(milliseconds: 900), () {
        if (!mounted || _wrongRuneId != runeId) return;
        setState(() {
          _wrongRuneId = null;
          _message = null;
        });
      });
      return;
    }

    FeedbackService.place();
    setState(() {
      _placedRunes[slot] = runeId;
      _hintedSlot = -1;
      _wrongRuneId = null;
      _message = _placedRunes.every((rune) => rune != null)
          ? 'Wonderful! Your spell is coming to life!'
          : 'Great choice! Find the rune for another empty slot.';
      if (_placedRunes.every((rune) => rune != null)) {
        _spellActivated = true;
      }
    });
    _saveState();

    if (_spellActivated && !_completionReported) {
      _completionReported = true;
      Future<void>.delayed(const Duration(milliseconds: 850), () {
        if (mounted) widget.onSolved();
      });
    }
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'placedRunes': _placedRunes,
      'spellActivated': _spellActivated,
      'completed': _spellActivated,
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < 360;
        final columns = compact ? 3 : 4;
        final gap = compact ? 7.0 : 9.0;
        final horizontalPadding = compact ? 4.0 : 8.0;
        final cardWidth =
            (width - horizontalPadding * 2 - gap * (columns - 1)) / columns;

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildLevelProgress(compact),
              const SizedBox(height: 10),
              _buildObjectiveCard(compact),
              const SizedBox(height: 12),
              Text(
                'SPELL RECIPE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFFDAB8FF),
                  fontSize: compact ? 10 : 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 7),
              _buildRecipeSlots(width, compact),
              const SizedBox(height: 9),
              Text(
                'Tap the rune that matches a faded slot.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: compact ? 11 : 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 9),
              _buildRuneChoices(cardWidth, gap, compact),
              const SizedBox(height: 7),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Text(
                  _message ??
                      (_spellActivated
                          ? 'Spell activated!'
                          : 'Choose the rune for the next glowing slot.'),
                  key: ValueKey(_message ?? _spellActivated),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _wrongRuneId != null
                        ? const Color(0xFFFFA1B0)
                        : const Color(0xFFB9F7F1),
                    fontSize: compact ? 10 : 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_spellActivated) ...[
                const SizedBox(height: 8),
                _buildActivatedSpell(compact),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildLevelProgress(bool compact) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: List.generate(8, (index) {
              final reached = index < widget.stage;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: compact ? 5 : 6,
                  margin: EdgeInsets.only(right: index == 7 ? 0 : 4),
                  decoration: BoxDecoration(
                    color: reached
                        ? const Color(0xFFCF8AFF)
                        : Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: reached
                        ? [
                            const BoxShadow(
                              color: Color(0xFFB95FFF),
                              blurRadius: 6,
                            ),
                          ]
                        : null,
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(width: 9),
        Text(
          widget.stage <= kMagicSpellLevels.length
              ? 'LEVEL ${widget.stage}/${kMagicSpellLevels.length}'
              : 'LEVEL ${widget.stage}',
          style: TextStyle(
            color: const Color(0xFFFFD784),
            fontSize: compact ? 10 : 11,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _buildObjectiveCard(bool compact) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 9 : 11,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xCC48217A), Color(0xCC21174A)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _spellActivated
              ? const Color(0xFFFFD34D)
              : const Color(0xFFCD85FF),
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color:
                (_spellActivated ? const Color(0xFFFFD34D) : _level.glowColor)
                    .withValues(alpha: _spellActivated ? 0.42 : 0.2),
            blurRadius: _spellActivated ? 20 : 13,
          ),
        ],
      ),
      child: Row(
        children: [
          AnimatedScale(
            scale: _spellActivated ? 1.12 : 1,
            duration: const Duration(milliseconds: 350),
            child: Container(
              width: compact ? 42 : 48,
              height: compact ? 42 : 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _level.glowColor.withValues(alpha: 0.16),
                border: Border.all(
                  color: _level.glowColor.withValues(alpha: 0.72),
                ),
              ),
              child: Icon(
                _level.objectiveIcon,
                color: _level.glowColor,
                size: compact ? 25 : 29,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _level.objective,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 14 : 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _spellActivated
                      ? '${_level.rewardLabel} awakened!'
                      : _level.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFFE0C8FF),
                    fontSize: compact ? 10 : 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Icon(
            _spellActivated ? Icons.check_circle_rounded : Icons.auto_awesome,
            color: _spellActivated
                ? const Color(0xFF9CFFCA)
                : const Color(0xFFFFD784),
            size: compact ? 21 : 24,
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeSlots(double width, bool compact) {
    final slotGap = compact ? 4.0 : 6.0;
    final slotSize = math.min(
      compact ? 54.0 : 62.0,
      (width - 12 - slotGap * (_level.recipe.length - 1)) /
          _level.recipe.length,
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(_level.recipe.length, (index) {
          final target = magicRuneFor(_level.recipe[index]);
          final placedId = _placedRunes[index];
          final placedRune = placedId == null ? null : magicRuneFor(placedId);
          final isNext = index == _nextSlot && !_spellActivated;
          final isHinted = index == _hintedSlot;

          return Semantics(
            key: ValueKey('magic-slot-${index + 1}'),
            label: 'Spell slot ${index + 1}: ${target.name}',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: slotSize,
              height: slotSize,
              margin: EdgeInsets.symmetric(horizontal: slotGap / 2),
              decoration: BoxDecoration(
                color: placedRune == null
                    ? const Color(0xFF171235).withValues(alpha: 0.85)
                    : placedRune.color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: placedRune != null
                      ? placedRune.color
                      : isHinted
                          ? const Color(0xFFFFD34D)
                          : isNext
                              ? const Color(0xFF5BE7E1)
                              : const Color(0xFF9F64D5),
                  width: isHinted || isNext || placedRune != null ? 2.4 : 1.5,
                ),
                boxShadow: isHinted || isNext
                    ? [
                        BoxShadow(
                          color: (isHinted
                                  ? const Color(0xFFFFD34D)
                                  : const Color(0xFF5BE7E1))
                              .withValues(alpha: 0.42),
                          blurRadius: 12,
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    placedRune?.icon ?? target.icon,
                    size: slotSize * 0.48,
                    color: placedRune?.color ??
                        target.color.withValues(alpha: isNext ? 0.58 : 0.3),
                  ),
                  Positioned(
                    right: 3,
                    bottom: 1,
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.56),
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildRuneChoices(double cardWidth, double gap, bool compact) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: gap,
      runSpacing: gap,
      children: _level.choices.map((runeId) {
        final rune = magicRuneFor(runeId);
        final used = _placedRunes.contains(runeId);
        final hinted = _hintedSlot == _nextSlot &&
            _nextSlot >= 0 &&
            _level.recipe[_nextSlot] == runeId;
        final wrong = _wrongRuneId == runeId;

        return Semantics(
          button: true,
          enabled: !used && !_spellActivated,
          selected: hinted,
          label: '${rune.name} rune${used ? ', placed' : ''}',
          child: SizedBox(
            key: ValueKey('magic-rune-$runeId'),
            width: cardWidth,
            height: compact ? 64 : 70,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap:
                    used || _spellActivated ? null : () => _selectRune(runeId),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: used
                          ? [
                              const Color(0xFF342653),
                              const Color(0xFF211A39),
                            ]
                          : [
                              const Color(0xFF3B2461),
                              const Color(0xFF231943),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: wrong
                          ? const Color(0xFFFF7185)
                          : hinted
                              ? const Color(0xFFFFD34D)
                              : used
                                  ? rune.color.withValues(alpha: 0.28)
                                  : rune.color.withValues(alpha: 0.82),
                      width: hinted || wrong ? 2.5 : 1.5,
                    ),
                    boxShadow: hinted
                        ? [
                            BoxShadow(
                              color: const Color(0xFFFFD34D)
                                  .withValues(alpha: 0.4),
                              blurRadius: 12,
                            ),
                          ]
                        : null,
                  ),
                  child: Opacity(
                    opacity: used ? 0.45 : 1,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          rune.icon,
                          size: compact ? 25 : 28,
                          color: rune.color,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rune.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 9 : 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildActivatedSpell(bool compact) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF3C2468).withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: const Color(0xFFFFD34D).withValues(alpha: 0.8)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            color: Color(0xFFFFD34D),
            size: 19,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              '${_level.rewardLabel} restored!',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 7),
          const Icon(
            Icons.auto_awesome_rounded,
            color: Color(0xFF62E9E0),
            size: 19,
          ),
        ],
      ),
    );
  }
}

MagicSpellLevel magicLevelForStage(int stage) {
  if (stage < 1) {
    throw ArgumentError.value(stage, 'stage', 'Must be a positive level.');
  }
  if (stage <= kMagicSpellLevels.length) {
    return kMagicSpellLevels[stage - 1];
  }
  final length =
      (4 + (stage - kMagicSpellLevels.length - 1) ~/ 25).clamp(4, 12).toInt();
  final recipe = List<String>.generate(
    length,
    (index) => 'generated-$stage-$index',
  );
  final choices = [
    ...recipe,
    for (var index = length; index < length + 3; index++)
      'generated-$stage-$index',
  ];
  return MagicSpellLevel(
    objective: 'Unlock the Cosmic Spell $stage',
    description: 'Arrange the ${recipe.length} runes in the correct order.',
    rewardLabel: 'Cosmic Spell $stage',
    objectiveIcon: Icons.auto_awesome_rounded,
    glowColor: magicRuneFor(recipe.first).color,
    recipe: recipe,
    choices: choices,
  );
}
