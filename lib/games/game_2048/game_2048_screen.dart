import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:world_puzzle/service/audio_manager.dart';

import 'levels.dart';
import 'models.dart';
import 'storage.dart';

class Game2048Screen extends StatefulWidget {
  const Game2048Screen({super.key, this.initialLevelNumber});

  final int? initialLevelNumber;

  @override
  State<Game2048Screen> createState() => _Game2048ScreenState();
}

class _Game2048ScreenState extends State<Game2048Screen> {
  static const int _maxUndoHistory = 25;

  late Level2048Config _config;
  late Board2048State _board;
  final List<Board2048State> _undoStack = [];

  int _bestScore = 0;
  int _lastGained = 0;
  int _scorePopupId = 0;
  bool _soundOn = true;
  bool _targetBannerVisible = false;
  bool _continuedPastTarget = false;
  bool _gameOver = false;

  // Single-swipe accumulator so one finger gesture performs one crisp move.
  Offset _panAccum = Offset.zero;
  bool _panHandled = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _soundOn = Game2048Store.soundEnabled;
    _loadLevel(
      widget.initialLevelNumber ?? Game2048Store.currentLevel,
      restoreSaved: true,
    );
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _loadLevel(int number, {bool restoreSaved = false}) {
    final config = Levels2048.forNumber(number);
    unawaited(Game2048Store.setCurrentLevel(config.number));
    final saved =
        restoreSaved ? Game2048Store.loadSavedBoard(config.number) : null;
    final board = (saved != null && saved.gridSize == config.gridSize)
        ? saved
        : Game2048Engine.createInitial(config.gridSize);

    setState(() {
      _config = config;
      _board = board;
      _undoStack.clear();
      _bestScore = math.max(
        Game2048Store.bestScoreForSize(config.gridSize),
        board.score,
      );
      _continuedPastTarget = board.highestTile >= config.targetTile;
      _targetBannerVisible = false;
      _gameOver = !board.canMove;
    });
  }

  void _restart() {
    unawaited(Game2048Store.clearSavedBoard(_config.number));
    _loadLevel(_config.number, restoreSaved: false);
  }

  void _hapticLight() {
    if (!_soundOn) return;
    HapticFeedback.lightImpact();
    unawaited(
      AudioManager.instance.playEvent(
        AudioEvent.pickup,
        cooldown: const Duration(milliseconds: 60),
      ),
    );
  }

  void _hapticMerge() {
    if (!_soundOn) return;
    HapticFeedback.heavyImpact();
    unawaited(
      AudioManager.instance.playEvent(
        AudioEvent.place,
        cooldown: const Duration(milliseconds: 60),
      ),
    );
  }

  Future<void> _applyMove(SwipeDir dir) async {
    if (_targetBannerVisible || _gameOver) return;

    final (nextBoard, moved, gained) = Game2048Engine.slide(_board, dir);
    if (!moved) return;

    if (gained > 0) {
      _hapticMerge();
    } else {
      _hapticLight();
    }

    _undoStack.add(_board);
    if (_undoStack.length > _maxUndoHistory) {
      _undoStack.removeAt(0);
    }

    final newBest = math.max(_bestScore, nextBoard.score);
    final reachedTarget =
        !_continuedPastTarget && nextBoard.highestTile >= _config.targetTile;
    final dead = !nextBoard.canMove;

    setState(() {
      _board = nextBoard;
      _bestScore = newBest;
      if (gained > 0) {
        _lastGained = gained;
        _scorePopupId++;
      }
      _targetBannerVisible = reachedTarget;
      _gameOver = dead && !reachedTarget;
    });

    unawaited(Game2048Store.updateBestScore(_config.gridSize, newBest));
    unawaited(Game2048Store.saveBoard(_config.number, nextBoard));

    if (reachedTarget && !_config.isFreePlay) {
      if (_soundOn) {
        unawaited(HapticFeedback.heavyImpact());
        unawaited(
          AudioManager.instance.playEvent(
            AudioEvent.victory,
            cooldown: Duration.zero,
          ),
        );
      }
      unawaited(Game2048Store.markLevelCleared(_config.number));
      unawaited(Game2048Store.setUnlockedLevel(_config.number + 1));
    } else if (dead && !reachedTarget && _soundOn) {
      unawaited(HapticFeedback.vibrate());
    }
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    _hapticLight();
    final prev = _undoStack.removeLast();
    setState(() {
      _board = prev;
      _continuedPastTarget = prev.highestTile >= _config.targetTile;
      _gameOver = !prev.canMove;
      _targetBannerVisible = false;
    });
    unawaited(Game2048Store.saveBoard(_config.number, prev));
  }

  SwipeDir _dirFromVector(Offset v) {
    return v.dx.abs() >= v.dy.abs()
        ? (v.dx > 0 ? SwipeDir.right : SwipeDir.left)
        : (v.dy > 0 ? SwipeDir.down : SwipeDir.up);
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    if (_panHandled || _targetBannerVisible || _gameOver) return;
    _panAccum += details.delta;
    final axisDiff = (_panAccum.dx.abs() - _panAccum.dy.abs()).abs();
    if (_panAccum.distance < 14 || (_panAccum.distance < 22 && axisDiff < 4)) {
      return;
    }

    _panHandled = true;
    unawaited(_applyMove(_dirFromVector(_panAccum)));
  }

  void _handlePanEnd(DragEndDetails details) {
    if (!_panHandled && !_targetBannerVisible && !_gameOver) {
      final velocity = details.velocity.pixelsPerSecond;
      if (velocity.distance >= 90) {
        _panHandled = true;
        unawaited(_applyMove(_dirFromVector(velocity)));
      } else if (_panAccum.distance >= 10) {
        _panHandled = true;
        unawaited(_applyMove(_dirFromVector(_panAccum)));
      }
    }
    _panAccum = Offset.zero;
    _panHandled = false;
  }

  void _openLevelsAndModesSheet() {
    final unlocked = Game2048Store.unlockedLevel;
    final totalLevels = math.max(Levels2048.curatedLevels.length, unlocked + 2);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFAF8EF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DefaultTabController(
          length: 2,
          initialIndex: _config.isFreePlay ? 1 : 0,
          child: SafeArea(
            child: SizedBox(
              height: math.min(520, MediaQuery.sizeOf(context).height * 0.72),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDC22E),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Text(
                            '2048',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Levels & Board Sizes',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF776E65),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFF776E65),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE8DF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TabBar(
                        indicator: BoxDecoration(
                          color: const Color(0xFF8F7A66),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        labelColor: Colors.white,
                        unselectedLabelColor: const Color(0xFF776E65),
                        labelStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                        dividerColor: Colors.transparent,
                        padding: const EdgeInsets.all(4),
                        tabs: const [
                          Tab(text: 'Target Levels'),
                          Tab(text: 'Board Sizes'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: TabBarView(
                        children: [
                          // Tab 1: Guided Target Levels
                          ListView.separated(
                            itemCount: totalLevels,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, idx) {
                              final lvlNum = idx + 1;
                              final cfg = Levels2048.forNumber(lvlNum);
                              final isUnlocked = lvlNum <= unlocked;
                              final isCleared =
                                  Game2048Store.isLevelCleared(lvlNum);
                              final isCurrent =
                                  !_config.isFreePlay &&
                                  _config.number == lvlNum;
                              final targetPal =
                                  Tile2048Palette.forValue(cfg.targetTile);

                              return Material(
                                color: isCurrent
                                    ? const Color(0xFFF5EFE3)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: isUnlocked
                                      ? () {
                                          Navigator.of(ctx).pop();
                                          _loadLevel(lvlNum, restoreSaved: true);
                                        }
                                      : null,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isCurrent
                                            ? const Color(0xFF8F7A66)
                                            : const Color(0xFFE6DFD3),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 38,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: isUnlocked
                                                ? targetPal.bg
                                                : const Color(0xFFE6E0D6),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: isUnlocked
                                              ? Text(
                                                  '${cfg.targetTile}',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w900,
                                                    color: targetPal.fg,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.lock_rounded,
                                                  size: 17,
                                                  color: Color(0xFF9E9489),
                                                ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Level $lvlNum · ${cfg.title}',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: isUnlocked
                                                      ? const Color(0xFF776E65)
                                                      : const Color(0xFFA89F95),
                                                ),
                                              ),
                                              Text(
                                                '${cfg.modeLabel} • Goal ${cfg.targetTile}',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF9C8F82),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (isCleared)
                                          const Icon(
                                            Icons.check_circle_rounded,
                                            size: 20,
                                            color: Color(0xFF10B981),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),

                          // Tab 2: Classic Androbaby Board Sizes (Free Play)
                          ListView.separated(
                            itemCount: Levels2048.freePlaySizes.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, idx) {
                              final preset = Levels2048.freePlaySizes[idx];
                              final best =
                                  Game2048Store.bestScoreForSize(preset.gridSize);
                              final isCurrent = _config.number == preset.number;
                              return Material(
                                color: isCurrent
                                    ? const Color(0xFFF5EFE3)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    Navigator.of(ctx).pop();
                                    _loadLevel(preset.number, restoreSaved: true);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isCurrent
                                            ? const Color(0xFF8F7A66)
                                            : const Color(0xFFE6DFD3),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 40,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFBBADA0),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '${preset.gridSize}×${preset.gridSize}',
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                preset.modeLabel,
                                                style: const TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF776E65),
                                                ),
                                              ),
                                              Text(
                                                'Best Score: $best',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF9C8F82),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Icon(
                                          Icons.play_arrow_rounded,
                                          color: Color(0xFF8F7A66),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final highest = _board.highestTile;
    final goalProgress = _config.targetTile <= 2
        ? 1.0
        : (math.log(math.max(2, highest)) / math.log(_config.targetTile))
            .clamp(0.0, 1.0);

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (event) {
        if (event is! KeyDownEvent) return;
        final dir = switch (event.logicalKey) {
          LogicalKeyboardKey.arrowUp => SwipeDir.up,
          LogicalKeyboardKey.arrowRight => SwipeDir.right,
          LogicalKeyboardKey.arrowDown => SwipeDir.down,
          LogicalKeyboardKey.arrowLeft => SwipeDir.left,
          _ => null,
        };
        if (dir != null) unawaited(_applyMove(dir));
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF8EF),
        body: SafeArea(
          child: Stack(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    children: [
                      // Top Bar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                        child: Row(
                          children: [
                            _WarmPillButton(
                              icon: Icons.arrow_back_rounded,
                              label: 'Hub',
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: GestureDetector(
                                onTap: _openLevelsAndModesSheet,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFF5D534A),
                                      width: 1.6,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0xFF5D534A),
                                        offset: Offset(1.5, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          _config.isFreePlay
                                              ? _config.modeLabel
                                              : 'Level ${_config.number} · ${_config.modeLabel}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF776E65),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(
                                        Icons.expand_more_rounded,
                                        size: 18,
                                        color: Color(0xFF8F7A66),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _WarmPillButton(
                              icon: _soundOn
                                  ? Icons.vibration_rounded
                                  : Icons.mobile_off_rounded,
                              label: _soundOn ? '' : 'Off',
                              muted: !_soundOn,
                              onTap: () async {
                                final next = !_soundOn;
                                final messenger = ScaffoldMessenger.of(context);
                                await Game2048Store.setSoundEnabled(next);
                                if (next) {
                                  unawaited(HapticFeedback.heavyImpact());
                                  unawaited(
                                    AudioManager.instance.playEvent(
                                      AudioEvent.tap,
                                      cooldown: Duration.zero,
                                    ),
                                  );
                                }
                                if (mounted) {
                                  setState(() => _soundOn = next);
                                  messenger
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          next
                                              ? 'Vibration & Sound ON'
                                              : 'Vibration & Sound OFF',
                                        ),
                                        duration:
                                            const Duration(milliseconds: 1100),
                                      ),
                                    );
                                }
                              },
                            ),
                          ],
                        ),
                      ),

                      // Scoreboard & Goal Banner
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDC22E),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFF5D534A),
                                  width: 1.6,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0xFF5D534A),
                                    offset: Offset(1.5, 2),
                                  ),
                                ],
                              ),
                              child: const Text(
                                '2048',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  _ScoreBox(
                                    label: 'SCORE',
                                    numericValue: _board.score,
                                  ),
                                  if (_lastGained > 0 && _scorePopupId > 0)
                                    Positioned(
                                      top: -12,
                                      right: 4,
                                      child: IgnorePointer(
                                        child: TweenAnimationBuilder<double>(
                                          key: ValueKey('gain_$_scorePopupId'),
                                          tween: Tween(begin: 0.0, end: 1.0),
                                          duration: const Duration(
                                            milliseconds: 520,
                                          ),
                                          curve: Curves.easeOutCubic,
                                          builder: (context, t, child) {
                                            return Opacity(
                                              opacity: (1.0 - t).clamp(0.0, 1.0),
                                              child: Transform.translate(
                                                offset: Offset(0, -18 * t),
                                                child: child,
                                              ),
                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF25C3B),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '+$_lastGained',
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _ScoreBox(
                                label: 'BEST',
                                numericValue: _bestScore,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _ScoreBox(
                                label: 'GOAL',
                                numericValue: _config.targetTile,
                                highlight: highest >= _config.targetTile,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Level title & Goal Progress Bar
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    _config.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF776E65),
                                    ),
                                  ),
                                ),
                                Text(
                                  'Top: $highest • Moves: ${_board.moves}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF9C8F82),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: goalProgress,
                                minHeight: 6,
                                backgroundColor: const Color(0xFFE6DFD3),
                                valueColor: AlwaysStoppedAnimation(
                                  highest >= _config.targetTile
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFFEDC22E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Main 2048 Tactile Board (entire playfield responds to swipes/flicks)
                      Expanded(
                        child: GestureDetector(
                          key: const ValueKey('g2048-board'),
                          behavior: HitTestBehavior.opaque,
                          dragStartBehavior: DragStartBehavior.down,
                          onPanStart: (_) {
                            _panAccum = Offset.zero;
                            _panHandled = false;
                          },
                          onPanUpdate: _handlePanUpdate,
                          onPanEnd: _handlePanEnd,
                          onPanCancel: () {
                            _panAccum = Offset.zero;
                            _panHandled = false;
                          },
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final side = math
                                      .min(
                                        constraints.maxWidth,
                                        constraints.maxHeight,
                                      )
                                      .clamp(190.0, 460.0);
                                  final n = _board.gridSize;
                                  final gap =
                                      n >= 7 ? 5.0 : (n >= 5 ? 7.0 : 9.0);
                                  final boardPad = gap + 2;
                                  final tileSize =
                                      (side - boardPad * 2 - gap * (n - 1)) / n;
                                  final orderedTiles = [..._board.tiles]
                                    ..sort((a, b) {
                                      final mergeCmp = (a.justMerged ? 1 : 0)
                                          .compareTo(b.justMerged ? 1 : 0);
                                      if (mergeCmp != 0) return mergeCmp;
                                      return a.id.compareTo(b.id);
                                    });

                                  return Container(
                                    width: side,
                                    height: side,
                                    padding: EdgeInsets.all(boardPad),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFBBADA0),
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x18776E65),
                                          blurRadius: 16,
                                          offset: Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Stack(
                                      children: [
                                        // Empty recessed cell wells
                                        for (var r = 0; r < n; r++)
                                          for (var c = 0; c < n; c++)
                                            Positioned(
                                              left: c * (tileSize + gap),
                                              top: r * (tileSize + gap),
                                              width: tileSize,
                                              height: tileSize,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFFCDC1B4),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    n >= 6 ? 6 : 9,
                                                  ),
                                                ),
                                              ),
                                            ),

                                        // Animated sliding tiles
                                        for (final tile in orderedTiles)
                                          AnimatedPositioned(
                                            key: ValueKey(tile.id),
                                            duration: const Duration(
                                              milliseconds: 115,
                                            ),
                                            curve: Curves.easeOutCubic,
                                            left: tile.col * (tileSize + gap),
                                            top: tile.row * (tileSize + gap),
                                            width: tileSize,
                                            height: tileSize,
                                            child: _AnimatedNumberTile(
                                              tile: tile,
                                              tileSize: tileSize,
                                              gridSize: n,
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Bottom Action Bar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: _WarmActionButton(
                                icon: Icons.undo_rounded,
                                label: _undoStack.isEmpty
                                    ? 'Undo'
                                    : 'Undo (${_undoStack.length})',
                                enabled: _undoStack.isNotEmpty,
                                onTap: _undo,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _WarmActionButton(
                                icon: Icons.grid_view_rounded,
                                label: 'Modes',
                                accent: const Color(0xFF8F7A66),
                                onTap: _openLevelsAndModesSheet,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _WarmActionButton(
                                icon: Icons.refresh_rounded,
                                label: 'New Game',
                                onTap: _restart,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_targetBannerVisible)
                _Overlay2048Card(
                  icon: Icons.emoji_events_rounded,
                  iconColor: const Color(0xFFD97706),
                  badgeBg: const Color(0xFFFEF3C7),
                  title: _config.isFreePlay
                      ? 'Goal ${_config.targetTile} Reached!'
                      : 'Level ${_config.number} Cleared!',
                  subtitle:
                      'Score ${_board.score} in ${_board.moves} moves • Best $_bestScore',
                  primaryLabel:
                      _config.isFreePlay ? 'Keep Playing' : 'Next Level',
                  primaryIcon: _config.isFreePlay
                      ? Icons.play_arrow_rounded
                      : Icons.arrow_forward_rounded,
                  secondaryLabel: 'Replay',
                  secondaryIcon: Icons.refresh_rounded,
                  tertiaryLabel: 'Levels',
                  tertiaryIcon: Icons.grid_view_rounded,
                  extraLabel:
                      _config.isFreePlay ? 'Menu' : 'Keep Playing',
                  onPrimary: () {
                    if (_config.isFreePlay) {
                      setState(() {
                        _continuedPastTarget = true;
                        _targetBannerVisible = false;
                        _gameOver = !_board.canMove;
                      });
                    } else {
                      _loadLevel(_config.number + 1, restoreSaved: false);
                    }
                  },
                  onSecondary: _restart,
                  onTertiary: _openLevelsAndModesSheet,
                  onExtra: () {
                    if (_config.isFreePlay) {
                      Navigator.of(context).pop();
                    } else {
                      setState(() {
                        _continuedPastTarget = true;
                        _targetBannerVisible = false;
                        _gameOver = !_board.canMove;
                      });
                    }
                  },
                ),

              if (_gameOver && !_targetBannerVisible)
                _Overlay2048Card(
                  icon: Icons.grid_off_rounded,
                  iconColor: const Color(0xFFF25C3B),
                  badgeBg: const Color(0xFFFEE2E2),
                  title: 'No Moves Left!',
                  subtitle:
                      'Final Score: ${_board.score} • Best: $_bestScore',
                  primaryLabel: 'Replay',
                  primaryIcon: Icons.refresh_rounded,
                  secondaryLabel:
                      _undoStack.isNotEmpty ? 'Undo' : 'Menu',
                  secondaryIcon: _undoStack.isNotEmpty
                      ? Icons.undo_rounded
                      : Icons.home_rounded,
                  tertiaryLabel: 'Levels',
                  tertiaryIcon: Icons.grid_view_rounded,
                  extraLabel:
                      _undoStack.isNotEmpty ? 'Back to Menu' : null,
                  onPrimary: _restart,
                  onSecondary: _undoStack.isNotEmpty
                      ? _undo
                      : () => Navigator.of(context).pop(),
                  onTertiary: _openLevelsAndModesSheet,
                  onExtra: _undoStack.isNotEmpty
                      ? () => Navigator.of(context).pop()
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedNumberTile extends StatelessWidget {
  final Tile2048 tile;
  final double tileSize;
  final int gridSize;

  const _AnimatedNumberTile({
    required this.tile,
    required this.tileSize,
    required this.gridSize,
  });

  @override
  Widget build(BuildContext context) {
    final pal = Tile2048Palette.forValue(tile.value);
    final digits = '${tile.value}'.length;
    final fontScale = digits >= 4
        ? 0.28
        : digits == 3
            ? 0.36
            : 0.44;
    final fontSize = (tileSize * fontScale).clamp(11.0, 32.0);

    return TweenAnimationBuilder<double>(
      key: ValueKey('pop_${tile.id}_${tile.value}_${tile.justMerged}'),
      tween: Tween<double>(
        begin: tile.justMerged
            ? 1.14
            : tile.isNew
                ? 0.65
                : 1.0,
        end: 1.0,
      ),
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pal.bg,
          borderRadius: BorderRadius.circular(gridSize >= 6 ? 6 : 9),
          boxShadow: tile.value >= 128
              ? [
                  BoxShadow(
                    color: pal.bg.withAlpha(110),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '${tile.value}',
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w900,
                color: pal.fg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreBox extends StatelessWidget {
  final String label;
  final int numericValue;
  final bool highlight;

  const _ScoreBox({
    required this.label,
    required this.numericValue,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFF10B981) : const Color(0xFFBBADA0),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFF5D534A), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF5D534A),
            offset: Offset(1.2, 1.8),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: Color(0xFFEEE4DA),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: TweenAnimationBuilder<int>(
              tween: IntTween(begin: numericValue, end: numericValue),
              duration: const Duration(milliseconds: 180),
              builder: (context, val, _) => Text(
                '$val',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WarmPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool muted;

  const _WarmPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = muted ? const Color(0xFF9C8F82) : const Color(0xFF5D534A);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: label.isEmpty ? 9 : 11,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: muted ? const Color(0xFFEDE6DA) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: muted ? const Color(0xFFB5A99B) : const Color(0xFF5D534A),
            width: 1.6,
          ),
          boxShadow: [
            BoxShadow(
              color: muted ? const Color(0xFFB5A99B) : const Color(0xFF5D534A),
              offset: const Offset(1.5, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: fg),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WarmActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color? accent;
  final VoidCallback onTap;
  final bool enabled;

  const _WarmActionButton({
    required this.icon,
    required this.label,
    this.accent,
    required this.onTap,
    this.enabled = true,
  });

  @override
  State<_WarmActionButton> createState() => _WarmActionButtonState();
}

class _WarmActionButtonState extends State<_WarmActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final filled = widget.accent != null;
    return Opacity(
      opacity: widget.enabled ? 1.0 : 0.45,
      child: GestureDetector(
        onTapDown:
            widget.enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: widget.enabled
            ? (_) {
                setState(() => _pressed = false);
                widget.onTap();
              }
            : null,
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          transform: Matrix4.translationValues(
            _pressed ? 1.5 : 0.0,
            _pressed ? 2.0 : 0.0,
            0.0,
          ),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          decoration: BoxDecoration(
            color: filled ? widget.accent : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF5D534A), width: 1.6),
            boxShadow: [
              if (widget.enabled && !_pressed)
                const BoxShadow(
                  color: Color(0xFF5D534A),
                  offset: Offset(1.8, 2.5),
                ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                size: 17,
                color: filled ? Colors.white : const Color(0xFF5D534A),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: filled ? Colors.white : const Color(0xFF5D534A),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Overlay2048Card extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color badgeBg;
  final String title;
  final String subtitle;
  final String primaryLabel;
  final IconData primaryIcon;
  final String secondaryLabel;
  final IconData secondaryIcon;
  final String tertiaryLabel;
  final IconData tertiaryIcon;
  final String? extraLabel;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;
  final VoidCallback onTertiary;
  final VoidCallback? onExtra;

  const _Overlay2048Card({
    required this.icon,
    required this.iconColor,
    required this.badgeBg,
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.secondaryLabel,
    required this.secondaryIcon,
    required this.tertiaryLabel,
    required this.tertiaryIcon,
    this.extraLabel,
    required this.onPrimary,
    required this.onSecondary,
    required this.onTertiary,
    this.onExtra,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withAlpha(140),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.86, end: 1.0),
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
              color: const Color(0xFFFAF8EF),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF5D534A), width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF5D534A),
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
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF5D534A),
                      width: 1.8,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF5D534A),
                        offset: Offset(2, 2.5),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 34, color: iconColor),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF5D534A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF8F7A66),
                  ),
                ),
                const SizedBox(height: 18),
                _Neo2048ModalButton(
                  icon: primaryIcon,
                  label: primaryLabel,
                  bg: const Color(0xFFF25C3B),
                  fg: Colors.white,
                  onTap: onPrimary,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _Neo2048ModalButton(
                        icon: secondaryIcon,
                        label: secondaryLabel,
                        bg: Colors.white,
                        fg: const Color(0xFF5D534A),
                        onTap: onSecondary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Neo2048ModalButton(
                        icon: tertiaryIcon,
                        label: tertiaryLabel,
                        bg: const Color(0xFFF5EFE3),
                        fg: const Color(0xFF5D534A),
                        onTap: onTertiary,
                      ),
                    ),
                  ],
                ),
                if (extraLabel != null && onExtra != null) ...[
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: onExtra,
                    child: Text(
                      extraLabel!,
                      style: const TextStyle(
                        color: Color(0xFF8F7A66),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Neo2048ModalButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  const _Neo2048ModalButton({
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
          border: Border.all(color: const Color(0xFF5D534A), width: 1.7),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF5D534A),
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
