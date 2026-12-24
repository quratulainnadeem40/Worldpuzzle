import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'levels.dart';
import 'models.dart';
import 'storage.dart';

class WordSearchScreen extends StatefulWidget {
  const WordSearchScreen({super.key, this.initialLevelNumber});

  final int? initialLevelNumber;

  @override
  State<WordSearchScreen> createState() => _WordSearchScreenState();
}

class _WordSearchScreenState extends State<WordSearchScreen>
    with SingleTickerProviderStateMixin {
  static const int _hintCostCoins = 25;

  late WordSearchLevel _level;
  final List<FoundWordSpan> _found = [];
  late final AnimationController _pulseCtrl;

  int _coins = 150;
  bool _soundOn = true;
  bool _freeHintAvailable = true;
  bool _won = false;

  // Active swipe selection
  math.Point<int>? _dragStart;
  math.Point<int>? _dragEnd;

  // Two-step hint state (first reveals start cell, second reveals full word)
  WordPlacement? _hintPlacement;
  bool _hintFullWord = false;
  String? _lastFoundWord;
  int _wordBurstSeq = 0;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _coins = WordSearchStore.coins;
    _soundOn = WordSearchStore.soundEnabled;
    _loadLevel(widget.initialLevelNumber ?? WordSearchStore.currentLevel);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _loadLevel(int number) {
    final level = WordSearchLevels.forNumber(number);
    unawaited(WordSearchStore.setCurrentLevel(level.number));
    setState(() {
      _level = level;
      _found.clear();
      _freeHintAvailable = true;
      _won = false;
      _dragStart = null;
      _dragEnd = null;
      _hintPlacement = null;
      _hintFullWord = false;
      _lastFoundWord = null;
    });
  }

  void _hapticSelection() {
    if (_soundOn) HapticFeedback.selectionClick();
  }

  void _hapticSuccess() {
    if (_soundOn) HapticFeedback.mediumImpact();
  }

  bool _isWordFound(String word) => _found.any((f) => f.word == word);

  List<math.Point<int>> _cellsBetween(
    math.Point<int> a,
    math.Point<int> b,
  ) {
    final len = math.max((b.x - a.x).abs(), (b.y - a.y).abs()) + 1;
    final dr = b.x.compareTo(a.x);
    final dc = b.y.compareTo(a.y);
    return [
      for (var i = 0; i < len; i++)
        math.Point<int>(a.x + dr * i, a.y + dc * i),
    ];
  }

  String _spelledSelection() {
    if (_dragStart == null || _dragEnd == null) return '';
    final cells = _cellsBetween(_dragStart!, _dragEnd!);
    return [
      for (final p in cells) _level.grid[p.x][p.y],
    ].join();
  }

  /// Snaps raw pointer coordinates to the closest valid 8-direction ray
  /// starting from [_dragStart].
  math.Point<int> _snapEndCell(
    math.Point<int> start,
    Offset localPos,
    double cellSize,
    double pad,
  ) {
    final startCenter = Offset(
      pad + (start.y + 0.5) * cellSize,
      pad + (start.x + 0.5) * cellSize,
    );
    final dx = localPos.dx - startCenter.dx;
    final dy = localPos.dy - startCenter.dy;
    final distCells = math.sqrt(dx * dx + dy * dy) / cellSize;

    if (distCells < 0.42) return start;

    // Snap angle to nearest 45 degrees (8 compass axes).
    final angle = math.atan2(dy, dx);
    final sector = ((angle / (math.pi / 4)).round()) % 8;
    const dirs = <math.Point<int>>[
      math.Point(0, 1), // 0 rad: right
      math.Point(1, 1), // pi/4: down-right
      math.Point(1, 0), // pi/2: down
      math.Point(1, -1), // 3pi/4: down-left
      math.Point(0, -1), // pi: left
      math.Point(-1, -1), // -3pi/4: up-left
      math.Point(-1, 0), // -pi/2: up
      math.Point(-1, 1), // -pi/4: up-right
    ];
    final dir = dirs[(sector + 8) % 8];

    final axisScale = (dir.x != 0 && dir.y != 0) ? math.sqrt2 : 1.0;
    final rawSteps = (distCells / axisScale).round();

    var clampedSteps = 0;
    for (var s = 1; s <= rawSteps; s++) {
      final nr = start.x + dir.x * s;
      final nc = start.y + dir.y * s;
      if (nr < 0 || nr >= _level.size || nc < 0 || nc >= _level.size) break;
      clampedSteps = s;
    }

    return math.Point<int>(
      start.x + dir.x * clampedSteps,
      start.y + dir.y * clampedSteps,
    );
  }

  void _onPanStart(DragStartDetails details, double cellSize, double pad) {
    if (_won) return;
    final c = ((details.localPosition.dx - pad) / cellSize).floor();
    final r = ((details.localPosition.dy - pad) / cellSize).floor();
    if (r < 0 || r >= _level.size || c < 0 || c >= _level.size) return;

    _hapticSelection();
    final pt = math.Point<int>(r, c);
    setState(() {
      _dragStart = pt;
      _dragEnd = pt;
    });
  }

  void _onPanUpdate(DragUpdateDetails details, double cellSize, double pad) {
    if (_won || _dragStart == null) return;
    final nextEnd = _snapEndCell(
      _dragStart!,
      details.localPosition,
      cellSize,
      pad,
    );
    if (nextEnd != _dragEnd) {
      _hapticSelection();
      setState(() => _dragEnd = nextEnd);
    }
  }

  Future<void> _onPanEnd() async {
    final start = _dragStart;
    final end = _dragEnd;
    setState(() {
      _dragStart = null;
      _dragEnd = null;
    });
    if (start == null || end == null || start == end || _won) return;

    WordPlacement? matched;
    for (final p in _level.placements) {
      if (_isWordFound(p.word)) continue;
      if (p.matchesSpan(start, end)) {
        matched = p;
        break;
      }
    }

    if (matched == null) return;

    final color =
        kWordHighlightPalette[_found.length % kWordHighlightPalette.length];
    _hapticSuccess();
    setState(() {
      _found.add(
        FoundWordSpan(
          word: matched!.word,
          start: matched.start,
          end: matched.end,
          color: color,
        ),
      );
      _lastFoundWord = matched.word;
      _wordBurstSeq++;
      if (_hintPlacement?.word == matched.word) {
        _hintPlacement = null;
        _hintFullWord = false;
      }
    });

    if (_found.length >= _level.placements.length) {
      const reward = 30;
      final nextCoins = _coins + reward;
      await WordSearchStore.setUnlockedLevel(_level.number + 1);
      await WordSearchStore.setCoins(nextCoins);
      if (!mounted) return;
      setState(() {
        _won = true;
        _coins = nextCoins;
      });
    }
  }

  Future<void> _useHint() async {
    if (_won) return;

    // Pick next unfound word (keep current hint target if still unfound).
    WordPlacement? target =
        (_hintPlacement != null && !_isWordFound(_hintPlacement!.word))
            ? _hintPlacement
            : null;
    target ??= _level.placements.firstWhere(
      (p) => !_isWordFound(p.word),
      orElse: () => _level.placements.first,
    );
    if (_isWordFound(target.word)) return;

    if (!_freeHintAvailable) {
      if (_coins < _hintCostCoins) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Need $_hintCostCoins coins for a hint.'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
      final nextCoins = _coins - _hintCostCoins;
      await WordSearchStore.setCoins(nextCoins);
      if (!mounted) return;
      _coins = nextCoins;
    }

    _hapticSelection();
    setState(() {
      if (_hintPlacement?.word == target!.word && !_hintFullWord) {
        _hintFullWord = true;
      } else {
        _hintPlacement = target;
        _hintFullWord = false;
      }
      _freeHintAvailable = false;
    });
  }

  void _openLevelPicker() {
    final unlocked = WordSearchStore.unlockedLevel;
    final total = math.max(WordSearchLevels.curatedCount, unlocked + 4);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFAF8F2),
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
                    Icon(_level.theme.icon, color: _level.theme.accent),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Journey Chapters',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E242B),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: total,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final num = idx + 1;
                      final preview = WordSearchLevels.forNumber(num);
                      final isUnlocked = num <= unlocked;
                      final isCurrent = num == _level.number;
                      return Material(
                        color: isCurrent
                            ? preview.theme.softTint
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: isUnlocked
                              ? () {
                                  Navigator.of(ctx).pop();
                                  _loadLevel(num);
                                }
                              : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isCurrent
                                    ? preview.theme.accent
                                    : const Color(0xFFE6E2D6),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: isUnlocked
                                        ? preview.theme.accent.withAlpha(26)
                                        : const Color(0xFFF3F4F6),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: isUnlocked
                                        ? Text(
                                            '$num',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: preview.theme.accent,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.lock_outline_rounded,
                                            size: 16,
                                            color: Color(0xFF9CA3AF),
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
                                        preview.title,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: isUnlocked
                                              ? const Color(0xFF1E242B)
                                              : const Color(0xFF9CA3AF),
                                        ),
                                      ),
                                      Text(
                                        '${preview.theme.chapterName} · ${preview.words.length} words',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF6B7280),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (num < unlocked)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 18,
                                    color: preview.theme.accent,
                                  ),
                              ],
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
    final theme = _level.theme;
    final spelled = _spelledSelection();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5EE),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.softTint,
              const Color(0xFFF7F5EE),
              const Color(0xFFF3EFE4),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    children: [
                      // Editorial Top Navigation Bar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                        child: LayoutBuilder(
                          builder: (context, barConstraints) {
                            final compact = barConstraints.maxWidth < 365;
                            return Row(
                              children: [
                                _PaperIconButton(
                                  icon: Icons.arrow_back_rounded,
                                  label: compact ? '' : 'Hub',
                                  onTap: () => Navigator.of(context).pop(),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: _openLevelPicker,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: const Color(0xFF1E242B),
                                          width: 1.6,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0xFF1E242B),
                                            offset: Offset(1.5, 2),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            theme.icon,
                                            size: 16,
                                            color: theme.accent,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              compact
                                                  ? 'Puzzle ${_level.number}'
                                                  : '${theme.chapterName} · ${_level.number}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF1E242B),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 2),
                                          const Icon(
                                            Icons.expand_more_rounded,
                                            size: 16,
                                            color: Color(0xFF6B7280),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: const Color(0xFF1E242B),
                                      width: 1.6,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0xFF1E242B),
                                        offset: Offset(1.5, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.monetization_on_rounded,
                                        size: 15,
                                        color: Color(0xFFD97706),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$_coins',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF1E242B),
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

                      // Topic Title & Progress Count
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                        child: Column(
                          children: [
                            Text(
                              _level.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1E242B),
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_found.length} OF ${_level.placements.length} WORDS FOUND',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                color: theme.accent,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Word Chips Rack
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 7,
                          runSpacing: 6,
                          children: [
                            for (final placement in _level.placements)
                              _WordChip(
                                word: placement.word,
                                foundSpan: _found
                                    .where((f) => f.word == placement.word)
                                    .firstOrNull,
                              ),
                          ],
                        ),
                      ),

                      // Fixed-height Selection Preview / Solved Celebration Pill
                      SizedBox(
                        height: 38,
                        child: Center(
                          child: spelled.isNotEmpty
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.accent,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    spelled,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2.2,
                                      color: Colors.white,
                                    ),
                                  ),
                                )
                              : (_lastFoundWord != null
                                  ? TweenAnimationBuilder<double>(
                                      key: ValueKey('ws_burst_$_wordBurstSeq'),
                                      tween: Tween(begin: 0.0, end: 1.0),
                                      duration: const Duration(
                                        milliseconds: 900,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      builder: (context, t, child) {
                                        final fade = t < 0.7
                                            ? 1.0
                                            : ((1.0 - t) / 0.3).clamp(0.0, 1.0);
                                        return Opacity(
                                          opacity: fade,
                                          child: Transform.scale(
                                            scale: 0.85 +
                                                0.15 *
                                                    math.min(1.0, t * 4),
                                            child: child,
                                          ),
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF10B981),
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          '✓ $_lastFoundWord',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.4,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink()),
                        ),
                      ),

                      // Crisp Tactile Paper Letter Grid
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 2,
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final side = math.min(
                                  constraints.maxWidth,
                                  constraints.maxHeight,
                                ).clamp(180.0, 500.0);
                                const pad = 10.0;
                                final cellSize = (side - pad * 2) / _level.size;

                                return Container(
                                  width: side,
                                  height: side,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFFE5E0D5),
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x1422252A),
                                        blurRadius: 18,
                                        offset: Offset(0, 7),
                                      ),
                                    ],
                                  ),
                                  child: GestureDetector(
                                    key: const ValueKey('ws-board'),
                                    behavior: HitTestBehavior.opaque,
                                    onPanStart: (d) =>
                                        _onPanStart(d, cellSize, pad),
                                    onPanUpdate: (d) =>
                                        _onPanUpdate(d, cellSize, pad),
                                    onPanEnd: (_) => _onPanEnd(),
                                    onPanCancel: () => setState(() {
                                      _dragStart = null;
                                      _dragEnd = null;
                                    }),
                                    child: AnimatedBuilder(
                                      animation: _pulseCtrl,
                                      builder: (context, _) {
                                        return CustomPaint(
                                          size: Size(side, side),
                                          painter: _WordGridPainter(
                                            level: _level,
                                            cellSize: cellSize,
                                            pad: pad,
                                            found: _found,
                                            dragStart: _dragStart,
                                            dragEnd: _dragEnd,
                                            activeAccent: theme.accent,
                                            hintPlacement: _hintPlacement,
                                            hintFullWord: _hintFullWord,
                                            pulseValue: _pulseCtrl.value,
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

                      // Clean Footer Action Strip
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: _PaperActionButton(
                                icon: Icons.refresh_rounded,
                                label: 'Restart',
                                onTap: () => _loadLevel(_level.number),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: _PaperActionButton(
                                icon: Icons.lightbulb_outline_rounded,
                                label: _freeHintAvailable
                                    ? 'Hint (Free)'
                                    : 'Hint ($_hintCostCoins)',
                                primaryColor: theme.accent,
                                onTap: _useHint,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _PaperActionButton(
                                icon: _soundOn
                                    ? Icons.vibration_rounded
                                    : Icons.do_not_disturb_on_outlined,
                                label: 'Haptics',
                                onTap: () async {
                                  final next = !_soundOn;
                                  await WordSearchStore.setSoundEnabled(next);
                                  if (mounted) setState(() => _soundOn = next);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_won)
                _PostcardWinOverlay(
                  level: _level,
                  rewardCoins: 30,
                  onNext: () => _loadLevel(_level.number + 1),
                  onReplay: () => _loadLevel(_level.number),
                  onLevels: _openLevelPicker,
                  onHome: () => Navigator.of(context).pop(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WordGridPainter extends CustomPainter {
  final WordSearchLevel level;
  final double cellSize;
  final double pad;
  final List<FoundWordSpan> found;
  final math.Point<int>? dragStart;
  final math.Point<int>? dragEnd;
  final Color activeAccent;
  final WordPlacement? hintPlacement;
  final bool hintFullWord;
  final double pulseValue;

  _WordGridPainter({
    required this.level,
    required this.cellSize,
    required this.pad,
    required this.found,
    required this.dragStart,
    required this.dragEnd,
    required this.activeAccent,
    required this.hintPlacement,
    required this.hintFullWord,
    required this.pulseValue,
  });

  Offset _cellCenter(math.Point<int> pt) => Offset(
        pad + (pt.y + 0.5) * cellSize,
        pad + (pt.x + 0.5) * cellSize,
      );

  @override
  void paint(Canvas canvas, Size size) {
    final strokeW = cellSize * 0.68;

    // Subtle hairline grid lines for clean visual rhythm
    final gridPaint = Paint()
      ..color = const Color(0xFFF1EEE6)
      ..strokeWidth = 1;
    for (var i = 1; i < level.size; i++) {
      final pos = pad + i * cellSize;
      canvas.drawLine(Offset(pos, pad), Offset(pos, size.height - pad), gridPaint);
      canvas.drawLine(Offset(pad, pos), Offset(size.width - pad, pos), gridPaint);
    }

    // Found word watercolor marker capsules
    for (final span in found) {
      canvas.drawLine(
        _cellCenter(span.start),
        _cellCenter(span.end),
        Paint()
          ..color = span.color.withAlpha(88)
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
    }

    // Active hint highlight (single starting cell or full word capsule)
    if (hintPlacement != null) {
      final alpha = (70 + pulseValue * 95).round();
      if (hintFullWord) {
        canvas.drawLine(
          _cellCenter(hintPlacement!.start),
          _cellCenter(hintPlacement!.end),
          Paint()
            ..color = const Color(0xFFF59E0B).withAlpha(alpha)
            ..strokeWidth = strokeW
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawCircle(
          _cellCenter(hintPlacement!.start),
          cellSize * 0.42,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..color = const Color(0xFFD97706).withAlpha(140 + (pulseValue * 115).round()),
        );
      }
    }

    // Live swipe capsule
    if (dragStart != null && dragEnd != null) {
      canvas.drawLine(
        _cellCenter(dragStart!),
        _cellCenter(dragEnd!),
        Paint()
          ..color = activeAccent.withAlpha(95)
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
    }

    // Crisp dark charcoal letters centered optically on every cell
    final fontSize = (cellSize * 0.46).clamp(12.0, 24.0);
    for (var r = 0; r < level.size; r++) {
      for (var c = 0; c < level.size; c++) {
        final ch = level.grid[r][c];
        final tp = TextPainter(
          text: TextSpan(
            text: ch,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF22252A),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final center = _cellCenter(math.Point<int>(r, c));
        tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WordGridPainter oldDelegate) => true;
}

class _WordChip extends StatelessWidget {
  final String word;
  final FoundWordSpan? foundSpan;

  const _WordChip({required this.word, required this.foundSpan});

  @override
  Widget build(BuildContext context) {
    final isFound = foundSpan != null;
    final color = foundSpan?.color ?? const Color(0xFF22252A);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isFound ? color.withAlpha(28) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isFound ? color.withAlpha(140) : const Color(0xFFE5E0D5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isFound) ...[
            Icon(Icons.check_rounded, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            word,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              decoration:
                  isFound ? TextDecoration.lineThrough : TextDecoration.none,
              color: isFound ? color : const Color(0xFF22252A),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaperIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PaperIconButton({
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
          vertical: 7,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF1E242B), width: 1.6),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF1E242B),
              offset: Offset(1.5, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: const Color(0xFF1E242B)),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E242B),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PaperActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color? primaryColor;
  final VoidCallback onTap;

  const _PaperActionButton({
    required this.icon,
    required this.label,
    this.primaryColor,
    required this.onTap,
  });

  @override
  State<_PaperActionButton> createState() => _PaperActionButtonState();
}

class _PaperActionButtonState extends State<_PaperActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isPrimary = widget.primaryColor != null;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(
          _pressed ? 1.5 : 0.0,
          _pressed ? 2.0 : 0.0,
          0.0,
        ),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          color: isPrimary ? widget.primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1E242B), width: 1.6),
          boxShadow: [
            if (!_pressed)
              const BoxShadow(
                color: Color(0xFF1E242B),
                offset: Offset(1.8, 2.5),
              ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              widget.icon,
              size: 18,
              color: isPrimary ? Colors.white : const Color(0xFF1E242B),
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
                  color: isPrimary ? Colors.white : const Color(0xFF1E242B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PostcardWinOverlay extends StatelessWidget {
  final WordSearchLevel level;
  final int rewardCoins;
  final VoidCallback onNext;
  final VoidCallback onReplay;
  final VoidCallback onLevels;
  final VoidCallback onHome;

  const _PostcardWinOverlay({
    required this.level,
    required this.rewardCoins,
    required this.onNext,
    required this.onReplay,
    required this.onLevels,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    final theme = level.theme;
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
              color: const Color(0xFFFAF8F2),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF1E242B), width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF1E242B),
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
                    color: theme.softTint,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF1E242B),
                      width: 1.8,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF1E242B),
                        offset: Offset(2, 2.5),
                      ),
                    ],
                  ),
                  child: Icon(theme.icon, size: 32, color: theme.accent),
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
                  '${level.title} Complete',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1E242B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${theme.chapterName} · Puzzle ${level.number}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: const Color(0xFF1E242B),
                      width: 1.4,
                    ),
                  ),
                  child: Text(
                    '+$rewardCoins Coins Collected',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: theme.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _WsNeoButton(
                  icon: Icons.arrow_forward_rounded,
                  label: 'Next Puzzle',
                  bg: theme.accent,
                  fg: Colors.white,
                  onTap: onNext,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _WsNeoButton(
                        icon: Icons.refresh_rounded,
                        label: 'Replay',
                        bg: Colors.white,
                        fg: const Color(0xFF1E242B),
                        onTap: onReplay,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _WsNeoButton(
                        icon: Icons.grid_view_rounded,
                        label: 'Levels',
                        bg: theme.softTint,
                        fg: const Color(0xFF1E242B),
                        onTap: onLevels,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: onHome,
                  icon: const Icon(
                    Icons.home_rounded,
                    size: 17,
                    color: Color(0xFF6B7280),
                  ),
                  label: const Text(
                    'Back to Hub',
                    style: TextStyle(
                      color: Color(0xFF6B7280),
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

class _WsNeoButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  const _WsNeoButton({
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
          border: Border.all(color: const Color(0xFF1E242B), width: 1.7),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF1E242B),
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
