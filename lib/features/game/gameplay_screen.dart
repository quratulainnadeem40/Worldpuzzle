import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:world_puzzle/core/errors/puzzle_contracts.dart';
import 'package:world_puzzle/features/game/flame_game/world_puzzle_game.dart';
import 'package:world_puzzle/features/puzzles/core/puzzle_controller.dart';
import 'package:world_puzzle/features/worlds/domain/progression_controller.dart';
import 'package:world_puzzle/features/worlds/domain/world_level_model.dart';
import '../../app/router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';


class GameplayScreen extends ConsumerStatefulWidget {
  final String levelId;

  const GameplayScreen({super.key, required this.levelId});

  @override
  ConsumerState<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends ConsumerState<GameplayScreen>
    with WidgetsBindingObserver {
  late LevelDefinition _level;
  late CrystalResonanceController _controller;
  late WorldPuzzleGame _game;
  PuzzleResult? _solvedResult;
  String? _feedbackText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _level = SeedCatalog.levelById(widget.levelId) ??
        SeedCatalog.crystalHavenLevels.first;
    _initPuzzleAndGame();
  }

  void _initPuzzleAndGame() {
    _solvedResult = null;
    _feedbackText =
        'Tap crystals in sequence: ${_level.sequence.map((i) => '#${i + 1}').join(' -> ')}';
    _controller = CrystalResonanceController(level: _level)..start();
    _game = WorldPuzzleGame(
      controller: _controller,
      onCrystalTapped: (_) {
        if (!mounted) return;
        setState(() {
          if (_controller.status == CrystalPuzzleStatus.wrongInput) {
            _feedbackText = 'Sequence mismatch! Reset to step 1.';
          } else {
            _feedbackText =
                'Step ${_controller.inputIndex} / ${_level.sequence.length}';
          }
        });
      },
      onSolved: (result) async {
        await ref.read(progressionProvider.notifier).completeLevel(
              level: _level,
              result: result,
            );
        if (!mounted) return;
        setState(() {
          _solvedResult = result;
          _feedbackText = 'Level Solved!';
        });
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _game.setGamePaused(true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _showPauseDialog() async {
    _game.setGamePaused(true);
    final action = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Game Paused'),
        content: const Text('Choose an action to continue or exit level.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'resume'),
            child: const Text('Resume'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'restart'),
            child: const Text('Restart'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'exit'),
            child: const Text(
              'Exit to Map',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (action == 'restart') {
      setState(_initPuzzleAndGame);
    } else if (action == 'exit') {
      context.go(AppRoutes.levelMap);
    } else {
      _game.setGamePaused(false);
    }
  }

  void _showHintDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Crystal Hint'),
        content: Text(_controller.currentHint()),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got It'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nextId = SeedCatalog.nextLevelIdFor(_level.levelId);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _solvedResult == null) {
          _showPauseDialog();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.secondaryNavy,
          automaticallyImplyLeading: false,
          title: Text('L${_level.number}: ${_level.title}'),
          actions: [
            IconButton(
              icon: const Icon(Icons.lightbulb_outline),
              tooltip: 'Hint',
              onPressed: _showHintDialog,
            ),
            IconButton(
              icon: const Icon(Icons.pause),
              tooltip: 'Pause',
              onPressed: _showPauseDialog,
            ),
          ],
        ),
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: GameWidget(game: _game),
              ),
              Positioned(
                top: AppSpacing.md,
                left: AppSpacing.md,
                right: AppSpacing.md,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Text(
                      _feedbackText ?? _level.objective,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.cloudWhite),
                    ),
                  ),
                ),
              ),
              if (_solvedResult != null)
                Positioned.fill(
                  child: Container(
                    color: AppColors.midnightNavy.withValues(alpha: 0.88),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Center(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Level Cleared!',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.success,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Stars: ${_solvedResult!.stars}/3 • XP: +${_solvedResult!.xp} • Moves: ${_solvedResult!.moves}',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              if (nextId != null)
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      context.go('${AppRoutes.gameplay}/$nextId');
                                    },
                                    child: const Text('Next Level'),
                                  ),
                                ),
                              const SizedBox(height: AppSpacing.sm),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: () =>
                                      setState(_initPuzzleAndGame),
                                  child: const Text('Replay'),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              TextButton(
                                onPressed: () => context.go(AppRoutes.levelMap),
                                child: const Text('Back to Level Map'),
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
    );
  }
}