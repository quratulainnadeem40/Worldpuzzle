import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/widgets/puzzle_hub_ui.dart';

import 'game_2048_screen.dart';
import 'levels.dart';
import 'models.dart';
import 'storage.dart';

/// Classic Androbaby-style 2048 start screen with live 2x2 board previews,
/// grid-set toggle, best-scores trophy, play launcher, and target levels.
class Game2048HomeScreen extends StatefulWidget {
  const Game2048HomeScreen({super.key});

  @override
  State<Game2048HomeScreen> createState() => _Game2048HomeScreenState();
}

class _Game2048HomeScreenState extends State<Game2048HomeScreen>
    with SingleTickerProviderStateMixin {
  int _selectedSizeIndex = 0; // 0: 4x4, 1: 5x5, 2: 6x6, 3: 8x8
  bool _targetModeTab = false; // false = Classic 2x2 grid, true = 3x3 & Levels
  int _selectedLevel = 1;
  bool _soundOn = true;
  late final AnimationController _pulseCtrl;

  static const _classicPresets = [
    (size: 4, levelNumber: 104, label: '4x4'),
    (size: 5, levelNumber: 105, label: '5x5'),
    (size: 6, levelNumber: 106, label: '6x6'),
    (size: 8, levelNumber: 108, label: '8x8'),
  ];

  @override
  void initState() {
    super.initState();
    _soundOn = Game2048Store.soundEnabled;
    final unlocked = Game2048Store.unlockedLevel;
    final savedCur = Game2048Store.currentLevel;
    // Sync initial selection to last played classic size or level.
    final presetIdx =
        _classicPresets.indexWhere((p) => p.levelNumber == savedCur);
    if (presetIdx >= 0) {
      _selectedSizeIndex = presetIdx;
    } else if (savedCur <= unlocked && savedCur >= 1 && savedCur <= 50) {
      _selectedLevel = savedCur;
    }
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _haptic() {
    if (_soundOn) HapticFeedback.selectionClick();
  }

  void _launchSelectedGame([int? overrideLevel]) {
    _haptic();
    final levelToOpen = overrideLevel ??
        (_targetModeTab
            ? _selectedLevel
            : _classicPresets[_selectedSizeIndex].levelNumber);
    final screenSize = MediaQuery.sizeOf(context);
    final playOrigin = Offset(screenSize.width / 2, screenSize.height - 64);

    Navigator.of(context)
        .push<void>(
          buildSmoothGameRoute(
            Game2048Screen(initialLevelNumber: levelToOpen),
            origin: playOrigin,
            duration: const Duration(milliseconds: 360),
          ),
        )
        .then((_) {
          if (mounted) {
            setState(() {
              _soundOn = Game2048Store.soundEnabled;
            });
          }
        });
  }

  void _openBestScoresSheet() {
    _haptic();
    const scoreSizes = [3, 4, 5, 6, 8];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFAF8EF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.78,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5C518),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.emoji_events_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Best Scores',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF4A453F),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: scoreSizes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final size = scoreSizes[idx];
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE7E0D3)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFBBADA0),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${size}x$size',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Best: ${Game2048Store.bestScoreForSize(size)}',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF5D554D),
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.of(ctx).pop();
                                  _launchSelectedGame(100 + size);
                                },
                                child: const Text(
                                  'Play',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFF25C3B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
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

  void _openTargetLevelsSheet() {
    _haptic();
    final unlocked = Game2048Store.unlockedLevel;
    final total = math.max(Levels2048.curatedLevels.length, unlocked + 2);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFAF8EF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SizedBox(
            height: math.min(520, MediaQuery.sizeOf(context).height * 0.72),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFF4A4A48),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.workspace_premium_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Challenge Levels',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF4A453F),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: total,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final lvlNum = idx + 1;
                        final cfg = Levels2048.forNumber(lvlNum);
                        final isUnlocked = lvlNum <= unlocked;
                        final isCleared = Game2048Store.isLevelCleared(lvlNum);
                        final pal = Tile2048Palette.forValue(cfg.targetTile);
                        return Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: isUnlocked
                                ? () {
                                    Navigator.of(ctx).pop();
                                    _launchSelectedGame(lvlNum);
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
                                  color: const Color(0xFFE7E0D3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 46,
                                    height: 38,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isUnlocked
                                          ? pal.bg
                                          : const Color(0xFFE6E0D6),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: isUnlocked
                                        ? Text(
                                            '${cfg.targetTile}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w900,
                                              color: pal.fg,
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
                                                ? const Color(0xFF5D554D)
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
                                      color: Color(0xFF10B981),
                                      size: 20,
                                    )
                                  else if (isUnlocked)
                                    const Icon(
                                      Icons.play_arrow_rounded,
                                      color: Color(0xFFF25C3B),
                                      size: 22,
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
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8EF),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 620;
            final maxW = math.min(440.0, constraints.maxWidth);
            final gridCardSide = math
                .min(
                  (maxW - 68) / 2,
                  (constraints.maxHeight - (compact ? 210 : 265)) / 2.25,
                )
                .clamp(92.0, 176.0);

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  children: [
                    // Minimal Top Nav Row
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        compact ? 6 : 12,
                        16,
                        compact ? 4 : 8,
                      ),
                      child: Row(
                        children: [
                          _HomeCirclePill(
                            icon: Icons.arrow_back_rounded,
                            label: 'Hub',
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          const Spacer(),
                          _HomeCirclePill(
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

                    // Main 2x2 Previews + Mode Switcher
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 240),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (child, anim) {
                                  return FadeTransition(
                                    opacity: anim,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.04),
                                        end: Offset.zero,
                                      ).animate(anim),
                                      child: child,
                                    ),
                                  );
                                },
                                child: !_targetModeTab
                                    ? _buildClassic2x2Grid(
                                        gridCardSide,
                                        compact,
                                      )
                                    : _buildTargetPreviewGrid(
                                        gridCardSide,
                                        compact,
                                      ),
                              ),
                              SizedBox(height: compact ? 10 : 18),

                              // Two Grid-Type Toggle Pills (matching reference)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _ModeGlyphToggle(
                                    active: !_targetModeTab,
                                    isTallGrid: false,
                                    onTap: () {
                                      _haptic();
                                      setState(() => _targetModeTab = false);
                                    },
                                  ),
                                  const SizedBox(width: 28),
                                  _ModeGlyphToggle(
                                    active: _targetModeTab,
                                    isTallGrid: true,
                                    onTap: () {
                                      _haptic();
                                      setState(() => _targetModeTab = true);
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Bottom 3 Classic Action Squares: Trophy | Big PLAY | Rosette
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        compact ? 4 : 12,
                        24,
                        compact ? 10 : 28,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _BouncySquareButton(
                            key: const ValueKey('g2048-home-scores'),
                            size: compact ? 50 : 58,
                            radius: 11,
                            color: const Color(0xFFF5C518),
                            onTap: _openBestScoresSheet,
                            child: const _TrophyOneGlyph(),
                          ),
                          const SizedBox(width: 20),
                          AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (context, child) {
                              final glowAlpha =
                                  (48 + _pulseCtrl.value * 44).round();
                              return Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFF25C3B)
                                          .withAlpha(glowAlpha),
                                      blurRadius: 16 + _pulseCtrl.value * 8,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: child,
                              );
                            },
                            child: _BouncySquareButton(
                              key: const ValueKey('g2048-home-play'),
                              size: compact ? 68 : 80,
                              radius: 13,
                              color: const Color(0xFFF25C3B),
                              onTap: _launchSelectedGame,
                              child: Icon(
                                Icons.play_arrow_rounded,
                                size: compact ? 46 : 56,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          _BouncySquareButton(
                            key: const ValueKey('g2048-home-levels'),
                            size: compact ? 50 : 58,
                            radius: 11,
                            color: const Color(0xFF4A4A48),
                            onTap: _openTargetLevelsSheet,
                            child: const Icon(
                              Icons.workspace_premium_rounded,
                              size: 32,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildClassic2x2Grid(double cardSide, bool compact) {
    final vGap = compact ? 10.0 : 18.0;
    const hGap = 24.0;
    return Column(
      key: const ValueKey('classic-grid-view'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _MiniBoardOptionCard(
              size: 4,
              label: '4x4',
              cardSide: cardSide,
              selected: _selectedSizeIndex == 0,
              pulse: _pulseCtrl,
              onTap: () {
                _haptic();
                setState(() => _selectedSizeIndex = 0);
              },
            ),
            const SizedBox(width: hGap),
            _MiniBoardOptionCard(
              size: 5,
              label: '5x5',
              cardSide: cardSide,
              selected: _selectedSizeIndex == 1,
              pulse: _pulseCtrl,
              onTap: () {
                _haptic();
                setState(() => _selectedSizeIndex = 1);
              },
            ),
          ],
        ),
        SizedBox(height: vGap),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _MiniBoardOptionCard(
              size: 6,
              label: '6x6',
              cardSide: cardSide,
              selected: _selectedSizeIndex == 2,
              pulse: _pulseCtrl,
              onTap: () {
                _haptic();
                setState(() => _selectedSizeIndex = 2);
              },
            ),
            const SizedBox(width: hGap),
            _MiniBoardOptionCard(
              size: 8,
              label: '8x8',
              cardSide: cardSide,
              selected: _selectedSizeIndex == 3,
              pulse: _pulseCtrl,
              onTap: () {
                _haptic();
                setState(() => _selectedSizeIndex = 3);
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTargetPreviewGrid(double cardSide, bool compact) {
    final unlocked = Game2048Store.unlockedLevel;
    final featuredLevels = [1, 2, 4, 6]; // 4x4 256, 4x4 512, 4x4 2048, 3x3 128
    final vGap = compact ? 10.0 : 18.0;
    const hGap = 24.0;

    Widget item(int lvlNum) {
      final cfg = Levels2048.forNumber(lvlNum);
      final isUnlocked = lvlNum <= unlocked;
      return _MiniBoardOptionCard(
        size: cfg.gridSize,
        label: 'Lv.$lvlNum · ${cfg.targetTile}',
        cardSide: cardSide,
        selected: _selectedLevel == lvlNum && isUnlocked,
        locked: !isUnlocked,
        pulse: _pulseCtrl,
        onTap: () {
          if (!isUnlocked) return;
          _haptic();
          setState(() => _selectedLevel = lvlNum);
        },
      );
    }

    return Column(
      key: const ValueKey('target-grid-view'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            item(featuredLevels[0]),
            const SizedBox(width: hGap),
            item(featuredLevels[1]),
          ],
        ),
        SizedBox(height: vGap),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            item(featuredLevels[2]),
            const SizedBox(width: hGap),
            item(featuredLevels[3]),
          ],
        ),
      ],
    );
  }
}

class _MiniBoardOptionCard extends StatelessWidget {
  const _MiniBoardOptionCard({
    required this.size,
    required this.label,
    required this.cardSide,
    required this.selected,
    required this.pulse,
    required this.onTap,
    this.locked = false,
  });

  final int size;
  final String label;
  final double cardSide;
  final bool selected;
  final bool locked;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = selected ? 1.04 : 0.95;
    return TweenAnimationBuilder<double>(
      key: ValueKey('mini_enter_$label'),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 340 + (size * 45)),
      curve: Curves.easeOutBack,
      builder: (context, enter, child) {
        final c = enter.clamp(0.0, 1.0);
        return Opacity(
          opacity: c,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - enter)),
            child: Transform.scale(scale: 0.86 + 0.14 * enter, child: child),
          ),
        );
      },
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: locked ? 0.32 : (selected ? 1.0 : 0.44),
            duration: const Duration(milliseconds: 220),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: pulse,
                  builder: (context, child) {
                    return Container(
                      width: cardSide,
                      height: cardSide,
                      decoration: BoxDecoration(
                        color: const Color(0xFFBBADA0),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF9C8F82)
                              : const Color(0xFFCDC1B4),
                          width: selected ? 2.2 : 1.0,
                        ),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: const Color(0xFF776E65).withAlpha(
                                    (34 + pulse.value * 30).round(),
                                  ),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ]
                            : null,
                      ),
                      child: child,
                    );
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(
                          painter: _Mini2048BoardPainter(gridSize: size),
                        ),
                        if (selected && !locked)
                          AnimatedBuilder(
                            animation: pulse,
                            builder: (context, _) {
                              final sweep = pulse.value * 2.8 - 1.4;
                              return IgnorePointer(
                                child: Align(
                                  alignment: Alignment(sweep, 0),
                                  child: Transform.rotate(
                                    angle: 0.35,
                                    child: Container(
                                      width: 26,
                                      height: cardSide * 1.4,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.white.withAlpha(0),
                                            Colors.white.withAlpha(65),
                                            Colors.white.withAlpha(0),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        if (locked)
                          Container(
                            color: Colors.black.withAlpha(75),
                            child: const Center(
                              child: Icon(
                                Icons.lock_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: selected
                        ? const Color(0xFF2E2B27)
                        : const Color(0xFF7D766E),
                    letterSpacing: -0.3,
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Mini2048BoardPainter extends CustomPainter {
  const _Mini2048BoardPainter({required this.gridSize});

  final int gridSize;

  static const Map<int, List<List<int>>> _presets = {
    3: [
      [8, 4, 2],
      [16, 4, 0],
      [32, 8, 4],
    ],
    4: [
      [4, 0, 0, 0],
      [4, 2, 0, 0],
      [8, 4, 4, 0],
      [16, 8, 2, 4],
    ],
    5: [
      [64, 2, 8, 4, 8],
      [8, 16, 4, 0, 0],
      [8, 0, 0, 0, 0],
      [4, 0, 0, 0, 0],
      [2, 0, 0, 0, 0],
    ],
    6: [
      [0, 0, 0, 0, 0, 2],
      [0, 0, 0, 0, 0, 8],
      [0, 0, 0, 2, 4, 16],
      [0, 0, 0, 4, 8, 2],
      [0, 0, 32, 16, 32, 8],
      [8, 8, 8, 2, 4, 2],
    ],
    8: [
      [4, 2, 4, 2, 8, 4, 16, 8],
      [0, 0, 2, 8, 2, 16, 32, 128],
      [0, 0, 0, 0, 0, 2, 16, 32],
      [0, 0, 0, 0, 0, 0, 8, 4],
      [0, 0, 0, 0, 0, 0, 0, 2],
      [0, 0, 0, 0, 0, 0, 0, 0],
      [0, 0, 0, 0, 0, 0, 0, 0],
      [0, 0, 0, 0, 0, 0, 0, 0],
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final n = gridSize;
    final pad = n >= 7 ? 2.5 : (n >= 5 ? 3.5 : 4.5);
    final gap = n >= 7 ? 2.0 : (n >= 5 ? 2.6 : 3.5);
    final cell = (size.width - pad * 2 - gap * (n - 1)) / n;
    final radius = Radius.circular(n >= 7 ? 2.0 : 3.2);
    final matrix = _presets[n] ?? _presets[4]!;

    final emptyPaint = Paint()..color = const Color(0xFFCDC1B4);
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final rect = Rect.fromLTWH(
          pad + c * (cell + gap),
          pad + r * (cell + gap),
          cell,
          cell,
        );
        final val = (r < matrix.length && c < matrix[r].length)
            ? matrix[r][c]
            : 0;
        if (val == 0) {
          canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), emptyPaint);
        } else {
          final pal = Tile2048Palette.forValue(val);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, radius),
            Paint()..color = pal.bg,
          );
          final digits = '$val'.length;
          final fontSize = (cell * (digits >= 3 ? 0.34 : 0.45)).clamp(5.0, 14.0);
          final tp = TextPainter(
            text: TextSpan(
              text: '$val',
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                color: pal.fg,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, rect.center - Offset(tp.width / 2, tp.height / 2));
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Mini2048BoardPainter oldDelegate) =>
      oldDelegate.gridSize != gridSize;
}

class _ModeGlyphToggle extends StatelessWidget {
  const _ModeGlyphToggle({
    required this.active,
    required this.isTallGrid,
    required this.onTap,
  });

  final bool active;
  final bool isTallGrid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 96,
        height: 40,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 28),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFD5CCC0) : const Color(0xFFEEE9DF),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: active ? const Color(0xFFA09588) : const Color(0xFFD6CEC2),
            width: 1.4,
          ),
        ),
        child: CustomPaint(
          painter: _MiniToggleGridPainter(
            active: active,
            rows: isTallGrid ? 4 : 3,
            cols: 3,
          ),
        ),
      ),
    );
  }
}

class _MiniToggleGridPainter extends CustomPainter {
  const _MiniToggleGridPainter({
    required this.active,
    required this.rows,
    required this.cols,
  });

  final bool active;
  final int rows;
  final int cols;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final w = rows > cols ? side * 0.78 : side;
    final h = side;
    final left = (size.width - w) / 2;
    final top = (size.height - h) / 2;
    final rect = Rect.fromLTWH(left, top, w, h);

    final fill = Paint()
      ..color = active ? const Color(0xFFF6F2EA) : const Color(0xFFE7E2D8);
    final line = Paint()
      ..color = active ? const Color(0xFF8C8175) : const Color(0xFFB5ADA3)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    canvas.drawRect(rect, fill);
    canvas.drawRect(rect, line);
    for (var c = 1; c < cols; c++) {
      final x = left + (w / cols) * c;
      canvas.drawLine(Offset(x, top), Offset(x, top + h), line);
    }
    for (var r = 1; r < rows; r++) {
      final y = top + (h / rows) * r;
      canvas.drawLine(Offset(left, y), Offset(left + w, y), line);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniToggleGridPainter oldDelegate) =>
      oldDelegate.active != active ||
      oldDelegate.rows != rows ||
      oldDelegate.cols != cols;
}

class _BouncySquareButton extends StatefulWidget {
  const _BouncySquareButton({
    super.key,
    required this.size,
    required this.radius,
    required this.color,
    required this.onTap,
    required this.child,
  });

  final double size;
  final double radius;
  final Color color;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_BouncySquareButton> createState() => _BouncySquareButtonState();
}

class _BouncySquareButtonState extends State<_BouncySquareButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.91 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutBack,
        child: Container(
          width: widget.size,
          height: widget.size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(_pressed ? 18 : 34),
                blurRadius: _pressed ? 4 : 10,
                offset: Offset(0, _pressed ? 2 : 5),
              ),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _TrophyOneGlyph extends StatelessWidget {
  const _TrophyOneGlyph();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      alignment: Alignment.center,
      children: [
        Icon(
          Icons.emoji_events_rounded,
          size: 36,
          color: Colors.white,
        ),
        Positioned(
          top: 9,
          child: Text(
            '1',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Color(0xFFF5C518),
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeCirclePill extends StatelessWidget {
  const _HomeCirclePill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.muted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final fgColor = muted ? const Color(0xFF9E9489) : const Color(0xFF776E65);
    return Material(
      color: muted ? const Color(0xFFEBE5DA) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: label.isEmpty ? 9 : 11,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: muted ? const Color(0xFFD5CCC0) : const Color(0xFFE5DFD3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: fgColor),
              if (label.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: fgColor,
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
