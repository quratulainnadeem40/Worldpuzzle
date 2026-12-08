import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/puzzle/crystal_slide_widget.dart';
import 'package:world_puzzle/puzzle/galaxy_number_widget.dart';
import 'package:world_puzzle/puzzle/jigsaw_puzzle_widget.dart';
import 'package:world_puzzle/puzzle/jungle_path_widget.dart';
import 'package:world_puzzle/puzzle/magic_symbol_widget.dart';
import 'package:world_puzzle/puzzle/math_puzzle_widget.dart';
import 'package:world_puzzle/puzzle/maze_puzzle_widget.dart';
import 'package:world_puzzle/puzzle/shape_match.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

class GameplayScreen extends StatefulWidget {
  final PlanetConfig planet;
  final int stage;

  const GameplayScreen({
    super.key,
    required this.planet,
    required this.stage,
  });

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> {
  int _resetSeed = 0;
  int _hintTrigger = 0;
  bool _solved = false;

  Future<void> _handleSolved() async {
    if (_solved) return;
    setState(() => _solved = true);
    await FeedbackService.success();
    await GameState.instance.recordStageWin(widget.planet.id, widget.stage, 3);
  }

  Future<void> _triggerHint() async {
    final ok = await GameState.instance.useHint();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Need 100 Coins or 1 Hint for a clue!')),
      );
      return;
    }
    setState(() => _hintTrigger++);
  }

  void _triggerReset() {
    FeedbackService.tap();
    setState(() {
      _solved = false;
      _resetSeed++;
    });
  }

  void _goNext() {
    if (!_solved) {
      FeedbackService.error();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Solve the current puzzle first to unlock Next!'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }
    FeedbackService.tap();
    if (widget.stage < 8) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GameplayScreen(
            planet: widget.planet,
            stage: widget.stage + 1,
          ),
        ),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  Widget _buildPuzzleBody() {
    final key = ValueKey('${widget.planet.id}_${widget.stage}_$_resetSeed');
    switch (widget.planet.mechanic) {
      case PuzzleMechanic.jigsaw:
        return JigsawPuzzleWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onSolved: _handleSolved,
        );
      case PuzzleMechanic.shapeMatch:
        return ShapeMatchWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onSolved: _handleSolved,
        );
      case PuzzleMechanic.maze:
        return MazePuzzleWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onSolved: _handleSolved,
        );
      case PuzzleMechanic.math:
        return MathPuzzleWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onSolved: _handleSolved,
        );
      case PuzzleMechanic.symbols:
        return MagicSymbolsWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onSolved: _handleSolved,
        );
      case PuzzleMechanic.junglePath:
        return JunglePathWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onSolved: _handleSolved,
        );
      case PuzzleMechanic.galaxyNumber:
        return GalaxyNumberWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onSolved: _handleSolved,
        );
      case PuzzleMechanic.crystalSlide:
        return CrystalSlideWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onSolved: _handleSolved,
        );
    }
  }

  Widget _buildMarsScreen() {
    final primary = const Color(0xFFFF8B55);
    final secondary = const Color(0xFFB83B45);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.35),
            radius: 1.25,
            colors: [Color(0xFF5A2632), Color(0xFF21172F), Color(0xFF0B1026)],
            stops: [0, .55, 1],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 690 || constraints.maxWidth < 360;
              return Padding(
                padding: EdgeInsets.fromLTRB(compact ? 10 : 16, compact ? 8 : 12, compact ? 10 : 16, compact ? 8 : 12),
                child: Column(
                  children: [
                    _buildMarsHeader(compact, primary, secondary),
                    SizedBox(height: compact ? 8 : 12),
                    _buildMarsLevelProgress(compact),
                    SizedBox(height: compact ? 9 : 13),
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ShapeMatchWidget(
                              key: ValueKey('mars_${widget.stage}_$_resetSeed'),
                              stage: widget.stage,
                              hintTrigger: _hintTrigger,
                              onSolved: _handleSolved,
                            ),
                          ),
                          if (_solved) _buildMarsCompletion(compact),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 8 : 12),
                    _buildMarsControls(compact),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMarsHeader(bool compact, Color primary, Color secondary) {
    return Row(
      children: [
        ArcadeButton(
          padding: EdgeInsets.all(compact ? 8 : 10),
          borderRadius: 15,
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(Icons.arrow_back_rounded, size: 20),
        ),
        SizedBox(width: compact ? 8 : 11),
        Container(
          width: compact ? 38 : 46,
          height: compact ? 38 : 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [primary, secondary]),
            border: Border.all(color: const Color(0xFFFFD18A), width: 1.5),
            boxShadow: [BoxShadow(color: primary.withValues(alpha: .35), blurRadius: 12)],
          ),
          child: const Icon(Icons.public_rounded, color: Colors.white, size: 24),
        ),
        SizedBox(width: compact ? 8 : 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MARS PLANET', style: TextStyle(fontSize: compact ? 14 : 17, fontWeight: FontWeight.w900, letterSpacing: 1.1, color: Colors.white)),
              Text('Level ${widget.stage}  •  ${_marsDifficulty(widget.stage)}', style: TextStyle(fontSize: compact ? 10 : 11, fontWeight: FontWeight.w700, color: const Color(0xFFFFD29A))),
            ],
          ),
        ),
        AnimatedBuilder(
          animation: GameState.instance,
          builder: (_, __) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _marsWalletPill('🪙', GameState.instance.coins, compact),
              const SizedBox(width: 5),
              _marsWalletPill('💎', GameState.instance.gems, compact),
            ],
          ),
        ),
      ],
    );
  }

  Widget _marsWalletPill(String symbol, int value, bool compact) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 9, vertical: compact ? 6 : 8),
      decoration: BoxDecoration(
        color: const Color(0xFF10162B).withValues(alpha: .9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFC66D).withValues(alpha: .65)),
      ),
      child: Text('$symbol $value', style: TextStyle(fontSize: compact ? 9 : 11, fontWeight: FontWeight.w900, color: Colors.white)),
    );
  }

  Widget _buildMarsLevelProgress(bool compact) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 7 : 9),
      decoration: BoxDecoration(
        color: const Color(0xFF171B33).withValues(alpha: .9),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
      ),
      child: Row(
        children: [
          const Icon(Icons.flag_rounded, color: Color(0xFFFFC66D), size: 17),
          const SizedBox(width: 7),
          Text('MISSION', style: TextStyle(color: Colors.white.withValues(alpha: .75), fontSize: compact ? 9 : 10, fontWeight: FontWeight.w900, letterSpacing: .8)),
          const SizedBox(width: 9),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: widget.stage / 8,
                minHeight: compact ? 6 : 8,
                backgroundColor: Colors.white.withValues(alpha: .12),
                valueColor: const AlwaysStoppedAnimation(Color(0xFFFFA45B)),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Text('${widget.stage}/8', style: const TextStyle(color: Color(0xFFFFD27A), fontWeight: FontWeight.w900, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildMarsCompletion(bool compact) {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(color: const Color(0xCC090D20), borderRadius: BorderRadius.circular(24)),
        alignment: Alignment.center,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Container(
            width: 300,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF482B43), Color(0xFF171D38)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFFFD27A), width: 2),
              boxShadow: const [BoxShadow(color: Color(0x66FFB84D), blurRadius: 25)],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🌟 🚀 🌟', style: TextStyle(fontSize: 34)),
                const SizedBox(height: 5),
                const Text('PUZZLE COMPLETE!', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF8EF0B8))),
                const SizedBox(height: 6),
                const Text('Amazing work, Space Explorer!', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                const Text('+120 Coins  •  +10 Gems', style: TextStyle(color: Color(0xFFFFD27A), fontWeight: FontWeight.w900)),
                const SizedBox(height: 15),
                ArcadeButton(
                  gradient: const [AppColors.playGreenTop, AppColors.playGreenBot],
                  borderColor: Colors.white,
                  onTap: _goNext,
                  child: Text(widget.stage < 8 ? 'NEXT LEVEL  ▶' : 'BACK TO PLANET MAP', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMarsControls(bool compact) {
    return Row(
      children: [
        Expanded(child: _marsActionButton('HINT', Icons.lightbulb_rounded, const Color(0xFFFFC857), _triggerHint, compact)),
        SizedBox(width: compact ? 7 : 10),
        Expanded(child: _marsActionButton('RESET', Icons.refresh_rounded, const Color(0xFF68D9FF), _triggerReset, compact)),
        SizedBox(width: compact ? 7 : 10),
        Expanded(
          child: _marsActionButton('NEXT', Icons.arrow_forward_rounded, _solved ? const Color(0xFF79E5A8) : const Color(0xFF77819E), _goNext, compact, enabled: _solved),
        ),
      ],
    );
  }

  Widget _marsActionButton(String label, IconData icon, Color color, VoidCallback action, bool compact, {bool enabled = true}) {
    return IgnorePointer(
      ignoring: !enabled,
      child: Opacity(
        opacity: enabled || label != 'NEXT' ? 1 : .55,
        child: ArcadeButton(
        padding: EdgeInsets.symmetric(vertical: compact ? 9 : 12, horizontal: 4),
        borderRadius: 15,
        gradient: [color.withValues(alpha: .28), color.withValues(alpha: .12)],
        borderColor: color.withValues(alpha: .85),
        onTap: action,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: compact ? 17 : 19),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(fontSize: compact ? 10 : 11, fontWeight: FontWeight.w900, color: Colors.white)),
          ],
        ),
        ),
      ),
    );
  }

  String _marsDifficulty(int stage) {
    if (stage <= 1) return 'VERY EASY';
    if (stage <= 3) return 'EASY';
    if (stage <= 5) return 'MEDIUM';
    if (stage == 6) return 'MEDIUM-HARD';
    if (stage == 7) return 'HARD';
    return 'FINAL CHALLENGE';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.planet.mechanic == PuzzleMechanic.shapeMatch) {
      return _buildMarsScreen();
    }
    final primaryColor = widget.planet.gradientColors.first;
    final secondaryColor = widget.planet.gradientColors.length > 1
        ? widget.planet.gradientColors[1]
        : primaryColor;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.2,
            colors: [
              secondaryColor.withValues(alpha: 0.55),
              AppColors.midnightNavy,
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 520;

              return Container(
                margin: EdgeInsets.symmetric(
                  horizontal: isCompact ? 8 : 16,
                  vertical: isCompact ? 6 : 8,
                ),
                padding: EdgeInsets.all(isCompact ? 9 : 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      primaryColor.withValues(alpha: 0.25),
                      AppColors.secondaryNavy.withValues(alpha: 0.95),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: primaryColor, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: widget.planet.glowColor.withValues(alpha: 0.35),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // TOP CARD HEADER
                    Row(
                      children: [
                        ArcadeButton(
                          padding: const EdgeInsets.all(7),
                          borderRadius: 14,
                          onTap: () => Navigator.of(context).pop(),
                          child: const Icon(Icons.arrow_back_rounded, size: 18),
                        ),
                        const SizedBox(width: 8),
                        CircleAvatar(
                          radius: isCompact ? 15 : 18,
                          backgroundColor: secondaryColor,
                          child: Icon(
                            widget.planet.emblem,
                            color: Colors.white,
                            size: isCompact ? 17 : 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${widget.planet.name} Planet',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isCompact ? 13 : 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Level ${widget.stage} ',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.cloudWhite,
                                    ),
                                  ),
                                  ...List.generate(
                                    3,
                                    (i) => Icon(
                                      Icons.star_rounded,
                                      size: 15,
                                      color: _solved
                                          ? AppColors.royalGold
                                          : AppColors.royalGold
                                              .withValues(alpha: 0.38),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AnimatedBuilder(
                            animation: GameState.instance,
                            builder: (_, __) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black45,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.royalGold),
                              ),
                              child: Text(
                                '💡 ${GameState.instance.hints}   🪙 ${GameState.instance.coins}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // PUZZLE STAGE AREA
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: SizedBox(
                                    width: isCompact ? 340 : 480,
                                    height: isCompact ? 230 : 270,
                                    child: _buildPuzzleBody(),
                                  ),
                                ),
                              ),
                            ),
                            if (_solved)
                              SingleChildScrollView(
                                padding: const EdgeInsets.all(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0B1026)
                                        .withValues(alpha: 0.94),
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: AppColors.royalGold,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.star_rounded,
                                            color: AppColors.royalGold,
                                            size: 30,
                                          ),
                                          Icon(
                                            Icons.star_rounded,
                                            color: AppColors.royalGold,
                                            size: 38,
                                          ),
                                          Icon(
                                            Icons.star_rounded,
                                            color: AppColors.royalGold,
                                            size: 30,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'STAGE CLEARED!',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.success,
                                        ),
                                      ),
                                      const Text(
                                        '+120 Coins  •  +10 Gems',
                                        style: TextStyle(
                                          color: AppColors.royalGold,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      ArcadeButton(
                                        gradient: const [
                                          AppColors.playGreenTop,
                                          AppColors.playGreenBot,
                                        ],
                                        borderColor: Colors.white,
                                        onTap: _goNext,
                                        child: Text(
                                          widget.stage < 8
                                              ? 'Next Level ▶'
                                              : 'Back to Planet Map',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 6),

                    // WOODEN OBJECTIVE BANNER
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.woodLight, AppColors.woodDark],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.royalGold,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        widget.planet.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFFEF08A),
                        ),
                      ),
                    ),

                    const SizedBox(height: 6),

                    // HINT / RESET / NEXT CONTROLS
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ArcadeButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            onTap: _triggerHint,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.lightbulb_rounded,
                                  color: AppColors.royalGold,
                                  size: 18,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Hint',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ArcadeButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            onTap: _triggerReset,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.refresh_rounded,
                                  color: Color(0xFF38BDF8),
                                  size: 18,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Reset',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ArcadeButton(
                            gradient: _solved
                                ? const [
                                    AppColors.playGreenTop,
                                    AppColors.playGreenBot,
                                  ]
                                : const [Color(0xFF2B6CB0), Color(0xFF132D63)],
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            onTap: _goNext,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  color: AppColors.royalGold,
                                  size: 18,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Next',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}