import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/puzzle/crystal_kingdom_stages.dart';
import 'package:world_puzzle/model/crystal_light_path_model.dart';
import 'package:world_puzzle/puzzle/puzzle_snapshot.dart';
import 'package:world_puzzle/service/feedback_service.dart';

class CrystalSlideWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final VoidCallback? onHintProgress;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const CrystalSlideWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.onHintProgress,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<CrystalSlideWidget> createState() => _CrystalSlideWidgetState();
}

class _CrystalSlideWidgetState extends State<CrystalSlideWidget>
    with TickerProviderStateMixin {
  static const Color _panel = Color(0xFF111A42);
  static const Color _cyan = Color(0xFF56E7FF);
  static const Color _violet = Color(0xFFAA83FF);
  static const Color _pink = Color(0xFFFF7BD5);

  late CrystalLevel _level;
  late Map<String, int> _rotations;
  CrystalSimulation? _simulation;
  String? _hintedElementKey;
  bool _showPathHint = false;
  bool _restoring = false;
  bool _completionSent = false;
  int _corePhase = 0;
  late final AnimationController _pulseController;
  late final AnimationController _restoreController;

  List<CrystalElement> get _targets => _level.elements
      .where((element) => element.type == CrystalElementType.target)
      .toList();

  @override
  void initState() {
    super.initState();
    final savedPhase = snapshotInt(widget.initialState, 'corePhase');
    _corePhase = widget.stage == 8 &&
            savedPhase != null &&
            savedPhase >= 0 &&
            savedPhase < crystalCorePhases.length
        ? savedPhase
        : 0;
    _level = widget.stage == 8
        ? crystalCorePhases[_corePhase]
        : crystalLevelForStage(widget.stage);
    _rotations = {
      for (final element in _level.elements)
        if (element.isRotatable) element.point.key: element.initialRotation,
    };
    final savedRotations = widget.initialState?['rotations'];
    if (widget.stage == 8 && savedRotations is Map) {
      for (final element
          in _level.elements.where((element) => element.isRotatable)) {
        final value = savedRotations[element.point.key];
        if (value is int && (value == 0 || value == 1)) {
          _rotations[element.point.key] = value;
        }
      }
    }
    _simulation = CrystalLightEngine.trace(_level, _rotations);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..repeat(reverse: true);
    _restoreController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
    if (widget.stage == 8) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_checkSolved());
      });
    }
  }

  @override
  void didUpdateWidget(covariant CrystalSlideWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stage != oldWidget.stage) {
      final savedPhase = snapshotInt(widget.initialState, 'corePhase');
      _corePhase = widget.stage == 8 &&
              savedPhase != null &&
              savedPhase >= 0 &&
              savedPhase < crystalCorePhases.length
          ? savedPhase
          : 0;
      _level = widget.stage == 8
          ? crystalCorePhases[_corePhase]
          : crystalLevelForStage(widget.stage);
      _rotations = {
        for (final element in _level.elements)
          if (element.isRotatable) element.point.key: element.initialRotation,
      };
      final savedRotations = widget.initialState?['rotations'];
      if (savedRotations is Map) {
        for (final element
            in _level.elements.where((element) => element.isRotatable)) {
          final value = savedRotations[element.point.key];
          if (value is int && (value == 0 || value == 1)) {
            _rotations[element.point.key] = value;
          }
        }
      }
      setState(() {
        _simulation = CrystalLightEngine.trace(_level, _rotations);
        _hintedElementKey = null;
        _showPathHint = false;
        _restoring = false;
        _completionSent = false;
        _restoreController.reset();
      });
    } else if (widget.hintTrigger != oldWidget.hintTrigger) {
      if (widget.stage >= 8) _showNextHint();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _restoreController.dispose();
    super.dispose();
  }

  void _rotate(CrystalElement element) {
    if (_restoring || _completionSent || !element.isRotatable) return;
    unawaited(FeedbackService.tap());
    widget.onHintProgress?.call();
    setState(() {
      _rotations[element.point.key] =
          ((_rotations[element.point.key] ?? element.initialRotation) + 1) % 2;
      _hintedElementKey = null;
      _showPathHint = false;
      _simulation = CrystalLightEngine.trace(_level, _rotations);
    });
    if (widget.stage == 8) _saveState();
    if (_simulation!.wrongTargets.isNotEmpty) widget.onMistake?.call();
    unawaited(_checkSolved());
  }

  void _showNextHint() {
    if (_restoring || _completionSent) return;
    CrystalElement? next;
    for (final element in _level.elements) {
      if (element.isRotatable &&
          (_rotations[element.point.key] ?? element.initialRotation) !=
              element.solutionRotation) {
        next = element;
        break;
      }
    }

    setState(() {
      _hintedElementKey = next?.point.key;
      _showPathHint = true;
    });
    if (next == null) {
      unawaited(FeedbackService.error());
    } else {
      unawaited(FeedbackService.success());
    }
  }

  Future<void> _checkSolved() async {
    if (_completionSent || _restoring) return;
    if (!_coreSolved) return;

    setState(() {
      _restoring = true;
      _hintedElementKey = null;
      _showPathHint = false;
    });
    unawaited(_restoreController.forward());
    await Future<void>.delayed(const Duration(milliseconds: 1350));
    if (!mounted || _completionSent) return;
    if (widget.stage == 8 && _corePhase < crystalCorePhases.length - 1) {
      setState(() {
        _corePhase++;
        _level = crystalCorePhases[_corePhase];
        _rotations = {
          for (final element in _level.elements)
            if (element.isRotatable) element.point.key: element.initialRotation,
        };
        _simulation = CrystalLightEngine.trace(_level, _rotations);
        _restoring = false;
        _restoreController.reset();
      });
      _saveState();
      unawaited(FeedbackService.success());
      return;
    }
    _completionSent = true;
    widget.onSolved();
  }

  CrystalSimulation get _solutionSimulation {
    final solution = {
      for (final element in _level.elements)
        if (element.isRotatable) element.point.key: element.solutionRotation,
    };
    return CrystalLightEngine.trace(_level, solution);
  }

  bool get _coreSolved {
    final simulation = _simulation!;
    return _targets.every(
          (target) => simulation.activatedTargets.contains(target.point.key),
        ) &&
        simulation.wrongTargets.isEmpty;
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'corePhase': _corePhase,
      'rotations': _rotations,
      'completed': _corePhase == crystalCorePhases.length - 1 && _coreSolved,
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.stage < 8) {
      return CrystalKingdomStage(
        stage: widget.stage,
        hintTrigger: widget.hintTrigger,
        onSolved: widget.onSolved,
        onMistake: widget.onMistake,
        onHintProgress: widget.onHintProgress,
        initialState: widget.initialState,
        onStateChanged: widget.onStateChanged,
      );
    }

    final simulation = _simulation!;
    final litCount = _targets
        .where(
            (target) => simulation.activatedTargets.contains(target.point.key))
        .length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 420.0;
        final boardWidth = math.min(420.0, availableWidth).toDouble();
        final compact = boardWidth < 350;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildMissionCard(litCount, compact),
                  SizedBox(height: compact ? 9 : 13),
                  SizedBox(
                    width: boardWidth,
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: AnimatedBuilder(
                        animation: Listenable.merge(
                            [_pulseController, _restoreController]),
                        builder: (context, _) {
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF1B2860),
                                      Color(0xFF0A1236),
                                      Color(0xFF17113F),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: _cyan.withValues(alpha: .65),
                                    width: 1.7,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _violet.withValues(
                                        alpha:
                                            .12 + _pulseController.value * .12,
                                      ),
                                      blurRadius: 22,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(9),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(15),
                                  child: Stack(
                                    children: [
                                      Positioned.fill(
                                        child: CustomPaint(
                                          painter: _CrystalGridPainter(),
                                        ),
                                      ),
                                      Positioned.fill(
                                        child: CustomPaint(
                                          painter: _CrystalBeamPainter(
                                            beams: simulation.beams,
                                            previewBeams: _showPathHint
                                                ? _solutionSimulation.beams
                                                : const [],
                                          ),
                                        ),
                                      ),
                                      GridView.builder(
                                        padding: EdgeInsets.zero,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: _level.rows * _level.columns,
                                        gridDelegate:
                                            SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: _level.columns,
                                          crossAxisSpacing: 2,
                                          mainAxisSpacing: 2,
                                        ),
                                        itemBuilder: (context, index) {
                                          final row = index ~/ _level.columns;
                                          final column = index % _level.columns;
                                          return _buildCell(
                                            CrystalPoint(row, column),
                                            simulation,
                                            compact,
                                          );
                                        },
                                      ),
                                      if (_restoring)
                                        Positioned.fill(
                                          child: IgnorePointer(
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: _cyan.withValues(
                                                    alpha: .08 +
                                                        _restoreController
                                                                .value *
                                                            .17),
                                              ),
                                              child: Center(
                                                child: Transform.scale(
                                                  scale: .8 +
                                                      _restoreController.value *
                                                          .65,
                                                  child: Icon(
                                                    Icons.diamond_rounded,
                                                    size: boardWidth * .25,
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: .75 +
                                                                _restoreController
                                                                        .value *
                                                                    .25),
                                                    shadows: const [
                                                      Shadow(
                                                        color: _cyan,
                                                        blurRadius: 32,
                                                      ),
                                                      Shadow(
                                                        color: _pink,
                                                        blurRadius: 48,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 8 : 11),
                  _buildLegend(compact),
                  SizedBox(height: compact ? 6 : 9),
                  Text(
                    _restoring
                        ? 'CRYSTAL ENERGY RESTORED!'
                        : _hintedElementKey != null
                            ? _hintInstruction()
                            : _showPathHint
                                ? 'GOLDEN PATH = SOLUTION PREVIEW'
                                : 'TAP A MIRROR OR PRISM TO ROTATE IT',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _restoring ? _cyan : const Color(0xFFB8C6F5),
                      fontSize: compact ? 9 : 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.05,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _hintInstruction() {
    final element = _level.elements.firstWhere(
      (candidate) => candidate.point.key == _hintedElementKey,
    );
    if (element.type == CrystalElementType.prism) {
      return element.solutionRotation == 0
          ? 'HINT: TURN THE PRISM CLOCKWISE'
          : 'HINT: TURN THE PRISM COUNTERCLOCKWISE';
    }
    return element.solutionRotation == 0
        ? 'HINT: SET THE MIRROR TO /'
        : 'HINT: SET THE MIRROR TO BACKSLASH';
  }

  Widget _buildMissionCard(int litCount, bool compact) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 11 : 14,
        vertical: compact ? 9 : 11,
      ),
      decoration: BoxDecoration(
        color: _panel.withValues(alpha: .96),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _violet.withValues(alpha: .48)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [_cyan, _violet],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _cyan.withValues(alpha: .25),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const Icon(Icons.bolt_rounded,
                    color: Color(0xFF09112F), size: 21),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _level.name.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 12 : 14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .7,
                      ),
                    ),
                    Text(
                      'LEVEL ${_level.number}  •  ${_level.difficulty}',
                      style: const TextStyle(
                        color: Color(0xFF9FB2E9),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .55,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF09112F),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _cyan.withValues(alpha: .5)),
                ),
                child: Text(
                  widget.stage == 8
                      ? 'CORE ${_corePhase + 1}/3 · $litCount/${_targets.length}'
                      : '$litCount/${_targets.length} LIT',
                  style: const TextStyle(
                    color: _cyan,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _level.instruction,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: const Color(0xFFD8E1FF),
              fontSize: compact ? 10 : 11,
              height: 1.25,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: litCount / _targets.length,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: .09),
              valueColor: const AlwaysStoppedAnimation(_cyan),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCell(
    CrystalPoint point,
    CrystalSimulation simulation,
    bool compact,
  ) {
    final element = _elementAt(point);
    final emitter = _emitterAt(point);
    final isHinted = _hintedElementKey == point.key;
    final isLitTarget = simulation.activatedTargets.contains(point.key);
    final beamColors = simulation.beams
        .where((beam) => beam.point == point)
        .map((beam) => _crystalColor(beam.color))
        .toSet();

    Widget content;
    Color border = Colors.white.withValues(alpha: .07);
    Color fill = const Color(0xFF111B43).withValues(alpha: .52);

    if (emitter != null) {
      border = _cyan.withValues(alpha: .8);
      fill = _cyan.withValues(alpha: .12);
      content = _cellIcon(
        Icons.flash_on_rounded,
        _crystalColor(emitter.color),
        compact,
      );
    } else if (element == null) {
      content = const SizedBox.shrink();
    } else {
      switch (element.type) {
        case CrystalElementType.mirror:
          border = isHinted ? const Color(0xFFFFD66B) : _cyan;
          fill = const Color(0xFF17365C).withValues(alpha: .88);
          final rotation = _rotations[point.key] ?? element.initialRotation;
          content = Transform.rotate(
            angle: rotation == 0 ? -math.pi / 4 : math.pi / 4,
            child: _cellIcon(Icons.remove_rounded, _cyan, compact),
          );
          break;
        case CrystalElementType.prism:
          border = isHinted ? const Color(0xFFFFD66B) : _violet;
          fill = const Color(0xFF33245D).withValues(alpha: .9);
          final rotation = _rotations[point.key] ?? element.initialRotation;
          content = Transform.rotate(
            angle: rotation == 0 ? 0 : math.pi,
            child: _cellIcon(Icons.change_history_rounded, _violet, compact),
          );
          break;
        case CrystalElementType.portal:
          final isLitPortal = simulation.visitedCells.contains(point.key);
          border = _pink.withValues(alpha: isLitPortal ? 1 : .65);
          fill = _pink.withValues(alpha: isLitPortal ? .34 : .13);
          content = _cellIcon(Icons.blur_circular_rounded, _pink, compact);
          break;
        case CrystalElementType.filter:
          final filterColor = _crystalColor(element.color);
          border = filterColor;
          fill = filterColor.withValues(alpha: .18);
          content = _cellIcon(
            Icons.filter_vintage_rounded,
            filterColor,
            compact,
          );
          break;
        case CrystalElementType.target:
          final targetColor = _crystalColor(element.color);
          border =
              isLitTarget ? targetColor : targetColor.withValues(alpha: .65);
          fill = targetColor.withValues(alpha: isLitTarget ? .34 : .12);
          content = AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) => Icon(
              Icons.diamond_rounded,
              size: compact ? 18 : 24,
              color: targetColor.withValues(
                alpha: isLitTarget ? 1 : .55 + _pulseController.value * .3,
              ),
              shadows: [
                Shadow(
                  color: targetColor.withValues(alpha: isLitTarget ? .95 : .35),
                  blurRadius: isLitTarget ? 15 : 7,
                ),
              ],
            ),
          );
          break;
        case CrystalElementType.obstacle:
          border = const Color(0xFF59617D);
          fill = const Color(0xFF080B1D);
          content = _cellIcon(
            Icons.hexagon_rounded,
            const Color(0xFF68708E),
            compact,
          );
          break;
      }
    }

    if (beamColors.isNotEmpty && element?.type != CrystalElementType.target) {
      final beamColor = beamColors.first;
      fill = Color.alphaBlend(beamColor.withValues(alpha: .18), fill);
    }

    return GestureDetector(
      key: ValueKey('crystal-cell-${point.row}-${point.column}'),
      behavior: HitTestBehavior.opaque,
      onTap: element?.isRotatable == true ? () => _rotate(element!) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(compact ? 6 : 8),
          border: Border.all(
            color: border,
            width: isHinted ? 2.2 : 1,
          ),
          boxShadow: [
            if (isLitTarget || isHinted)
              BoxShadow(
                color: (isHinted ? const Color(0xFFFFD66B) : border)
                    .withValues(alpha: .38),
                blurRadius: 10,
              ),
          ],
        ),
        child: Center(child: content),
      ),
    );
  }

  Widget _cellIcon(IconData icon, Color color, bool compact) => Icon(
        icon,
        size: compact ? 17 : 22,
        color: color,
        shadows: [Shadow(color: color.withValues(alpha: .7), blurRadius: 8)],
      );

  Widget _buildLegend(bool compact) {
    final entries = [
      ('SOURCE', _cyan, Icons.flash_on_rounded),
      ('MIRROR', _cyan, Icons.remove_rounded),
      ('PRISM', _violet, Icons.diamond_rounded),
      ('TARGET', _pink, Icons.diamond_outlined),
    ];
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: compact ? 9 : 15,
      runSpacing: 5,
      children: entries
          .map(
            (entry) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(entry.$3, size: 12, color: entry.$2),
                const SizedBox(width: 3),
                Text(
                  entry.$1,
                  style: const TextStyle(
                    color: Color(0xFF9DAEDB),
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .5,
                  ),
                ),
              ],
            ),
          )
          .toList(),
    );
  }

  CrystalElement? _elementAt(CrystalPoint point) {
    for (final element in _level.elements) {
      if (element.point == point) return element;
    }
    return null;
  }

  CrystalEmitter? _emitterAt(CrystalPoint point) {
    for (final emitter in _level.emitters) {
      if (emitter.point == point) return emitter;
    }
    return null;
  }

  Color _crystalColor(CrystalColor color) {
    switch (color) {
      case CrystalColor.cyan:
        return const Color(0xFF56E7FF);
      case CrystalColor.violet:
        return const Color(0xFFB69AFF);
      case CrystalColor.pink:
        return const Color(0xFFFF78D4);
      case CrystalColor.gold:
        return const Color(0xFFFFD66B);
      case CrystalColor.green:
        return const Color(0xFF7CFFB2);
    }
  }
}

class _CrystalGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF8FA7F2).withValues(alpha: .075)
      ..strokeWidth = .7;
    const count = 7;
    final cellWidth = size.width / count;
    final cellHeight = size.height / count;
    for (var i = 1; i < count; i++) {
      final x = i * cellWidth;
      final y = i * cellHeight;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CrystalBeamPainter extends CustomPainter {
  final List<CrystalBeam> beams;
  final List<CrystalBeam> previewBeams;

  const _CrystalBeamPainter({
    required this.beams,
    required this.previewBeams,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawBeams(canvas, size, previewBeams, preview: true);
    _drawBeams(canvas, size, beams, preview: false);
  }

  void _drawBeams(
    Canvas canvas,
    Size size,
    List<CrystalBeam> paths, {
    required bool preview,
  }) {
    const gridSize = 7;
    final cellWidth = size.width / gridSize;
    final cellHeight = size.height / gridSize;

    for (final beam in paths) {
      final center = Offset(
        (beam.point.column + .5) * cellWidth,
        (beam.point.row + .5) * cellHeight,
      );
      final incomingVector = _vector(beam.incoming);
      final outgoingVector = _vector(beam.outgoing);
      final start = Offset(
        center.dx - incomingVector.dx * cellWidth * .48,
        center.dy - incomingVector.dy * cellHeight * .48,
      );
      final end = Offset(
        center.dx + outgoingVector.dx * cellWidth * .48,
        center.dy + outgoingVector.dy * cellHeight * .48,
      );
      final color = preview ? const Color(0xFFFFD66B) : _color(beam.color);
      final glow = Paint()
        ..color = color.withValues(alpha: preview ? .25 : .42)
        ..strokeWidth = preview ? 5 : 6
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      final line = Paint()
        ..color = color.withValues(alpha: preview ? .7 : .95)
        ..strokeWidth = preview ? 1.5 : 2.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(start, center, glow);
      canvas.drawLine(center, end, glow);
      canvas.drawLine(start, center, line);
      canvas.drawLine(center, end, line);
      if (!preview) {
        final dot = Paint()..color = color.withValues(alpha: .9);
        canvas.drawCircle(center, 1.8, dot);
      }
    }
  }

  Offset _vector(BeamDirection direction) {
    switch (direction) {
      case BeamDirection.up:
        return const Offset(0, -1);
      case BeamDirection.right:
        return const Offset(1, 0);
      case BeamDirection.down:
        return const Offset(0, 1);
      case BeamDirection.left:
        return const Offset(-1, 0);
    }
  }

  Color _color(CrystalColor color) {
    switch (color) {
      case CrystalColor.cyan:
        return const Color(0xFF56E7FF);
      case CrystalColor.violet:
        return const Color(0xFFB69AFF);
      case CrystalColor.pink:
        return const Color(0xFFFF78D4);
      case CrystalColor.gold:
        return const Color(0xFFFFD66B);
      case CrystalColor.green:
        return const Color(0xFF7CFFB2);
    }
  }

  @override
  bool shouldRepaint(covariant _CrystalBeamPainter oldDelegate) =>
      oldDelegate.beams != beams || oldDelegate.previewBeams != previewBeams;
}
