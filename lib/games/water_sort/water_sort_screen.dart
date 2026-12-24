import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'levels.dart';
import 'models.dart';
import 'solver.dart';
import 'storage.dart';

class WaterSortScreen extends StatefulWidget {
  const WaterSortScreen({super.key, this.initialLevelNumber});

  final int? initialLevelNumber;

  @override
  State<WaterSortScreen> createState() => _WaterSortScreenState();
}

class _WaterSortScreenState extends State<WaterSortScreen>
    with TickerProviderStateMixin {
  static const int _extraTubeCost = 40;
  static const int _maxExtraTubes = 2;

  late WaterSortLevel _level;
  late WaterSortBoard _board;
  final List<WaterSortBoard> _undoStack = [];
  final Map<int, GlobalKey> _tubeKeys = {};
  final GlobalKey _stageKey = GlobalKey();

  late final AnimationController _pourCtrl;
  late final AnimationController _pulseCtrl;

  int? _selectedIndex;
  int _moves = 0;
  int _extraTubesAdded = 0;
  int _coins = 200;
  bool _soundOn = true;
  bool _won = false;
  bool _completing = false;
  bool _stuckNoMoves = false;

  // Active pour animation state
  int? _pouringFrom;
  int? _pouringTo;
  LiquidColor? _pouringColor;
  Offset? _pourStartPos;
  Offset? _pourEndPos;
  Timer? _winDelayTimer;

  WaterSortHint? _activeHint;
  String? _statusMessage;
  Timer? _statusTimer;

  @override
  void initState() {
    super.initState();
    _pourCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _coins = WaterSortStore.coins;
    _soundOn = WaterSortStore.soundEnabled;
    _loadLevel(widget.initialLevelNumber ?? WaterSortStore.currentLevel);
  }

  @override
  void dispose() {
    _winDelayTimer?.cancel();
    _statusTimer?.cancel();
    _pourCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _loadLevel(int number) {
    _winDelayTimer?.cancel();
    _pourCtrl.stop();
    final level = WaterSortLevels.forNumber(number);
    unawaited(WaterSortStore.setCurrentLevel(level.number));
    _tubeKeys.clear();
    for (var i = 0; i < level.initialBoard.tubes.length; i++) {
      _tubeKeys[i] = GlobalKey();
    }
    setState(() {
      _level = level;
      _board = level.initialBoard;
      _undoStack.clear();
      _selectedIndex = null;
      _moves = 0;
      _extraTubesAdded = 0;
      _won = false;
      _completing = false;
      _stuckNoMoves = false;
      _pouringFrom = null;
      _pouringTo = null;
      _pouringColor = null;
      _activeHint = null;
      _statusMessage =
          level.isMystery ? 'Mystery Mode: Reveal hidden "?" layers!' : null;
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

  void _showStatus(String msg) {
    _statusTimer?.cancel();
    setState(() => _statusMessage = msg);
    _statusTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _statusMessage = null);
    });
  }

  Future<void> _onTapTube(int index) async {
    if (_won || _completing || _pourCtrl.isAnimating) return;

    final selected = _selectedIndex;
    if (selected == null) {
      if (_board.tubes[index].isEmpty) {
        _hapticLight();
        _showStatus('Pick a bottle with colored liquid first');
        return;
      }
      if (_board.tubes[index].isCompleted) {
        _hapticLight();
        _showStatus('Bottle is already sorted!');
        return;
      }
      _hapticLight();
      setState(() {
        _selectedIndex = index;
        _activeHint = null;
      });
      return;
    }

    if (selected == index) {
      _hapticLight();
      setState(() => _selectedIndex = null);
      return;
    }

    if (!_board.canPour(selected, index)) {
      final reason = _board.invalidPourReason(selected, index);
      _hapticLight();
      if (reason != null) _showStatus(reason);
      // Smooth UX: if the tapped bottle itself is non-empty and not completed,
      // switch selection cleanly; otherwise deselect.
      setState(() {
        _selectedIndex = (!_board.tubes[index].isEmpty &&
                !_board.tubes[index].isCompleted)
            ? index
            : null;
      });
      return;
    }

    await _animateAndPour(selected, index);
  }

  Offset? _tubeTopCenter(int index) {
    final stageBox =
        _stageKey.currentContext?.findRenderObject() as RenderBox?;
    final tubeBox =
        _tubeKeys[index]?.currentContext?.findRenderObject() as RenderBox?;
    if (stageBox == null || tubeBox == null) return null;
    final topGlobal = tubeBox.localToGlobal(
      Offset(tubeBox.size.width * 0.5, 10),
    );
    return stageBox.globalToLocal(topGlobal);
  }

  Future<void> _animateAndPour(int from, int to) async {
    final srcColor = _board.tubes[from].topColor;
    final startPos = _tubeTopCenter(from);
    final endPos = _tubeTopCenter(to);

    setState(() {
      _selectedIndex = null;
      _activeHint = null;
      _pouringFrom = from;
      _pouringTo = to;
      _pouringColor = srcColor;
      _pourStartPos = startPos;
      _pourEndPos = endPos;
    });

    await _pourCtrl.forward(from: 0.0);
    if (!mounted) return;

    final (nextBoard, units) = _board.pour(from, to);
    if (units > 0) {
      _undoStack.add(_board);
      _hapticMedium();
      setState(() {
        _board = nextBoard;
        _moves++;
        _pouringFrom = null;
        _pouringTo = null;
        _pouringColor = null;
      });

      if (nextBoard.isSolved) {
        _completing = true;
        _winDelayTimer?.cancel();
        _winDelayTimer = Timer(
          const Duration(milliseconds: 350),
          () {
            if (mounted) unawaited(_completeLevel());
          },
        );
      } else if (!nextBoard.hasAnyLegalMove) {
        setState(() => _stuckNoMoves = true);
        _showStatus('No more pours left! Undo, add a tube, or Restart.');
      }
    } else {
      setState(() {
        _pouringFrom = null;
        _pouringTo = null;
        _pouringColor = null;
      });
    }
  }

  Future<void> _completeLevel() async {
    _hapticHeavy();
    const reward = 35;
    final nextCoins = _coins + reward;
    await WaterSortStore.setUnlockedLevel(_level.number + 1);
    await WaterSortStore.setCoins(nextCoins);
    if (!mounted) return;
    setState(() {
      _won = true;
      _coins = nextCoins;
    });
  }

  void _undo() {
    if (_undoStack.isEmpty || _won || _completing || _pourCtrl.isAnimating) {
      return;
    }
    _hapticLight();
    setState(() {
      _board = _undoStack.removeLast();
      _selectedIndex = null;
      _activeHint = null;
      _stuckNoMoves = false;
    });
  }

  void _useHint() {
    if (_won || _completing || _pourCtrl.isAnimating) return;
    final hint = WaterSortSolver.findHint(_board);
    if (hint == null) {
      _showStatus('No solution path from here — try Undo or +1 Tube!');
      return;
    }
    _hapticLight();
    setState(() {
      _activeHint = hint;
      _selectedIndex = hint.from;
    });
    final colorName = _board.tubes[hint.from].topColor?.label ?? 'Liquid';
    _showStatus(
      'Pour $colorName from bottle ${hint.from + 1} to ${hint.to + 1}',
    );
  }

  Future<void> _addExtraTube() async {
    if (_won || _completing || _pourCtrl.isAnimating) return;
    if (_extraTubesAdded >= _maxExtraTubes) {
      _showStatus('Maximum $_maxExtraTubes extra bottles added this level');
      return;
    }
    if (_coins < _extraTubeCost) {
      _showStatus('Need $_extraTubeCost coins for +1 Extra Bottle');
      return;
    }
    _hapticMedium();
    final nextCoins = _coins - _extraTubeCost;
    await WaterSortStore.setCoins(nextCoins);
    if (!mounted) return;
    final nextIdx = _board.tubes.length;
    _tubeKeys[nextIdx] = GlobalKey();
    setState(() {
      _coins = nextCoins;
      _extraTubesAdded++;
      _board = _board.withExtraTube();
      _activeHint = null;
      _stuckNoMoves = false;
    });
    _showStatus('Added an empty bottle!');
  }

  void _openLevelPicker() {
    final unlocked = WaterSortStore.unlockedLevel;
    final total = math.max(16, unlocked + 4);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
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
                      Icons.science_rounded,
                      color: Color(0xFF2563EB),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Select Water Sort Level',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A1E3B),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF6B7490),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    itemCount: total,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemBuilder: (_, idx) {
                      final lvl = idx + 1;
                      final isUnlocked = lvl <= unlocked;
                      final isSelected = lvl == _level.number;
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
                                    ? const Color(0xFFEFF6FF)
                                    : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF1D4ED8)
                                  : isUnlocked
                                      ? const Color(0xFFBFDBFE)
                                      : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Center(
                            child: isUnlocked
                                ? Text(
                                    '$lvl',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF1E293B),
                                    ),
                                  )
                                : const Icon(
                                    Icons.lock_rounded,
                                    size: 18,
                                    color: Color(0xFF94A3B8),
                                  ),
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
    final tubes = _board.tubes;
    return Scaffold(
      backgroundColor: const Color(0xFFF1F6FF),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF5F8FF),
              Color(0xFFE8F0FE),
              Color(0xFFDCE7FC),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  // Top HUD Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                    child: LayoutBuilder(
                      builder: (context, barConstraints) {
                        final compact = barConstraints.maxWidth < 380;
                        final gap = compact ? 6.0 : 8.0;
                        return Row(
                          children: [
                            _TopPillButton(
                              icon: Icons.arrow_back_rounded,
                              label: compact ? '' : 'Hub',
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            SizedBox(width: gap),
                            Expanded(
                              child: GestureDetector(
                                onTap: _openLevelPicker,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 8 : 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF38BDF8),
                                        Color(0xFF2563EB),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: const Color(0xFF1A1E3B),
                                      width: 1.7,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0xFF1A1E3B),
                                        offset: Offset(1.5, 2.2),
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
                                horizontal: compact ? 8 : 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFF1A1E3B),
                                  width: 1.6,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0xFF1A1E3B),
                                    offset: Offset(1.5, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                'Moves $_moves',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF1A1E3B),
                                ),
                              ),
                            ),
                            SizedBox(width: gap),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 8 : 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFF1A1E3B),
                                  width: 1.6,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0xFF1A1E3B),
                                    offset: Offset(1.5, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.monetization_on_rounded,
                                    size: 16,
                                    color: Color(0xFFF59E0B),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$_coins',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF1E293B),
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

                  // Title & Status Banner
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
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
                                  color: Color(0xFF1A1E3B),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              onPressed: () async {
                                final next = !_soundOn;
                                await WaterSortStore.setSoundEnabled(next);
                                if (mounted) setState(() => _soundOn = next);
                              },
                              icon: Icon(
                                _soundOn
                                    ? Icons.vibration_rounded
                                    : Icons.do_not_disturb_on_outlined,
                                size: 18,
                                color: const Color(0xFF64748B),
                              ),
                              tooltip: 'Toggle Haptics',
                            ),
                          ],
                        ),
                        Text(
                          _statusMessage ??
                              'Tap a bottle to pick, tap another to pour matching colors',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _statusMessage != null
                                ? const Color(0xFF2563EB)
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Main Test Tubes Stage
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, stageConstraints) {
                        final count = tubes.length;
                        final twoRows = count > 4;
                        final topRowCount = twoRows ? (count / 2).ceil() : count;
                        final maxPerRow = twoRows
                            ? math.max(topRowCount, count - topRowCount)
                            : count;

                        final availW = stageConstraints.maxWidth - 24;
                        final availH = stageConstraints.maxHeight - 24;
                        final rowCount = twoRows ? 2 : 1;

                        final spacing = maxPerRow >= 6 ? 8.0 : 12.0;
                        final maxTubeW =
                            ((availW - spacing * (maxPerRow - 1)) / maxPerRow)
                                .clamp(40.0, 74.0);
                        final maxTubeH =
                            ((availH - (twoRows ? 24.0 : 0.0)) / rowCount)
                                .clamp(108.0, 210.0);
                        final tubeW = math.min(maxTubeW, maxTubeH * 0.42);
                        final tubeH = math.min(maxTubeH, tubeW * 2.55);

                        final firstRow = List<int>.generate(
                          topRowCount,
                          (i) => i,
                        );
                        final secondRow = twoRows
                            ? List<int>.generate(
                                count - topRowCount,
                                (i) => topRowCount + i,
                              )
                            : const <int>[];

                        return Stack(
                          key: _stageKey,
                          children: [
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _buildTubeRow(
                                      firstRow,
                                      tubeW,
                                      tubeH,
                                      spacing,
                                    ),
                                    if (secondRow.isNotEmpty) ...[
                                      SizedBox(
                                        height: stageConstraints.maxHeight < 360
                                            ? 12
                                            : 22,
                                      ),
                                      _buildTubeRow(
                                        secondRow,
                                        tubeW,
                                        tubeH,
                                        spacing,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            if (_pouringFrom != null &&
                                _pouringTo != null &&
                                _pouringColor != null &&
                                _pourStartPos != null &&
                                _pourEndPos != null)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: AnimatedBuilder(
                                    animation: _pourCtrl,
                                    builder: (context, _) {
                                      return CustomPaint(
                                        painter: _PourStreamPainter(
                                          start: _pourStartPos!,
                                          end: _pourEndPos!,
                                          color: _pouringColor!.body,
                                          progress: _pourCtrl.value,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),

                  // Bottom Booster Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: _BoosterButton(
                            icon: Icons.refresh_rounded,
                            label: 'Restart',
                            color: const Color(0xFF475569),
                            onTap: () => _loadLevel(_level.number),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BoosterButton(
                            icon: Icons.undo_rounded,
                            label: 'Undo',
                            color: const Color(0xFF2563EB),
                            enabled: _undoStack.isNotEmpty && !_won,
                            onTap: _undo,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BoosterButton(
                            icon: Icons.lightbulb_rounded,
                            label: 'Hint',
                            color: const Color(0xFF7C3AED),
                            onTap: _useHint,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BoosterButton(
                            icon: Icons.add_box_rounded,
                            label: _extraTubesAdded >= _maxExtraTubes
                                ? 'Max Tubes'
                                : '+1 Tube ($_extraTubeCost)',
                            color: const Color(0xFF059669),
                            enabled: _extraTubesAdded < _maxExtraTubes && !_won,
                            onTap: _addExtraTube,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (_won)
                _WinOverlay(
                  levelNumber: _level.number,
                  moves: _moves,
                  rewardCoins: 35,
                  onNext: () => _loadLevel(_level.number + 1),
                  onReplay: () => _loadLevel(_level.number),
                  onLevels: _openLevelPicker,
                  onHome: () => Navigator.of(context).pop(),
                ),

              if (_stuckNoMoves && !_won)
                _StuckNoMovesOverlay(
                  canUndo: _undoStack.isNotEmpty,
                  canAddTube: _extraTubesAdded < _maxExtraTubes,
                  extraTubeCost: _extraTubeCost,
                  onUndo: _undo,
                  onAddTube: _addExtraTube,
                  onReplay: () => _loadLevel(_level.number),
                  onLevels: _openLevelPicker,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTubeRow(
    List<int> indices,
    double tubeW,
    double tubeH,
    double spacing,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < indices.length; i++) ...[
          if (i > 0) SizedBox(width: spacing),
          _buildSingleTube(indices[i], tubeW, tubeH),
        ],
      ],
    );
  }

  Widget _buildSingleTube(int idx, double tubeW, double tubeH) {
    final tube = _board.tubes[idx];
    final selected = _selectedIndex == idx;
    final hinted = _activeHint?.from == idx || _activeHint?.to == idx;
    final pouringSrc = _pouringFrom == idx;
    final lift = (selected || pouringSrc) ? -14.0 : 0.0;
    final tilt = pouringSrc && _pouringTo != null
        ? (_pouringTo! > idx ? 0.16 : -0.16)
        : 0.0;

    return GestureDetector(
      key: _tubeKeys[idx],
      onTap: () => _onTapTube(idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        transform: Matrix4.translationValues(0, lift, 0)..rotateZ(tilt),
        width: tubeW,
        height: tubeH,
        child: AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (context, _) {
            return CustomPaint(
              painter: _GlassTubePainter(
                tube: tube,
                selected: selected,
                hinted: hinted,
                pulseValue: _pulseCtrl.value,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GlassTubePainter extends CustomPainter {
  final TubeState tube;
  final bool selected;
  final bool hinted;
  final double pulseValue;

  _GlassTubePainter({
    required this.tube,
    required this.selected,
    required this.hinted,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final lipH = math.max(7.0, h * 0.055);
    final bodyTop = lipH + 2;
    final bodyRect = Rect.fromLTWH(w * 0.1, bodyTop, w * 0.8, h - bodyTop - 4);
    final bottomRadius = Radius.circular(bodyRect.width * 0.48);

    final tubeShape = RRect.fromRectAndCorners(
      bodyRect,
      topLeft: const Radius.circular(4),
      topRight: const Radius.circular(4),
      bottomLeft: bottomRadius,
      bottomRight: bottomRadius,
    );

    // Subtle soft drop shadow behind bottle
    canvas.drawRRect(
      tubeShape.shift(const Offset(0, 4)),
      Paint()..color = const Color(0xFF1E293B).withAlpha(selected ? 45 : 22),
    );

    // Translucent glass interior backdrop
    canvas.drawRRect(
      tubeShape,
      Paint()..color = Colors.white.withAlpha(180),
    );

    // Liquid layers clipped neatly inside bottle interior
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndCorners(
        bodyRect.deflate(2.5),
        topLeft: const Radius.circular(3),
        topRight: const Radius.circular(3),
        bottomLeft: bottomRadius,
        bottomRight: bottomRadius,
      ),
    );

    final innerTop = bodyRect.top + 8;
    final innerH = bodyRect.bottom - innerTop - 3;
    final unitH = innerH / tube.capacity;

    for (var i = 0; i < tube.colors.length; i++) {
      final yBottom = bodyRect.bottom - 3 - i * unitH;
      final yTop = yBottom - unitH;
      final bandRect = Rect.fromLTRB(
        bodyRect.left,
        yTop - 0.5,
        bodyRect.right,
        yBottom + 0.5,
      );

      if (tube.isHiddenAt(i)) {
        canvas.drawRect(
          bandRect,
          Paint()..color = const Color(0xFF475569),
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '?',
            style: TextStyle(
              fontSize: math.max(11, unitH * 0.55),
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, bandRect.center - Offset(tp.width / 2, tp.height / 2));
      } else {
        final col = tube.colors[i];
        canvas.drawRect(
          bandRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [col.body, col.deep],
            ).createShader(bandRect),
        );

        // Top meniscus shine on the uppermost liquid layer
        if (i == tube.colors.length - 1) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(bodyRect.center.dx, yTop + 1.5),
              width: bodyRect.width * 0.88,
              height: math.max(5.0, unitH * 0.22),
            ),
            Paint()..color = col.meniscus,
          );
        }
      }
    }
    canvas.restore();

    // Vertical glossy glass highlight reflection
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          bodyRect.left + bodyRect.width * 0.14,
          bodyRect.top + 8,
          math.max(3.0, bodyRect.width * 0.12),
          bodyRect.height * 0.72,
        ),
        const Radius.circular(99),
      ),
      Paint()..color = Colors.white.withAlpha(125),
    );

    // Glass tube outline
    final outlineColor = selected
        ? const Color(0xFF2563EB)
        : hinted
            ? const Color(0xFFF59E0B).withAlpha((150 + pulseValue * 105).round())
            : tube.isCompleted
                ? const Color(0xFF10B981)
                : const Color(0xFF94A3B8);
    canvas.drawRRect(
      tubeShape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (selected || hinted) ? 3.0 : 2.0
        ..color = outlineColor,
    );

    // Flared top glass lip
    final lipRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.04, 2, w * 0.92, lipH),
      const Radius.circular(99),
    );
    canvas.drawRRect(lipRect, Paint()..color = Colors.white.withAlpha(235));
    canvas.drawRRect(
      lipRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = outlineColor,
    );

    // Completed cork / golden check badge
    if (tube.isCompleted) {
      final badgeCenter = Offset(w * 0.5, bodyRect.top + 12);
      canvas.drawCircle(
        badgeCenter,
        math.min(11.0, w * 0.2),
        Paint()..color = const Color(0xFF10B981),
      );
      final tp = TextPainter(
        text: const TextSpan(
          text: '✓',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, badgeCenter - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _GlassTubePainter oldDelegate) => true;
}

class _PourStreamPainter extends CustomPainter {
  final Offset start;
  final Offset end;
  final Color color;
  final double progress;

  _PourStreamPainter({
    required this.start,
    required this.end,
    required this.color,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final control = Offset(
      (start.dx + end.dx) * 0.5,
      math.min(start.dy, end.dy) - 34,
    );
    final tEnd = progress.clamp(0.0, 1.0);
    final path = Path()..moveTo(start.dx, start.dy);
    const steps = 16;
    for (var i = 1; i <= steps; i++) {
      final t = (i / steps) * tEnd;
      final omt = 1 - t;
      final x = omt * omt * start.dx +
          2 * omt * t * control.dx +
          t * t * end.dx;
      final y = omt * omt * start.dy +
          2 * omt * t * control.dy +
          t * t * end.dy;
      path.lineTo(x, y);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 8.0 * (1 - (progress - 0.8).clamp(0.0, 0.2) * 3)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PourStreamPainter oldDelegate) => true;
}

class _TopPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _TopPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: label.isEmpty ? 9 : 11,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF1A1E3B), width: 1.6),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF1A1E3B),
              offset: Offset(1.5, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: const Color(0xFF1A1E3B)),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1E3B),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BoosterButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool enabled;

  const _BoosterButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.enabled = true,
  });

  @override
  State<_BoosterButton> createState() => _BoosterButtonState();
}

class _BoosterButtonState extends State<_BoosterButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: widget.enabled ? 1.0 : 0.45,
      child: GestureDetector(
        onTapDown: widget.enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: widget.enabled
            ? (_) {
                setState(() => _pressed = false);
                widget.onTap();
              }
            : null,
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.93 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            transform: Matrix4.translationValues(
              _pressed ? 1.5 : 0.0,
              _pressed ? 2.0 : 0.0,
              0.0,
            ),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF1A1E3B), width: 1.7),
              boxShadow: widget.enabled && !_pressed
                  ? const [
                      BoxShadow(
                        color: Color(0xFF1A1E3B),
                        offset: Offset(2, 3),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icon, size: 20, color: Colors.white),
                const SizedBox(height: 3),
                Text(
                  widget.label,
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

class _WinOverlay extends StatelessWidget {
  final int levelNumber;
  final int moves;
  final int rewardCoins;
  final VoidCallback onNext;
  final VoidCallback onReplay;
  final VoidCallback onLevels;
  final VoidCallback onHome;

  const _WinOverlay({
    required this.levelNumber,
    required this.moves,
    required this.rewardCoins,
    required this.onNext,
    required this.onReplay,
    required this.onLevels,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withAlpha(145),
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
            width: math.min(350, MediaQuery.sizeOf(context).width - 36),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF1A1E3B), width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF1A1E3B),
                  offset: Offset(3.5, 5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF1A1E3B),
                      width: 1.8,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF1A1E3B),
                        offset: Offset(2, 2.5),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.science_rounded,
                    size: 34,
                    color: Color(0xFF16A34A),
                  ),
                ),
                const SizedBox(height: 12),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 28),
                    SizedBox(width: 4),
                    Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 34),
                    SizedBox(width: 4),
                    Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 28),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Level $levelNumber Sorted!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1E3B),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: const Color(0xFF1A1E3B),
                      width: 1.4,
                    ),
                  ),
                  child: Text(
                    '$moves Moves • +$rewardCoins Coins',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _NeoModalButton(
                  icon: Icons.arrow_forward_rounded,
                  label: 'Next Level',
                  bg: const Color(0xFF2563EB),
                  fg: Colors.white,
                  onTap: onNext,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _NeoModalButton(
                        icon: Icons.refresh_rounded,
                        label: 'Replay',
                        bg: Colors.white,
                        fg: const Color(0xFF1A1E3B),
                        onTap: onReplay,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _NeoModalButton(
                        icon: Icons.grid_view_rounded,
                        label: 'Levels',
                        bg: const Color(0xFFE0E7FF),
                        fg: const Color(0xFF1A1E3B),
                        onTap: onLevels,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: onHome,
                  icon: const Icon(
                    Icons.home_rounded,
                    size: 17,
                    color: Color(0xFF64748B),
                  ),
                  label: const Text(
                    'Back to Hub',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w800,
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

class _StuckNoMovesOverlay extends StatelessWidget {
  final bool canUndo;
  final bool canAddTube;
  final int extraTubeCost;
  final VoidCallback onUndo;
  final VoidCallback onAddTube;
  final VoidCallback onReplay;
  final VoidCallback onLevels;

  const _StuckNoMovesOverlay({
    required this.canUndo,
    required this.canAddTube,
    required this.extraTubeCost,
    required this.onUndo,
    required this.onAddTube,
    required this.onReplay,
    required this.onLevels,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withAlpha(140),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.85, end: 1.0),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) => Transform.scale(
            scale: scale,
            child: child,
          ),
          child: Container(
            width: math.min(340, MediaQuery.sizeOf(context).width - 36),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF1A1E3B), width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF1A1E3B),
                  offset: Offset(3.5, 5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF1A1E3B),
                      width: 1.8,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF1A1E3B),
                        offset: Offset(2, 2.5),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    size: 32,
                    color: Color(0xFFD97706),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'No Pours Left!',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1E3B),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Undo your last move, add an extra bottle, or replay the level.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 18),
                if (canAddTube) ...[
                  _NeoModalButton(
                    icon: Icons.add_box_rounded,
                    label: '+1 Extra Bottle ($extraTubeCost)',
                    bg: const Color(0xFF059669),
                    fg: Colors.white,
                    onTap: onAddTube,
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    if (canUndo) ...[
                      Expanded(
                        child: _NeoModalButton(
                          icon: Icons.undo_rounded,
                          label: 'Undo',
                          bg: const Color(0xFF2563EB),
                          fg: Colors.white,
                          onTap: onUndo,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: _NeoModalButton(
                        icon: Icons.refresh_rounded,
                        label: 'Replay',
                        bg: Colors.white,
                        fg: const Color(0xFF1A1E3B),
                        onTap: onReplay,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _NeoModalButton(
                  icon: Icons.grid_view_rounded,
                  label: 'Levels',
                  bg: const Color(0xFFE0E7FF),
                  fg: const Color(0xFF1A1E3B),
                  onTap: onLevels,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NeoModalButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  const _NeoModalButton({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1A1E3B), width: 1.7),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF1A1E3B),
              offset: Offset(2, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
