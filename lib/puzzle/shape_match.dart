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
  // Level 1 deliberately retains its original four-piece state and interaction.
  final List<bool> _legacyMatched = [false, false, false, false];
  int? _pickedShape;

  late List<bool> _matched;
  int? _wrongTarget;

  static const List<_ShapeSpec> _levelOneShapes = [
    _ShapeSpec('Circle', Icons.circle, Color(0xFFEC4899)),
    _ShapeSpec('Triangle', Icons.change_history_rounded, Color(0xFFFACC15)),
    _ShapeSpec('Star', Icons.star_rounded, Color(0xFF4ADE80)),
    _ShapeSpec('Square', Icons.square_rounded, Color(0xFF38BDF8)),
  ];

  @override
  void initState() {
    super.initState();
    _matched = List<bool>.filled(_config.shapes.length, false);
  }

  _LevelConfig get _config => _levels[(widget.stage - 1).clamp(0, 7).toInt()];

  @override
  void didUpdateWidget(covariant ShapeMatchWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stage != oldWidget.stage) {
      _matched = List<bool>.filled(_config.shapes.length, false);
      _wrongTarget = null;
      _pickedShape = null;
    }
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      if (widget.stage == 1) {
        final idx = _legacyMatched.indexOf(false);
        if (idx != -1) _matchLegacy(idx);
      } else {
        final idx = _matched.indexOf(false);
        if (idx != -1) _matchNew(idx);
      }
    }
  }

  // Original Level 1 matching behavior — intentionally unchanged.
  void _matchLegacy(int idx) {
    setState(() {
      _legacyMatched[idx] = true;
      _pickedShape = null;
    });
    FeedbackService.tap();
    if (_legacyMatched.every((e) => e)) widget.onSolved();
  }

  void _matchNew(int idx) {
    if (_matched[idx]) return;
    setState(() {
      _matched[idx] = true;
      _wrongTarget = null;
    });
    FeedbackService.tap();
    if (_matched.every((e) => e)) widget.onSolved();
  }

  void _rejectDrop(int idx) {
    setState(() => _wrongTarget = idx);
    FeedbackService.error();
    Future<void>.delayed(const Duration(milliseconds: 550), () {
      if (mounted && _wrongTarget == idx) {
        setState(() => _wrongTarget = null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.stage == 1) return _buildOriginalLevelOne();
    return _buildDesignedLevel();
  }

  // Kept visually and behaviorally the same as the supplied Level 1 widget.
  Widget _buildOriginalLevelOne() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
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
              final s = _levelOneShapes[idx];
              final done = _legacyMatched[idx];
              return GestureDetector(
                onTap: () {
                  if (done) return;
                  if (_pickedShape == idx) {
                    _matchLegacy(idx);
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
              final s = _levelOneShapes[i];
              final done = _legacyMatched[i];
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
                    color: active
                        ? AppColors.royalGold.withValues(alpha: 0.25)
                        : null,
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

  Widget _buildDesignedLevel() {
    final config = _config;
    final count = config.shapes.length;
    final columns = count <= 4 ? 2 : 3;
    return Container(
      width: 340,
      height: 230,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF57251F), Color(0xFF25152B), Color(0xFF17152D)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFA45B), width: 1.8),
        boxShadow: const [
          BoxShadow(color: Color(0x665B241A), blurRadius: 14, offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Color(0xFFFFD27A), size: 15),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  config.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Text(
                '${_matched.where((v) => v).length}/$count',
                style: const TextStyle(
                  color: Color(0xFFFFD27A),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Drag each piece into its matching glowing slot',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 8.5),
          ),
          const SizedBox(height: 7),
          Expanded(
            child: Center(
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 6,
                ),
                itemCount: count,
                itemBuilder: (context, index) {
                  final shapeIndex = config.targetOrder[index];
                  return _buildTarget(config.shapes[shapeIndex], shapeIndex);
                },
              ),
            ),
          ),
          const SizedBox(height: 5),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF100F25).withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: 8,
              runSpacing: 3,
              children: List.generate(count, (index) {
                final shape = config.shapes[index];
                if (_matched[index]) {
                  return SizedBox(
                    width: 31,
                    height: 27,
                    child: Icon(Icons.check_circle_rounded,
                        color: shape.color.withValues(alpha: 0.55), size: 20),
                  );
                }
                return Draggable<int>(
                  data: index,
                  feedback: Material(
                    color: Colors.transparent,
                    child: _pieceIcon(shape, 34),
                  ),
                  childWhenDragging: Opacity(
                    opacity: 0.2,
                    child: _pieceIcon(shape, 25),
                  ),
                  onDragStarted: FeedbackService.tap,
                  child: Container(
                    width: 31,
                    height: 27,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: shape.color.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: shape.color.withValues(alpha: 0.55)),
                    ),
                    child: _pieceIcon(shape, 20),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTarget(_ShapeSpec shape, int index) {
    final done = _matched[index];
    final wrong = _wrongTarget == index;
    return DragTarget<int>(
      onWillAcceptWithDetails: (details) => !_matched[index],
      onAcceptWithDetails: (details) {
        if (details.data == index) {
          _matchNew(index);
        } else {
          _rejectDrop(index);
        }
      },
      builder: (context, candidates, rejected) {
        final hovering = candidates.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: done
                ? shape.color.withValues(alpha: 0.2)
                : wrong
                    ? const Color(0xFFB83245).withValues(alpha: 0.28)
                    : hovering
                        ? shape.color.withValues(alpha: 0.2)
                        : const Color(0xFF100F25).withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: wrong
                  ? const Color(0xFFFF7185)
                  : done || hovering
                      ? shape.color
                      : shape.color.withValues(alpha: 0.52),
              width: done || hovering || wrong ? 2 : 1.3,
            ),
            boxShadow: hovering || done
                ? [BoxShadow(color: shape.color.withValues(alpha: 0.25), blurRadius: 8)]
                : null,
          ),
          child: Center(
            child: AnimatedScale(
              scale: done ? 1 : 0.82,
              duration: const Duration(milliseconds: 220),
              curve: Curves.elasticOut,
              child: _pieceIcon(
                shape,
                30,
                color: done ? shape.color : shape.color.withValues(alpha: 0.30),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _pieceIcon(_ShapeSpec shape, double size, {Color? color}) => Icon(
        shape.icon,
        size: size,
        color: color ?? shape.color,
        shadows: [Shadow(color: (color ?? shape.color).withValues(alpha: 0.35), blurRadius: 7)],
      );
}

class _ShapeSpec {
  final String name;
  final IconData icon;
  final Color color;
  const _ShapeSpec(this.name, this.icon, this.color);
}

class _LevelConfig {
  final String title;
  final List<_ShapeSpec> shapes;
  final List<int> targetOrder;
  const _LevelConfig(this.title, this.shapes, this.targetOrder);
}

// Every stage owns a separate, intentionally authored shape set and arrangement.
const List<_LevelConfig> _levels = [
  _LevelConfig('ORIGINAL SHAPE DOCK', _ShapeMatchWidgetState._levelOneShapes, [0, 1, 2, 3]),
  _LevelConfig('MARS GEOMETRY', [
    _ShapeSpec('Circle', Icons.circle, Color(0xFFFF6B8A)),
    _ShapeSpec('Triangle', Icons.change_history_rounded, Color(0xFFFFC857)),
    _ShapeSpec('Diamond', Icons.diamond_rounded, Color(0xFF62D6FF)),
    _ShapeSpec('Hexagon', Icons.hexagon_rounded, Color(0xFF9BE564)),
  ], [2, 0, 3, 1]),
  _LevelConfig('GEOMETRY MIX', [
    _ShapeSpec('Pentagon', Icons.pentagon_rounded, Color(0xFFFF9F68)),
    _ShapeSpec('Star', Icons.star_rounded, Color(0xFFFFD166)),
    _ShapeSpec('Oval', Icons.circle_outlined, Color(0xFF76D7EA)),
    _ShapeSpec('Square', Icons.square_rounded, Color(0xFFB69CFF)),
    _ShapeSpec('Heart', Icons.favorite_rounded, Color(0xFFFF78A8)),
  ], [2, 0, 4, 1, 3]),
  _LevelConfig('MARS CREATURES', [
    _ShapeSpec('Cat', Icons.pets_rounded, Color(0xFFFFB86B)),
    _ShapeSpec('Butterfly', Icons.flutter_dash_rounded, Color(0xFF8FE3D0)),
    _ShapeSpec('Fish', Icons.set_meal_rounded, Color(0xFF70C7FF)),
    _ShapeSpec('Bird', Icons.egg_alt_rounded, Color(0xFFFFD66B)),
    _ShapeSpec('Turtle', Icons.cruelty_free_rounded, Color(0xFF9DDE77)),
  ], [3, 0, 4, 1, 2]),
  _LevelConfig('SPACE GARAGE', [
    _ShapeSpec('Rocket', Icons.rocket_launch_rounded, Color(0xFFFF9B71)),
    _ShapeSpec('Car', Icons.directions_car_filled_rounded, Color(0xFF70D6FF)),
    _ShapeSpec('Bicycle', Icons.pedal_bike_rounded, Color(0xFFFFD166)),
    _ShapeSpec('Train', Icons.train_rounded, Color(0xFFB69CFF)),
    _ShapeSpec('Airplane', Icons.flight_rounded, Color(0xFF8FE3D0)),
    _ShapeSpec('Boat', Icons.directions_boat_filled_rounded, Color(0xFFFF82A9)),
  ], [4, 1, 5, 0, 3, 2]),
  _LevelConfig('MYSTERY OBJECTS', [
    _ShapeSpec('Key', Icons.key_rounded, Color(0xFFFFD166)),
    _ShapeSpec('Lamp', Icons.lightbulb_rounded, Color(0xFFFFA36C)),
    _ShapeSpec('Gift', Icons.card_giftcard_rounded, Color(0xFFFF7FA8)),
    _ShapeSpec('Clock', Icons.access_time_filled_rounded, Color(0xFF7ED8FF)),
    _ShapeSpec('Crown', Icons.workspace_premium_rounded, Color(0xFFB7A0FF)),
    _ShapeSpec('Umbrella', Icons.umbrella_rounded, Color(0xFF8DE0B0)),
  ], [2, 5, 0, 4, 1, 3]),
  _LevelConfig('COSMIC COMBINATION', [
    _ShapeSpec('Moon', Icons.nightlight_round, Color(0xFFFFD166)),
    _ShapeSpec('Sun', Icons.wb_sunny_rounded, Color(0xFFFFA36C)),
    _ShapeSpec('Comet', Icons.bolt_rounded, Color(0xFF7ED8FF)),
    _ShapeSpec('Planet', Icons.public_rounded, Color(0xFFB7A0FF)),
    _ShapeSpec('Satellite', Icons.satellite_alt_rounded, Color(0xFF8DE0B0)),
    _ShapeSpec('Spark', Icons.auto_awesome_rounded, Color(0xFFFF82A9)),
  ], [5, 2, 4, 0, 3, 1]),
  _LevelConfig('MARS GRAND FINALE', [
    _ShapeSpec('Rocket', Icons.rocket_launch_rounded, Color(0xFFFF9B71)),
    _ShapeSpec('Star', Icons.star_rounded, Color(0xFFFFD166)),
    _ShapeSpec('Heart', Icons.favorite_rounded, Color(0xFFFF82A9)),
    _ShapeSpec('Planet', Icons.public_rounded, Color(0xFF7ED8FF)),
    _ShapeSpec('Crown', Icons.workspace_premium_rounded, Color(0xFFB7A0FF)),
    _ShapeSpec('Comet', Icons.bolt_rounded, Color(0xFF8DE0B0)),
  ], [1, 4, 0, 5, 2, 3]),
];
