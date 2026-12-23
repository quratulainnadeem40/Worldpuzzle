import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'levels.dart';
import 'models.dart';
import 'solver.dart';
import 'storage.dart';

class ColorBlockJamScreen extends StatefulWidget {
  const ColorBlockJamScreen({super.key, this.initialLevelNumber});

  final int? initialLevelNumber;

  @override
  State<ColorBlockJamScreen> createState() => _ColorBlockJamScreenState();
}

class _ColorBlockJamScreenState extends State<ColorBlockJamScreen>
    with SingleTickerProviderStateMixin {
  static const int _freezeCostCoins = 40;

  late JamLevel _level;
  late JamBoardState _board;
  final List<JamBoardState> _undoStack = [];
  final List<_ExitAnimationPiece> _exitingPieces = [];
  final List<_BurstParticle> _particles = [];

  Timer? _countdownTimer;
  Timer? _fxTimer;
  Timer? _completionDelayTimer;
  late final AnimationController _pulseController;

  int _secondsLeft = 60;
  bool _timerStarted = false;
  int _freezeBonusSeconds = 0;
  bool _completing = false;
  bool _levelFinished = false;
  bool _levelFailed = false;
  int _coins = 150;
  bool _soundOn = true;

  // Active drag state
  String? _draggingId;
  int _dragStartRow = 0;
  int _dragStartCol = 0;
  int _dragCurRow = 0;
  int _dragCurCol = 0;
  double _fracRow = 0;
  double _fracCol = 0;
  JamBoardState? _preDragBoard;
  EdgeSide? _hoverGateSide;

  // Hint & toast feedback
  JamHintMove? _activeHint;
  String? _toastMessage;
  Timer? _toastTimer;
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _coins = ColorBlockJamStore.coins;
    _soundOn = ColorBlockJamStore.soundEnabled;
    _loadLevel(widget.initialLevelNumber ?? ColorBlockJamStore.currentLevel);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _fxTimer?.cancel();
    _completionDelayTimer?.cancel();
    _toastTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _loadLevel(int number) {
    _countdownTimer?.cancel();
    _fxTimer?.cancel();
    _completionDelayTimer?.cancel();
    final level = JamLevels.forNumber(number);
    unawaited(ColorBlockJamStore.setCurrentLevel(number));
    setState(() {
      _level = level;
      _board = level.initialBoard();
      _undoStack.clear();
      _exitingPieces.clear();
      _particles.clear();
      _secondsLeft = level.timeLimitSeconds;
      _timerStarted = false;
      _freezeBonusSeconds = 0;
      _completing = false;
      _levelFinished = false;
      _levelFailed = false;
      _draggingId = null;
      _fracRow = 0;
      _fracCol = 0;
      _hoverGateSide = null;
      _activeHint = null;
    });
  }

  void _startTimerIfNeeded() {
    if (_timerStarted || _levelFinished || _levelFailed) return;
    _timerStarted = true;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _levelFinished || _levelFailed) return;
      if (_freezeBonusSeconds > 0) {
        setState(() => _freezeBonusSeconds--);
        return;
      }
      if (_secondsLeft <= 1) {
        _countdownTimer?.cancel();
        setState(() {
          _secondsLeft = 0;
          _levelFailed = true;
          _draggingId = null;
          _fracRow = 0;
          _fracCol = 0;
        });
        _hapticHeavy();
        return;
      }
      setState(() => _secondsLeft--);
    });
  }

  void _hapticLight() {
    if (_soundOn) HapticFeedback.selectionClick();
  }

  void _hapticMedium() {
    if (_soundOn) HapticFeedback.mediumImpact();
  }

  void _hapticHeavy() {
    if (_soundOn) HapticFeedback.heavyImpact();
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    setState(() => _toastMessage = message);
    _toastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _toastMessage = null);
    });
  }

  void _startFxLoop() {
    if (_fxTimer?.isActive ?? false) return;
    _fxTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!mounted) {
        _fxTimer?.cancel();
        return;
      }
      var anyActive = false;
      for (final exiting in _exitingPieces) {
        exiting.progress = (exiting.progress + 0.08).clamp(0.0, 1.0);
        if (exiting.progress < 1.0) anyActive = true;
      }
      _exitingPieces.removeWhere((e) => e.progress >= 1.0);

      for (final p in _particles) {
        p.x += p.vx;
        p.y += p.vy;
        p.vy += 0.06;
        p.life -= 0.032;
        if (p.life > 0) anyActive = true;
      }
      _particles.removeWhere((p) => p.life <= 0);

      setState(() {});
      if (!anyActive && _exitingPieces.isEmpty && _particles.isEmpty) {
        _fxTimer?.cancel();
      }
    });
  }

  void _spawnBurst(double centerX, double centerY, Color color, int count) {
    for (var i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * math.pi * 2;
      final speed = 1.4 + _rng.nextDouble() * 3.6;
      _particles.add(
        _BurstParticle(
          x: centerX,
          y: centerY,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed - 1.2,
          radius: 3.0 + _rng.nextDouble() * 4.5,
          color: color,
        ),
      );
    }
    _startFxLoop();
  }

  void _undo() {
    if (_undoStack.isEmpty || _levelFinished || _levelFailed) return;
    _hapticLight();
    setState(() {
      _board = _undoStack.removeLast();
      _activeHint = null;
      _draggingId = null;
      _fracRow = 0;
      _fracCol = 0;
    });
  }

  void _useHint() {
    if (_levelFinished || _levelFailed) return;
    final hint = JamSolver.findBestNextMove(_board);
    if (hint == null) {
      _showToast('Try sliding a block out of the main corridor');
      return;
    }
    _hapticLight();
    setState(() => _activeHint = hint);
    final piece = _board.blockById(hint.pieceId);
    if (piece != null) {
      final action = hint.exitSide != null
          ? 'Slide ${piece.color.label} block to its ${hint.exitSide!.name} gate'
          : 'Move ${piece.color.label} block to clear space';
      _showToast(action);
    }
  }

  Future<void> _useTimeFreeze() async {
    if (_levelFinished) return;
    if (_coins < _freezeCostCoins) {
      _showToast('Need $_freezeCostCoins coins for +20s Time Freeze');
      return;
    }
    _hapticMedium();
    final nextCoins = _coins - _freezeCostCoins;
    await ColorBlockJamStore.setCoins(nextCoins);
    if (!mounted) return;
    setState(() {
      _coins = nextCoins;
      _secondsLeft += 20;
      _freezeBonusSeconds = 8;
      _levelFailed = false;
    });
    _startTimerIfNeeded();
    _showToast('+20s & Timer Frozen for 8s!');
  }

  int _starsEarned() {
    final ratio = _secondsLeft / math.max(1, _level.timeLimitSeconds);
    if (ratio >= 0.5) return 3;
    if (ratio >= 0.22) return 2;
    return 1;
  }

  Future<void> _completeLevel() async {
    _countdownTimer?.cancel();
    _hapticHeavy();
    final stars = _starsEarned();
    final reward = 30 + stars * 15;
    final nextCoins = _coins + reward;
    await ColorBlockJamStore.recordLevelStars(_level.number, stars);
    await ColorBlockJamStore.setUnlockedLevel(_level.number + 1);
    await ColorBlockJamStore.setCoins(nextCoins);
    if (!mounted) return;
    setState(() {
      _levelFinished = true;
      _coins = nextCoins;
    });
  }

  void _commitExit(
    BlockPiece movedPiece,
    EdgeSide exitSide,
    double cellSize,
    double rimSize,
  ) {
    final baseBoard = _preDragBoard ?? _board;
    _undoStack.add(baseBoard);

    final stagedBoard =
        (movedPiece.row != _dragStartRow || movedPiece.col != _dragStartCol)
            ? _board.withMovedBlock(
                movedPiece.id,
                movedPiece.row,
                movedPiece.col,
              )
            : _board;
    final nextBoard = stagedBoard.applyExit(movedPiece.id);

    final centerCol = (movedPiece.minCol + movedPiece.maxCol + 1) / 2;
    final centerRow = (movedPiece.minRow + movedPiece.maxRow + 1) / 2;
    final px = rimSize + centerCol * cellSize;
    final py = rimSize + centerRow * cellSize;

    _exitingPieces.add(
      _ExitAnimationPiece(
        piece: movedPiece,
        side: exitSide,
        peeledOnly: movedPiece.hasLayer,
      ),
    );
    _spawnBurst(px, py, movedPiece.color.face, 16);
    _hapticMedium();

    setState(() {
      _board = nextBoard;
      _draggingId = null;
      _fracRow = 0;
      _fracCol = 0;
      _hoverGateSide = null;
      _preDragBoard = null;
      _activeHint = null;
    });

    if (movedPiece.hasLayer) {
      _showToast('Outer layer peeled! Clear ${movedPiece.innerColor!.label} core');
    } else if (nextBoard.isSolved && !_completing) {
      _completing = true;
      _countdownTimer?.cancel();
      _completionDelayTimer?.cancel();
      _completionDelayTimer = Timer(
        const Duration(milliseconds: 420),
        () {
          if (mounted) {
            unawaited(_completeLevel());
          }
        },
      );
    }
  }

  void _handlePanStart(
    DragStartDetails details,
    double cellSize,
    double rimSize,
  ) {
    if (_completing || _levelFinished || _levelFailed) return;
    final local = details.localPosition;
    final c = ((local.dx - rimSize) / cellSize).floor();
    final r = ((local.dy - rimSize) / cellSize).floor();
    if (r < 0 || r >= _board.rows || c < 0 || c >= _board.cols) return;

    BlockPiece? hit;
    for (final piece in _board.blocks) {
      if (piece.occupiedCells.any((pt) => pt.x == r && pt.y == c)) {
        hit = piece;
        break;
      }
    }
    if (hit == null) return;

    if (hit.isFrozen) {
      _hapticLight();
      _showToast(
        'Frozen! Clear ${hit.freezeRemaining} more block${hit.freezeRemaining > 1 ? 's' : ''} first',
      );
      return;
    }

    _startTimerIfNeeded();
    setState(() {
      _draggingId = hit!.id;
      _dragStartRow = hit.row;
      _dragStartCol = hit.col;
      _dragCurRow = hit.row;
      _dragCurCol = hit.col;
      _fracRow = 0;
      _fracCol = 0;
      _preDragBoard = _board;
      _hoverGateSide = null;
    });
  }

  void _handlePanUpdate(
    DragUpdateDetails details,
    double cellSize,
    double rimSize,
  ) {
    final id = _draggingId;
    if (id == null || _levelFinished || _levelFailed) return;

    final piece = _board.blockById(id);
    if (piece == null) return;

    final dRowCells = details.delta.dy / cellSize;
    final dColCells = details.delta.dx / cellSize;

    var curRow = _dragCurRow;
    var curCol = _dragCurCol;
    var fracRow = piece.allowsAxis(horizontal: false) ? _fracRow + dRowCells : 0.0;
    var fracCol = piece.allowsAxis(horizontal: true) ? _fracCol + dColCells : 0.0;

    // Resolve integer steps along whichever axis has greater intent first.
    for (var iter = 0; iter < 6; iter++) {
      final workingPiece = piece.copyWith(row: curRow, col: curCol);

      // Immediate gate exit check when pulled past threshold toward a gate.
      EdgeSide? triggeredExit;
      for (final side in EdgeSide.values) {
        if (_board.matchingExitGate(workingPiece, side) == null) continue;
        final outwardPull = switch (side) {
          EdgeSide.top => -fracRow,
          EdgeSide.bottom => fracRow,
          EdgeSide.left => -fracCol,
          EdgeSide.right => fracCol,
        };
        if (outwardPull >= 0.65) {
          triggeredExit = side;
          break;
        }
      }
      if (triggeredExit != null) {
        _commitExit(workingPiece, triggeredExit, cellSize, rimSize);
        return;
      }

      var stepped = false;
      if (fracCol.abs() >= fracRow.abs() && fracCol.abs() >= 0.52) {
        final step = fracCol > 0 ? 1 : -1;
        if (_board.canOccupy(workingPiece, curRow, curCol + step)) {
          curCol += step;
          fracCol -= step;
          stepped = true;
          _hapticLight();
        }
      }
      if (!stepped && fracRow.abs() >= 0.52) {
        final step = fracRow > 0 ? 1 : -1;
        if (_board.canOccupy(workingPiece, curRow + step, curCol)) {
          curRow += step;
          fracRow -= step;
          stepped = true;
          _hapticLight();
        }
      }
      if (!stepped && fracCol.abs() >= 0.52) {
        final step = fracCol > 0 ? 1 : -1;
        if (_board.canOccupy(workingPiece, curRow, curCol + step)) {
          curCol += step;
          fracCol -= step;
          stepped = true;
          _hapticLight();
        }
      }
      if (!stepped) break;
    }

    // Clamp remaining visual fractional offset cleanly against adjacent walls
    // or matching gates.
    final settledPiece = piece.copyWith(row: curRow, col: curCol);
    final canUp = _board.canOccupy(settledPiece, curRow - 1, curCol);
    final canDown = _board.canOccupy(settledPiece, curRow + 1, curCol);
    final canLeft = _board.canOccupy(settledPiece, curRow, curCol - 1);
    final canRight = _board.canOccupy(settledPiece, curRow, curCol + 1);

    final exitTop = _board.matchingExitGate(settledPiece, EdgeSide.top) != null;
    final exitBottom =
        _board.matchingExitGate(settledPiece, EdgeSide.bottom) != null;
    final exitLeft = _board.matchingExitGate(settledPiece, EdgeSide.left) != null;
    final exitRight =
        _board.matchingExitGate(settledPiece, EdgeSide.right) != null;

    fracRow = fracRow.clamp(
      canUp ? -0.49 : (exitTop ? -0.85 : -0.06),
      canDown ? 0.49 : (exitBottom ? 0.85 : 0.06),
    );
    fracCol = fracCol.clamp(
      canLeft ? -0.49 : (exitLeft ? -0.85 : -0.06),
      canRight ? 0.49 : (exitRight ? 0.85 : 0.06),
    );

    EdgeSide? hoverGate;
    if (exitTop && fracRow < -0.1) hoverGate = EdgeSide.top;
    if (exitBottom && fracRow > 0.1) hoverGate = EdgeSide.bottom;
    if (exitLeft && fracCol < -0.1) hoverGate = EdgeSide.left;
    if (exitRight && fracCol > 0.1) hoverGate = EdgeSide.right;

    setState(() {
      if (curRow != _dragCurRow || curCol != _dragCurCol) {
        _board = _board.withMovedBlock(id, curRow, curCol);
      }
      _dragCurRow = curRow;
      _dragCurCol = curCol;
      _fracRow = fracRow;
      _fracCol = fracCol;
      _hoverGateSide = hoverGate;
      _activeHint = null;
    });
  }

  void _handlePanEnd(double cellSize, double rimSize) {
    final id = _draggingId;
    if (id == null) return;
    final piece = _board.blockById(id);

    if (piece != null) {
      for (final side in EdgeSide.values) {
        if (_board.matchingExitGate(piece, side) == null) continue;
        final outwardPull = switch (side) {
          EdgeSide.top => -_fracRow,
          EdgeSide.bottom => _fracRow,
          EdgeSide.left => -_fracCol,
          EdgeSide.right => _fracCol,
        };
        if (outwardPull >= 0.45) {
          _commitExit(piece, side, cellSize, rimSize);
          return;
        }
      }

      if (_preDragBoard != null &&
          (_dragCurRow != _dragStartRow || _dragCurCol != _dragStartCol)) {
        _undoStack.add(_preDragBoard!);
      }
    }

    setState(() {
      _draggingId = null;
      _fracRow = 0;
      _fracCol = 0;
      _hoverGateSide = null;
      _preDragBoard = null;
    });
  }

  void _openLevelPicker() {
    final unlocked = ColorBlockJamStore.unlockedLevel;
    final totalShow = math.max(JamLevels.handcraftedCount, unlocked + 2);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF151C38),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.grid_view_rounded,
                      color: Color(0xFF38BDF8),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Select Level',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    itemCount: totalShow,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.0,
                    ),
                    itemBuilder: (_, idx) {
                      final lvl = idx + 1;
                      final isUnlocked = lvl <= unlocked;
                      final isSelected = lvl == _level.number;
                      final stars = ColorBlockJamStore.starsForLevel(lvl);
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: isUnlocked
                            ? () {
                                Navigator.of(ctx).pop();
                                _loadLevel(lvl);
                              }
                            : null,
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF2563EB)
                                : isUnlocked
                                    ? const Color(0xFF1E293B)
                                    : const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF93C5FD)
                                  : isUnlocked
                                      ? Colors.white24
                                      : Colors.white10,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (!isUnlocked)
                                const Icon(
                                  Icons.lock_rounded,
                                  size: 18,
                                  color: Colors.white38,
                                )
                              else ...[
                                Text(
                                  '$lvl',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(
                                    3,
                                    (s) => Icon(
                                      Icons.star_rounded,
                                      size: 13,
                                      color: s < stars
                                          ? const Color(0xFFFACC15)
                                          : Colors.white24,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final timerUrgent = _secondsLeft <= 15 && _freezeBonusSeconds == 0;
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');

    return Scaffold(
      backgroundColor: const Color(0xFFDCE6FA),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF1F6FF),
              Color(0xFFDCE6FA),
              Color(0xFFC5D5F5),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  // Top Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                    child: LayoutBuilder(
                      builder: (context, barConstraints) {
                        final compact = barConstraints.maxWidth < 380;
                        final gap = compact ? 6.0 : 8.0;
                        return Row(
                          children: [
                            _HudPillButton(
                              icon: Icons.arrow_back_rounded,
                              label: compact ? '' : 'Hub',
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            SizedBox(width: gap),
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: _openLevelPicker,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 8 : 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF3CB5FF),
                                        Color(0xFF1D74DC),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: const Color(0xFF1E3A5F),
                                      width: 1.5,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x331E3A5F),
                                        offset: Offset(0, 3),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          'Level ${_level.number}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: compact ? 13 : 14,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 18,
                                        color: Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: gap),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 9 : 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: _freezeBonusSeconds > 0
                                      ? const [
                                          Color(0xFF22D3EE),
                                          Color(0xFF0284C7),
                                        ]
                                      : timerUrgent
                                          ? const [
                                              Color(0xFFF87171),
                                              Color(0xFFDC2626),
                                            ]
                                          : const [
                                              Color(0xFF2C98F0),
                                              Color(0xFF155CC0),
                                            ],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFF1E3A5F),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _freezeBonusSeconds > 0
                                        ? Icons.ac_unit_rounded
                                        : Icons.timer_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _freezeBonusSeconds > 0
                                        ? 'ICE ${_freezeBonusSeconds}s'
                                        : '$mins:$secs',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: gap),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 9 : 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF273452),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFF1E293B),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.monetization_on_rounded,
                                    size: 16,
                                    color: Color(0xFFFACC15),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$_coins',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  // Title & Hint Banner
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                _level.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              onPressed: () async {
                                final next = !_soundOn;
                                await ColorBlockJamStore.setSoundEnabled(next);
                                if (mounted) setState(() => _soundOn = next);
                              },
                              icon: Icon(
                                _soundOn
                                    ? Icons.vibration_rounded
                                    : Icons.do_not_disturb_on_outlined,
                                size: 18,
                                color: const Color(0xFF475569),
                              ),
                              tooltip: 'Toggle Haptics',
                            ),
                          ],
                        ),
                        Text(
                          _toastMessage ?? _level.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: _toastMessage != null
                                ? const Color(0xFFB45309)
                                : const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Main Puzzle Board
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final maxSide = math.min(
                              constraints.maxWidth,
                              constraints.maxHeight,
                            );
                            final rimSize = (maxSide * 0.068).clamp(16.0, 26.0);
                            final gridMaxWidth =
                                (constraints.maxWidth - rimSize * 2)
                                    .clamp(120.0, 520.0);
                            final gridMaxHeight =
                                (constraints.maxHeight - rimSize * 2)
                                    .clamp(120.0, 520.0);
                            final cellSize = math.min(
                              gridMaxWidth / _board.cols,
                              gridMaxHeight / _board.rows,
                            );
                            final boardW = cellSize * _board.cols + rimSize * 2;
                            final boardH = cellSize * _board.rows + rimSize * 2;

                            return SizedBox(
                              width: boardW,
                              height: boardH,
                              child: GestureDetector(
                                key: const ValueKey('cbj-board'),
                                behavior: HitTestBehavior.opaque,
                                onPanStart: (d) =>
                                    _handlePanStart(d, cellSize, rimSize),
                                onPanUpdate: (d) =>
                                    _handlePanUpdate(d, cellSize, rimSize),
                                onPanEnd: (_) =>
                                    _handlePanEnd(cellSize, rimSize),
                                onPanCancel: () =>
                                    _handlePanEnd(cellSize, rimSize),
                                child: AnimatedBuilder(
                                  animation: _pulseController,
                                  builder: (context, _) {
                                    return CustomPaint(
                                      size: Size(boardW, boardH),
                                      painter: _JamBoardPainter(
                                        board: _board,
                                        cellSize: cellSize,
                                        rimSize: rimSize,
                                        draggingId: _draggingId,
                                        fracRow: _fracRow,
                                        fracCol: _fracCol,
                                        hoverGateSide: _hoverGateSide,
                                        activeHint: _activeHint,
                                        pulseValue: _pulseController.value,
                                        exitingPieces: _exitingPieces,
                                        particles: _particles,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  // Bottom Action Toolbar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: _BottomActionButton(
                            icon: Icons.refresh_rounded,
                            label: 'Restart',
                            color: const Color(0xFF334155),
                            onTap: () => _loadLevel(_level.number),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BottomActionButton(
                            icon: Icons.undo_rounded,
                            label: 'Undo',
                            color: const Color(0xFF1E3A8A),
                            enabled: _undoStack.isNotEmpty && !_levelFinished,
                            onTap: _undo,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BottomActionButton(
                            icon: Icons.lightbulb_rounded,
                            label: 'Hint',
                            color: const Color(0xFF7C3AED),
                            onTap: _useHint,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BottomActionButton(
                            icon: Icons.ac_unit_rounded,
                            label: '+20s ($_freezeCostCoins)',
                            color: const Color(0xFF0E7490),
                            onTap: _useTimeFreeze,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (_levelFinished)
                _ResultOverlay(
                  won: true,
                  levelNumber: _level.number,
                  stars: _starsEarned(),
                  rewardCoins: 30 + _starsEarned() * 15,
                  onPrimary: () => _loadLevel(_level.number + 1),
                  onSecondary: () => _loadLevel(_level.number),
                ),

              if (_levelFailed && !_levelFinished)
                _ResultOverlay(
                  won: false,
                  levelNumber: _level.number,
                  stars: 0,
                  rewardCoins: _freezeCostCoins,
                  canAffordRevive: _coins >= _freezeCostCoins,
                  onPrimary: _coins >= _freezeCostCoins
                      ? _useTimeFreeze
                      : () => _loadLevel(_level.number),
                  onSecondary: () => _loadLevel(_level.number),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExitAnimationPiece {
  final BlockPiece piece;
  final EdgeSide side;
  final bool peeledOnly;
  double progress = 0.0;

  _ExitAnimationPiece({
    required this.piece,
    required this.side,
    required this.peeledOnly,
  });
}

class _BurstParticle {
  double x;
  double y;
  double vx;
  double vy;
  final double radius;
  final Color color;
  double life = 1.0;

  _BurstParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.color,
  });
}

class _JamBoardPainter extends CustomPainter {
  final JamBoardState board;
  final double cellSize;
  final double rimSize;
  final String? draggingId;
  final double fracRow;
  final double fracCol;
  final EdgeSide? hoverGateSide;
  final JamHintMove? activeHint;
  final double pulseValue;
  final List<_ExitAnimationPiece> exitingPieces;
  final List<_BurstParticle> particles;

  _JamBoardPainter({
    required this.board,
    required this.cellSize,
    required this.rimSize,
    required this.draggingId,
    required this.fracRow,
    required this.fracCol,
    required this.hoverGateSide,
    required this.activeHint,
    required this.pulseValue,
    required this.exitingPieces,
    required this.particles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final outerRect = Offset.zero & size;
    final gridRect = Rect.fromLTWH(
      rimSize,
      rimSize,
      board.cols * cellSize,
      board.rows * cellSize,
    );

    // Outer molded 3D board drop shadow & frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        outerRect.shift(const Offset(0, 6)),
        Radius.circular(rimSize * 0.9),
      ),
      Paint()..color = const Color(0xFF1A2036).withAlpha(110),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(outerRect, Radius.circular(rimSize * 0.9)),
      Paint()..color = const Color(0xFF353E5C),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        outerRect.deflate(1.5),
        Radius.circular(rimSize * 0.85),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFF566289),
    );

    // Inner cool light-slate recessed grid well
    canvas.drawRRect(
      RRect.fromRectAndRadius(gridRect, const Radius.circular(10)),
      Paint()..color = const Color(0xFFC8D3EA),
    );

    // Individual recessed grid slots + 3D hollow frame obstacles
    for (var r = 0; r < board.rows; r++) {
      for (var c = 0; c < board.cols; c++) {
        final cellRect = Rect.fromLTWH(
          rimSize + c * cellSize + 1.5,
          rimSize + r * cellSize + 1.5,
          cellSize - 3,
          cellSize - 3,
        );
        final isObstacle = board.fixedObstacles.contains(math.Point<int>(r, c));
        if (isObstacle) {
          // Molded 3D dark square frame with hollow center pit
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              cellRect.shift(const Offset(0, 3)),
              const Radius.circular(8),
            ),
            Paint()..color = const Color(0xFF1B2136),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(cellRect, const Radius.circular(8)),
            Paint()..color = const Color(0xFF3B4566),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              cellRect.deflate(1.5),
              const Radius.circular(7),
            ),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = const Color(0xFF5C6891),
          );
          final pitRect = cellRect.deflate(cellSize * 0.24);
          canvas.drawRRect(
            RRect.fromRectAndRadius(pitRect, const Radius.circular(5)),
            Paint()..color = const Color(0xFF212840),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              pitRect.deflate(3.5),
              const Radius.circular(3.5),
            ),
            Paint()..color = const Color(0xFFD5DFF4),
          );
        } else {
          canvas.drawRRect(
            RRect.fromRectAndRadius(cellRect, const Radius.circular(6)),
            Paint()..color = const Color(0xFFD9E2F5),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(cellRect, const Radius.circular(6)),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = const Color(0xFFB7C4DF),
          );
        }
      }
    }

    // Colored perimeter exit gates
    for (final gate in board.gates) {
      _paintGate(canvas, gate, size);
    }

    // Exiting block animations (drawn inside board clip)
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        outerRect.deflate(2),
        Radius.circular(rimSize * 0.8),
      ),
    );
    for (final exiting in exitingPieces) {
      final t = Curves.easeInCubic.transform(exiting.progress);
      final slideDist = exiting.peeledOnly ? 0.35 : 1.75;
      final dr = exiting.side.dRow * t * slideDist;
      final dc = exiting.side.dCol * t * slideDist;
      canvas.saveLayer(
        outerRect,
        Paint()..color = Colors.white.withAlpha(((1.0 - t * 0.9) * 255).round()),
      );
      _paintBlock(canvas, exiting.piece, dr, dc, isHinted: false, isDragged: false);
      canvas.restore();
    }

    // Active blocks (draw dragged block last on top)
    BlockPiece? dragged;
    for (final piece in board.blocks) {
      if (piece.id == draggingId) {
        dragged = piece;
        continue;
      }
      final hinted = activeHint?.pieceId == piece.id;
      _paintBlock(canvas, piece, 0, 0, isHinted: hinted, isDragged: false);
    }
    if (dragged != null) {
      _paintBlock(
        canvas,
        dragged,
        fracRow,
        fracCol,
        isHinted: false,
        isDragged: true,
      );
    }

    // Hint destination target highlight
    if (activeHint != null) {
      final hint = activeHint!;
      final hintPiece = board.blockById(hint.pieceId);
      if (hintPiece != null) {
        final targetRect = Rect.fromLTWH(
          rimSize + (hint.targetCol + hintPiece.minOffsetCol) * cellSize + 4,
          rimSize + (hint.targetRow + hintPiece.minOffsetRow) * cellSize + 4,
          hintPiece.cellCols * cellSize - 8,
          hintPiece.cellRows * cellSize - 8,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(targetRect, const Radius.circular(10)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xFFFDE047)
                .withAlpha((120 + pulseValue * 135).round()),
        );
      }
    }

    // Burst particles
    for (final p in particles) {
      canvas.drawCircle(
        Offset(p.x, p.y),
        p.radius * p.life,
        Paint()..color = p.color.withAlpha((p.life * 255).clamp(0, 255).round()),
      );
    }
    canvas.restore();
  }

  void _paintGate(Canvas canvas, GateSpec gate, Size boardSize) {
    final isHovered = hoverGateSide == gate.side &&
        draggingId != null &&
        board.blockById(draggingId!)?.color == gate.color;
    final barThick = rimSize * 0.72;
    const pad = 3.0;
    final Rect gateRect = switch (gate.side) {
      EdgeSide.top => Rect.fromLTWH(
          rimSize + gate.start * cellSize + pad,
          (rimSize - barThick) * 0.5,
          gate.length * cellSize - pad * 2,
          barThick,
        ),
      EdgeSide.bottom => Rect.fromLTWH(
          rimSize + gate.start * cellSize + pad,
          boardSize.height - rimSize + (rimSize - barThick) * 0.5,
          gate.length * cellSize - pad * 2,
          barThick,
        ),
      EdgeSide.left => Rect.fromLTWH(
          (rimSize - barThick) * 0.5,
          rimSize + gate.start * cellSize + pad,
          barThick,
          gate.length * cellSize - pad * 2,
        ),
      EdgeSide.right => Rect.fromLTWH(
          boardSize.width - rimSize + (rimSize - barThick) * 0.5,
          rimSize + gate.start * cellSize + pad,
          barThick,
          gate.length * cellSize - pad * 2,
        ),
    };

    if (isHovered) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(gateRect.inflate(3), const Radius.circular(9)),
        Paint()
          ..color = gate.color.highlight.withAlpha(140)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(gateRect, const Radius.circular(7)),
      Paint()..color = gate.color.face,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(gateRect.deflate(1.5), const Radius.circular(6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = gate.color.highlight,
    );

    // Subtle exit chevrons along the gate
    final arrowPaint = Paint()
      ..color = Colors.white.withAlpha(isHovered ? 240 : 175)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final c = gateRect.center;
    const s = 4.0;
    final path = Path();
    switch (gate.side) {
      case EdgeSide.top:
        path
          ..moveTo(c.dx - s, c.dy + s * 0.5)
          ..lineTo(c.dx, c.dy - s * 0.6)
          ..lineTo(c.dx + s, c.dy + s * 0.5);
      case EdgeSide.bottom:
        path
          ..moveTo(c.dx - s, c.dy - s * 0.5)
          ..lineTo(c.dx, c.dy + s * 0.6)
          ..lineTo(c.dx + s, c.dy - s * 0.5);
      case EdgeSide.left:
        path
          ..moveTo(c.dx + s * 0.5, c.dy - s)
          ..lineTo(c.dx - s * 0.6, c.dy)
          ..lineTo(c.dx + s * 0.5, c.dy + s);
      case EdgeSide.right:
        path
          ..moveTo(c.dx - s * 0.5, c.dy - s)
          ..lineTo(c.dx + s * 0.6, c.dy)
          ..lineTo(c.dx - s * 0.5, c.dy + s);
    }
    canvas.drawPath(path, arrowPaint);
  }

  void _paintBlock(
    Canvas canvas,
    BlockPiece piece,
    double dRow,
    double dCol, {
    required bool isHinted,
    required bool isDragged,
  }) {
    const inset = 2.2;
    final cellSet = piece.cells.toSet();
    final radius = math.min(10.0, cellSize * 0.16);

    // Build seamless union path across all cells of the polyomino
    var unionPath = Path();
    var bevelPath = Path();
    var shadowPath = Path();
    for (final offset in piece.cells) {
      final r = piece.row + offset.x + dRow;
      final c = piece.col + offset.y + dCol;
      final left = rimSize + c * cellSize + inset;
      final top = rimSize + r * cellSize + inset;

      final hasUp = cellSet.contains(math.Point<int>(offset.x - 1, offset.y));
      final hasDown = cellSet.contains(math.Point<int>(offset.x + 1, offset.y));
      final hasLeft = cellSet.contains(math.Point<int>(offset.x, offset.y - 1));
      final hasRight =
          cellSet.contains(math.Point<int>(offset.x, offset.y + 1));

      final cellRect = Rect.fromLTRB(
        hasLeft ? left - inset : left,
        hasUp ? top - inset : top,
        hasRight ? left + cellSize : left + cellSize - inset * 2,
        hasDown ? top + cellSize : top + cellSize - inset * 2,
      );

      final rrect = RRect.fromRectAndCorners(
        cellRect,
        topLeft: (!hasUp && !hasLeft) ? Radius.circular(radius) : Radius.zero,
        topRight: (!hasUp && !hasRight) ? Radius.circular(radius) : Radius.zero,
        bottomLeft:
            (!hasDown && !hasLeft) ? Radius.circular(radius) : Radius.zero,
        bottomRight:
            (!hasDown && !hasRight) ? Radius.circular(radius) : Radius.zero,
      );
      final p = Path()..addRRect(rrect);
      unionPath = Path.combine(PathOperation.union, unionPath, p);

      final bp = Path()..addRRect(rrect.shift(const Offset(0, 4.5)));
      bevelPath = Path.combine(PathOperation.union, bevelPath, bp);

      final sp = Path()..addRRect(rrect.shift(const Offset(0, 6.5)));
      shadowPath = Path.combine(PathOperation.union, shadowPath, sp);
    }

    // Contact shadow + 3D extruded plastic base
    canvas.drawPath(shadowPath, Paint()..color = Colors.black.withAlpha(65));
    canvas.drawPath(bevelPath, Paint()..color = piece.color.shadow);
    // Main plastic block face
    canvas.drawPath(unionPath, Paint()..color = piece.color.face);
    // Crisp top bevel highlight
    canvas.drawPath(
      unionPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isDragged ? 3.0 : 1.8
        ..color = isDragged ? Colors.white : piece.color.highlight,
    );

    // Molded circular LEGO studs inside every cell of the block
    final studCount = cellSize >= 56 ? 4 : 3;
    final innerPad = cellSize * 0.14;
    final usableSpan = cellSize - inset * 2 - innerPad * 2;
    final step = usableSpan / studCount;
    final studRadius = step * 0.34;
    final studDropPaint = Paint()..color = piece.color.shadow;
    final studFacePaint = Paint()..color = piece.color.face;
    final studRimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, studRadius * 0.28)
      ..color = piece.color.highlight.withAlpha(155);

    for (final offset in piece.cells) {
      final cellLeft = rimSize + (piece.col + offset.y + dCol) * cellSize + inset;
      final cellTop = rimSize + (piece.row + offset.x + dRow) * cellSize + inset;
      for (var sr = 0; sr < studCount; sr++) {
        for (var sc = 0; sc < studCount; sc++) {
          final cx = cellLeft + innerPad + (sc + 0.5) * step;
          final cy = cellTop + innerPad + (sr + 0.5) * step;
          final center = Offset(cx, cy);
          canvas.drawCircle(
            center.translate(0, studRadius * 0.28),
            studRadius,
            studDropPaint,
          );
          canvas.drawCircle(center, studRadius, studFacePaint);
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: studRadius * 0.86),
            math.pi * 1.1,
            math.pi * 0.8,
            false,
            studRimPaint,
          );
        }
      }
    }

    if (isHinted) {
      canvas.drawPath(
        unionPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..color = const Color(0xFFFDE047)
              .withAlpha((150 + pulseValue * 105).round()),
      );
    }

    // Pick center of first occupied cell or bounding center inside shape
    final anchorCell = piece.cells.first;
    final badgeCenter = Offset(
      rimSize + (piece.col + anchorCell.y + dCol + 0.5) * cellSize,
      rimSize + (piece.row + anchorCell.x + dRow + 0.5) * cellSize,
    );

    // Directional lock arrows on a crisp centered badge
    if (piece.axisLock != AxisLock.none) {
      final midC =
          rimSize + (piece.minCol + piece.cellCols * 0.5 + dCol) * cellSize;
      final midR =
          rimSize + (piece.minRow + piece.cellRows * 0.5 + dRow) * cellSize;
      final pillW = piece.axisLock == AxisLock.horizontal
          ? cellSize * 0.7
          : cellSize * 0.42;
      final pillH = piece.axisLock == AxisLock.horizontal
          ? cellSize * 0.38
          : cellSize * 0.7;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(midC, midR), width: pillW, height: pillH),
          const Radius.circular(99),
        ),
        Paint()..color = Colors.black.withAlpha(90),
      );

      final arrowPaint = Paint()
        ..color = Colors.white.withAlpha(240)
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final span = cellSize * 0.24;
      if (piece.axisLock == AxisLock.horizontal) {
        canvas.drawLine(
          Offset(midC - span, midR),
          Offset(midC + span, midR),
          arrowPaint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(midC - span + 5, midR - 5)
            ..lineTo(midC - span, midR)
            ..lineTo(midC - span + 5, midR + 5)
            ..moveTo(midC + span - 5, midR - 5)
            ..lineTo(midC + span, midR)
            ..lineTo(midC + span - 5, midR + 5),
          arrowPaint,
        );
      } else {
        canvas.drawLine(
          Offset(midC, midR - span),
          Offset(midC, midR + span),
          arrowPaint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(midC - 5, midR - span + 5)
            ..lineTo(midC, midR - span)
            ..lineTo(midC + 5, midR - span + 5)
            ..moveTo(midC - 5, midR + span - 5)
            ..lineTo(midC, midR + span)
            ..lineTo(midC + 5, midR + span - 5),
          arrowPaint,
        );
      }
    }

    // Inner color core plate for layered peel blocks
    if (piece.innerColor != null) {
      final inner = piece.innerColor!;
      final r = math.min(13.0, cellSize * 0.24);
      final coreRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: badgeCenter, width: r * 2, height: r * 2),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        coreRect.shift(const Offset(0, 2)),
        Paint()..color = inner.shadow,
      );
      canvas.drawRRect(coreRect, Paint()..color = inner.face);
      canvas.drawRRect(
        coreRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white,
      );
    }

    // Frozen ice shell overlay + count badge
    if (piece.isFrozen) {
      canvas.drawPath(
        unionPath,
        Paint()..color = const Color(0xFFBAE6FD).withAlpha(145),
      );
      canvas.drawPath(
        unionPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = const Color(0xFFE0F2FE),
      );
      canvas.drawCircle(
        badgeCenter,
        cellSize * 0.24,
        Paint()..color = const Color(0xFF0C4A6E).withAlpha(230),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '${piece.freezeRemaining}',
          style: TextStyle(
            fontSize: math.max(12, cellSize * 0.26),
            fontWeight: FontWeight.w900,
            color: const Color(0xFFE0F2FE),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        badgeCenter - Offset(tp.width / 2, tp.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _JamBoardPainter oldDelegate) => true;
}

class _HudPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HudPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF273452),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: label.isEmpty ? 9 : 11,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF1E293B), width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: Colors.white),
              if (label.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool enabled;

  const _BottomActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20, color: Colors.white),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  final bool won;
  final int levelNumber;
  final int stars;
  final int rewardCoins;
  final bool canAffordRevive;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;

  const _ResultOverlay({
    required this.won,
    required this.levelNumber,
    required this.stars,
    required this.rewardCoins,
    this.canAffordRevive = false,
    required this.onPrimary,
    required this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withAlpha(175),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.85, end: 1.0),
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) => Transform.scale(
            scale: scale,
            child: child,
          ),
          child: Container(
            width: math.min(340, MediaQuery.sizeOf(context).width - 40),
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            decoration: BoxDecoration(
              color: const Color(0xFF151E3F),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: won ? const Color(0xFFFACC15) : const Color(0xFFF87171),
                width: 2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  won ? Icons.emoji_events_rounded : Icons.timer_off_rounded,
                  size: 52,
                  color:
                      won ? const Color(0xFFFACC15) : const Color(0xFFF87171),
                ),
                const SizedBox(height: 10),
                Text(
                  won ? 'Level $levelNumber Cleared!' : "Time's Up!",
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                if (won) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      3,
                      (i) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          Icons.star_rounded,
                          size: 34,
                          color: i < stars
                              ? const Color(0xFFFACC15)
                              : Colors.white24,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '+$rewardCoins Coins Earned',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF6EE7B7),
                    ),
                  ),
                ] else
                  Text(
                    canAffordRevive
                        ? 'Add +20 seconds for $rewardCoins coins or retry this level.'
                        : 'Try clearing outer blocks first to open paths faster!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFCBD5E1),
                    ),
                  ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: won
                          ? const Color(0xFF10B981)
                          : const Color(0xFF3B82F6),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: onPrimary,
                    child: Text(
                      won
                          ? 'Next Level'
                          : (canAffordRevive
                              ? '+20s Revive ($rewardCoins)'
                              : 'Try Again'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onSecondary,
                  child: Text(
                    won ? 'Replay Level' : 'Restart Level',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
