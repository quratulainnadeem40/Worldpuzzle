import 'dart:async';
import 'dart:convert';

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
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

class GameplayScreen extends StatefulWidget {
  final PlanetConfig planet;
  final int stage;
  final ValueChanged<PlanetConfig>? onNextPlanet;

  const GameplayScreen({
    super.key,
    required this.planet,
    required this.stage,
    this.onNextPlanet,
  });

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen>
    with WidgetsBindingObserver {
  static const int _hintCoinPrice = kDefaultHintCoinCost;

  int _resetSeed = 0;
  int _hintTrigger = 0;
  bool _solved = false;
  bool _showCompletionOverlay = false;
  bool _completionProcessed = false;
  bool _hintRequestInFlight = false;
  bool _milestoneClaimInFlight = false;
  bool _crystalHintPending = false;
  bool _jungleEditing = false;
  bool _isNavigating = false;
  int _rewardCoins = 0;
  int _rewardGems = 0;
  int _mistakes = 0;
  int _starsEarned = 0;
  bool _milestoneRewardGranted = false;
  final Stopwatch _levelStopwatch = Stopwatch();
  int _attempts = 0;
  int _hintUses = 0;
  int _freeHintsLeft = kFreeHintsPerGame;
  int _elapsedBeforeResume = 0;
  Map<String, dynamic> _puzzleState = {};
  bool _restoreCompletedLevel = false;

  @override
  void initState() {
    super.initState();
    unawaited(AudioManager.instance.playPlanetMusic(widget.planet.id));
    WidgetsBinding.instance.addObserver(this);
    final state = GameState.instance;
    if (state.isInitialized) {
      final saved = state.activeGameplay;
      final resume = saved != null &&
          saved['planetId'] == widget.planet.id &&
          saved['stage'] == widget.stage;
      if (resume) {
        _mistakes = (saved['mistakes'] as int?) ?? 0;
        _attempts = (saved['attempts'] as int?) ?? 1;
        _hintUses = (saved['hintUses'] as int?) ?? 0;
        final savedFreeHints = saved['freeHintsLeft'];
        _freeHintsLeft = savedFreeHints is int
            ? savedFreeHints.clamp(0, kFreeHintsPerGame)
            : (kFreeHintsPerGame - _hintUses).clamp(0, kFreeHintsPerGame);
        _elapsedBeforeResume = (saved['elapsedMilliseconds'] as int?) ?? 0;
        final puzzleState = saved['puzzleState'];
        if (puzzleState is Map<String, dynamic>) {
          _puzzleState = Map<String, dynamic>.from(puzzleState);
        }
        _restoreCompletedLevel =
            saved['completionProcessed'] == true || _savedPuzzleIsComplete;
        state.prepareGameSession(
          planetId: widget.planet.id,
          stage: widget.stage,
          restoredFreeHints: _freeHintsLeft,
          forceReset: false,
          notify: false,
        );
      } else {
        _attempts = 1;
        _freeHintsLeft = kFreeHintsPerGame;
        state.prepareGameSession(
          planetId: widget.planet.id,
          stage: widget.stage,
          restoredFreeHints: kFreeHintsPerGame,
          forceReset: true,
          notify: false,
        );
      }
      if (state.levelConfiguration(widget.planet.id, widget.stage) == null) {
        final configuration =
            widget.planet.mechanic == PuzzleMechanic.shapeMatch
                ? marsLevelConfigurationJson(widget.stage)
                : jsonEncode({
                    'levelId': '${widget.planet.id}-${widget.stage}',
                    'planetId': widget.planet.id,
                    'stage': widget.stage,
                    'mechanic': widget.planet.mechanic.name,
                    'seed': widget.planet.id * 1000003 + widget.stage * 104729,
                    'difficulty': difficultyLabelForStage(widget.stage),
                  });
        unawaited(
          state.saveLevelConfiguration(
            widget.planet.id,
            widget.stage,
            configuration,
          ),
        );
      }
      _levelStopwatch.start();
      if (!resume) {
        unawaited(
          state.recordAnalyticsEvent(
            event: 'level_opened',
            planetId: widget.planet.id,
            stage: widget.stage,
            difficulty: difficultyLabelForStage(widget.stage),
          ),
        );
        unawaited(
          state.recordAnalyticsEvent(
            event: 'level_started',
            planetId: widget.planet.id,
            stage: widget.stage,
            difficulty: difficultyLabelForStage(widget.stage),
            details: {'attempt': _attempts},
          ),
        );
      }
      _saveProgress();
      if (_restoreCompletedLevel) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleSolved();
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _saveProgress();
    }
  }

  void _saveProgress() {
    final state = GameState.instance;
    if (!state.isInitialized) return;
    unawaited(
      state.saveGameplayProgress({
        'planetId': widget.planet.id,
        'stage': widget.stage,
        'mistakes': _mistakes,
        'attempts': _attempts,
        'hintUses': _hintUses,
        'freeHintsLeft': _freeHintsLeft,
        'elapsedMilliseconds':
            _elapsedBeforeResume + _levelStopwatch.elapsedMilliseconds,
        'completionProcessed': _completionProcessed,
        'puzzleState': _puzzleState,
      }),
    );
  }

  void _handlePuzzleStateChanged(Map<String, dynamic> puzzleState) {
    _puzzleState = puzzleState;
    _saveProgress();
  }

  bool get _savedPuzzleIsComplete {
    if (widget.planet.mechanic == PuzzleMechanic.symbols &&
        _puzzleState['spellActivated'] == true) {
      return true;
    }
    if (widget.planet.mechanic != PuzzleMechanic.crystalSlide) {
      return _puzzleState['completed'] == true;
    }
    if (widget.stage == 8) return _puzzleState['completed'] == true;
    final stageState = _puzzleState['state'];
    return stageState is Map && stageState['completed'] == true;
  }

  Future<void> _handleSolved() async {
    if (_completionProcessed || !mounted) return;
    _completionProcessed = true;
    _jungleEditing = false;
    _saveProgress();

    final revealEarthPicture = widget.planet.mechanic == PuzzleMechanic.jigsaw;
    if (revealEarthPicture) {
      setState(() => _solved = true);
    }

    final state = GameState.instance;
    final starsEarned = starsForMistakes(_mistakes);
    final wasNextPlanetUnlocked = widget.planet.id < kLastProgressionPlanetId &&
        state.isPlanetUnlocked(widget.planet.id + 1);
    final previouslyUnlockedAchievements =
        Set<String>.of(state.unlockedAchievements);
    final reward = await state.recordStageWin(
      widget.planet.id,
      widget.stage,
      starsEarned,
    );
    if (state.unlockedAchievements
        .difference(previouslyUnlockedAchievements)
        .isNotEmpty) {
      unawaited(FeedbackService.achievementUnlock());
    }
    final completionDuration =
        _elapsedBeforeResume + _levelStopwatch.elapsedMilliseconds;
    unawaited(
      state.recordAnalyticsEvent(
        event: 'level_completed',
        planetId: widget.planet.id,
        stage: widget.stage,
        difficulty: difficultyLabelForStage(widget.stage),
        durationMilliseconds: completionDuration,
        details: {
          'attempts': _attempts,
          'hintsUsed': _hintUses,
          'stars': starsEarned,
          'mistakes': _mistakes,
          'coinsRewarded': reward.coins,
          'gemsRewarded': reward.gems,
        },
      ),
    );
    if (!wasNextPlanetUnlocked &&
        widget.planet.id < kLastProgressionPlanetId &&
        state.isPlanetUnlocked(widget.planet.id + 1)) {
      unawaited(FeedbackService.levelUnlock());
      unawaited(
        state.recordAnalyticsEvent(
          event: 'planet_unlocked',
          planetId: widget.planet.id + 1,
          stage: widget.stage,
        ),
      );
    }
    if (!mounted) return;

    setState(() {
      _rewardCoins = reward.coins;
      _rewardGems = reward.gems;
      _starsEarned = starsEarned;
      _milestoneRewardGranted = false;
      _solved = true;
      _showCompletionOverlay = !revealEarthPicture;
    });
    if (reward.coins > 0) {
      await FeedbackService.coin();
    }
    if (reward.gems > 0) {
      await FeedbackService.gem();
    }
    if (starsEarned > 0) {
      await FeedbackService.star();
    }
    await FeedbackService.levelComplete();

    if (revealEarthPicture) {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (!mounted) return;
      setState(() => _showCompletionOverlay = true);
    }
  }

  void _recordMistake() {
    if (!mounted || _completionProcessed) return;
    setState(() => _mistakes++);
    _saveProgress();
  }

  Future<void> _collectMilestoneReward() async {
    if (_milestoneClaimInFlight || _milestoneRewardGranted) return;
    setState(() => _milestoneClaimInFlight = true);
    try {
      final claimed = await GameState.instance.claimPlanetMilestoneReward(
        widget.planet.id,
      );
      if (!mounted) return;
      if (!claimed) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This milestone reward was already collected.'),
          ),
        );
        return;
      }
      setState(() {
        _milestoneRewardGranted = true;
        _rewardCoins += kPlanetMilestoneRewardCoins;
      });
      unawaited(
        GameState.instance.recordAnalyticsEvent(
          event: 'milestone_reward_claimed',
          planetId: widget.planet.id,
          stage: widget.stage,
          details: {'coins': kPlanetMilestoneRewardCoins},
        ),
      );
      await FeedbackService.coin();
      await FeedbackService.success();
    } finally {
      if (mounted) setState(() => _milestoneClaimInFlight = false);
    }
  }

  bool _canRequestHint() {
    if (_jungleEditing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Disconnect a path before using a hint.')),
      );
      return false;
    }
    if (_solved ||
        _completionProcessed ||
        _hintRequestInFlight ||
        (widget.planet.mechanic == PuzzleMechanic.crystalSlide &&
            _crystalHintPending)) {
      return false;
    }
    return true;
  }

  Future<void> _applyGrantedHint() async {
    if (_solved || _completionProcessed) return;
    _hintUses++;
    unawaited(
      GameState.instance.recordAnalyticsEvent(
        event: 'hint_used',
        planetId: widget.planet.id,
        stage: widget.stage,
        difficulty: difficultyLabelForStage(widget.stage),
        details: {'hintNumber': _hintUses},
      ),
    );
    await FeedbackService.hint();
    if (!mounted) return;
    setState(() {
      if (widget.planet.mechanic == PuzzleMechanic.crystalSlide) {
        _crystalHintPending = true;
      }
      _hintTrigger++;
    });
    _saveProgress();
  }

  Future<void> _triggerHint() async {
    if (!_canRequestHint()) return;
    if (_freeHintsLeft <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'All 3 free hints used. Tap BUY below the hint icon to buy with coins.',
          ),
        ),
      );
      return;
    }

    setState(() => _hintRequestInFlight = true);
    try {
      final consumed = await GameState.instance.consumeGameFreeHint();
      if (!mounted || !consumed) return;
      setState(() {
        _freeHintsLeft = GameState.instance.gameFreeHintsRemaining;
      });
      _saveProgress();
      await _applyGrantedHint();
    } finally {
      if (mounted) setState(() => _hintRequestInFlight = false);
    }
  }

  Future<void> _buyHint() async {
    if (!_canRequestHint()) return;
    final state = GameState.instance;
    if (state.coins < _hintCoinPrice) {
      await FeedbackService.error();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Insufficient coins! You have ${state.coins} coins, but $_hintCoinPrice coins are required.',
          ),
        ),
      );
      return;
    }

    setState(() => _hintRequestInFlight = true);
    try {
      final purchased = await state.buyHintWithCoins(coinCost: _hintCoinPrice);
      if (!mounted) return;
      if (!purchased) {
        await FeedbackService.error();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Insufficient coins! You have ${state.coins} coins, but $_hintCoinPrice coins are required.',
            ),
          ),
        );
        return;
      }
      await FeedbackService.coin();
      await _applyGrantedHint();
    } finally {
      if (mounted) setState(() => _hintRequestInFlight = false);
    }
  }

  Widget _buildBuyHintButton(int coins) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Balance: $coins coins',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 3),
        SizedBox(
          height: 26,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: _buyHint,
            child: const Text(
              'BUY • $_hintCoinPrice',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _triggerReset() {
    if (_solved || _completionProcessed || _hintRequestInFlight) return;
    FeedbackService.tap();
    _attempts++;
    _hintUses = 0;
    _freeHintsLeft = kFreeHintsPerGame;
    GameState.instance.prepareGameSession(
      planetId: widget.planet.id,
      stage: widget.stage,
      restoredFreeHints: kFreeHintsPerGame,
      forceReset: true,
    );
    _elapsedBeforeResume = 0;
    _levelStopwatch
      ..reset()
      ..start();
    unawaited(
      GameState.instance.recordAnalyticsEvent(
        event: 'level_started',
        planetId: widget.planet.id,
        stage: widget.stage,
        difficulty: difficultyLabelForStage(widget.stage),
        details: {'attempt': _attempts, 'replay': true},
      ),
    );
    setState(() {
      _solved = false;
      _mistakes = 0;
      _starsEarned = 0;
      _crystalHintPending = false;
      _jungleEditing = false;
      _showCompletionOverlay = false;
      _completionProcessed = false;
      _resetSeed++;
      _puzzleState = {};
    });
    _saveProgress();
  }

  void _goNext() {
    if (!_solved || !_completionProcessed || _isNavigating) {
      FeedbackService.error();
      if (!_completionProcessed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Solve the current puzzle first to unlock Next!'),
            duration: Duration(seconds: 1),
          ),
        );
      }
      return;
    }
    _isNavigating = true;
    FeedbackService.tap();
    final finalStage = !planetSupportsUnlimitedLevels(widget.planet.id) &&
        widget.stage == kDefaultPlanetLevelCount;
    if (!finalStage) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GameplayScreen(
            planet: widget.planet,
            stage: widget.stage + 1,
            onNextPlanet: widget.onNextPlanet,
          ),
        ),
      );
    } else {
      final nextPlanet = GameState.instance.nextPlanetAfter(widget.planet.id);
      if (nextPlanet != null && widget.onNextPlanet != null) {
        widget.onNextPlanet!(nextPlanet);
      } else {
        Navigator.of(context).pop();
      }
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
          onMistake: _recordMistake,
          onSolved: _handleSolved,
          initialState: _puzzleState,
          onStateChanged: _handlePuzzleStateChanged,
        );
      case PuzzleMechanic.shapeMatch:
        return ShapeMatchWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onMistake: _recordMistake,
          onSolved: _handleSolved,
          initialState: _puzzleState,
          onStateChanged: _handlePuzzleStateChanged,
        );
      case PuzzleMechanic.maze:
        return MazePuzzleWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onMistake: _recordMistake,
          onSolved: _handleSolved,
          initialState: _puzzleState,
          onStateChanged: _handlePuzzleStateChanged,
        );
      case PuzzleMechanic.math:
        return MathPuzzleWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onMistake: _recordMistake,
          onSolved: _handleSolved,
          initialState: _puzzleState,
          onStateChanged: _handlePuzzleStateChanged,
        );
      case PuzzleMechanic.symbols:
        return MagicSymbolsWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onMistake: _recordMistake,
          onSolved: _handleSolved,
          initialState: _puzzleState,
          onStateChanged: _handlePuzzleStateChanged,
        );
      case PuzzleMechanic.junglePath:
        return JunglePathWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onMistake: _recordMistake,
          onSolved: _handleSolved,
          onPathDisconnected: _handleJunglePathDisconnected,
          initialState: _puzzleState,
          onStateChanged: _handlePuzzleStateChanged,
        );
      case PuzzleMechanic.galaxyNumber:
        return GalaxyNumberWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onMistake: _recordMistake,
          onSolved: _handleSolved,
          initialState: _puzzleState,
          onStateChanged: _handlePuzzleStateChanged,
        );
      case PuzzleMechanic.crystalSlide:
        return CrystalSlideWidget(
          key: key,
          stage: widget.stage,
          hintTrigger: _hintTrigger,
          onMistake: _recordMistake,
          onSolved: _handleSolved,
          initialState: _puzzleState,
          onStateChanged: _handlePuzzleStateChanged,
          onHintProgress: () {
            if (_crystalHintPending && mounted) {
              setState(() => _crystalHintPending = false);
            }
          },
        );
    }
  }

  void _editJungleConnections() {
    if (!mounted || widget.planet.mechanic != PuzzleMechanic.junglePath) return;
    setState(() {
      _solved = false;
      _completionProcessed = false;
      _jungleEditing = true;
      _showCompletionOverlay = false;
      _rewardCoins = 0;
      _rewardGems = 0;
    });
  }

  void _handleJunglePathDisconnected() {
    if (!mounted || !_jungleEditing) return;
    setState(() => _jungleEditing = false);
  }

  Widget _buildMarsScreen() {
    const primary = Color(0xFFFF8B55);
    const secondary = Color(0xFFB83B45);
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
              final compact =
                  constraints.maxHeight < 690 || constraints.maxWidth < 360;
              return Padding(
                padding: EdgeInsets.fromLTRB(compact ? 10 : 16,
                    compact ? 8 : 12, compact ? 10 : 16, compact ? 8 : 12),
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
                            child: IgnorePointer(
                              ignoring: _hintRequestInFlight,
                              child: ShapeMatchWidget(
                                key: ValueKey(
                                  'mars_${widget.stage}_$_resetSeed',
                                ),
                                stage: widget.stage,
                                hintTrigger: _hintTrigger,
                                onMistake: _recordMistake,
                                onSolved: _handleSolved,
                                initialState: _puzzleState,
                                onStateChanged: _handlePuzzleStateChanged,
                              ),
                            ),
                          ),
                          if (_showCompletionOverlay)
                            _buildCompletionOverlay(compact),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 8 : 12),
                    if (!_solved) _buildMarsControls(compact),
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
            boxShadow: [
              BoxShadow(color: primary.withValues(alpha: .35), blurRadius: 12)
            ],
          ),
          child:
              const Icon(Icons.public_rounded, color: Colors.white, size: 24),
        ),
        SizedBox(width: compact ? 8 : 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MARS PLANET',
                  style: TextStyle(
                      fontSize: compact ? 14 : 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                      color: Colors.white)),
              Text('Level ${widget.stage}  •  ${_marsDifficulty(widget.stage)}',
                  style: TextStyle(
                      fontSize: compact ? 10 : 11,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFFFD29A))),
            ],
          ),
        ),
        AnimatedBuilder(
          animation: GameState.instance,
          builder: (_, __) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _marsWalletPill(
                Icons.monetization_on_rounded,
                GameState.instance.coins,
                compact,
                const Color(0xFFFFC857),
              ),
              const SizedBox(width: 5),
              _marsWalletPill(
                Icons.diamond_rounded,
                GameState.instance.gems,
                compact,
                const Color(0xFF91D8FF),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _marsWalletPill(
    IconData icon,
    int value,
    bool compact,
    Color color,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 9, vertical: compact ? 6 : 8),
      decoration: BoxDecoration(
        color: const Color(0xFF10162B).withValues(alpha: .9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: .65)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 14, color: color),
          const SizedBox(width: 4),
          Text(
            '$value',
            style: TextStyle(
              fontSize: compact ? 9 : 11,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarsLevelProgress(bool compact) {
    final completedStages =
        GameState.instance.getPlanetCompletedStages(kMarsPlanetId);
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
          Text('MISSION',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: .75),
                  fontSize: compact ? 9 : 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .8)),
          const SizedBox(width: 9),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value:
                    (completedStages / planetUnlockRequirement(kMarsPlanetId))
                        .clamp(0.0, 1.0),
                minHeight: compact ? 6 : 8,
                backgroundColor: Colors.white.withValues(alpha: .12),
                valueColor: const AlwaysStoppedAnimation(Color(0xFFFFA45B)),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Text('$completedStages/${planetUnlockRequirement(kMarsPlanetId)}',
              style: const TextStyle(
                  color: Color(0xFFFFD27A),
                  fontWeight: FontWeight.w900,
                  fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildCompletionOverlay(bool compact) {
    final primary = widget.planet.gradientColors.first;
    final secondary = widget.planet.gradientColors.length > 1
        ? widget.planet.gradientColors[1]
        : primary;
    final isFinalLevel = !planetSupportsUnlimitedLevels(widget.planet.id) &&
        widget.stage == kDefaultPlanetLevelCount;
    final isMilestone = widget.planet.id <= kLastProgressionPlanetId &&
        widget.stage == kPlanetUnlockStageRequirement;
    final unlockedPlanet =
        isMilestone && widget.planet.id < kLastProgressionPlanetId
            ? GameState.instance.nextPlanetAfter(widget.planet.id)
            : null;
    final canAdvancePlanet =
        unlockedPlanet != null && widget.onNextPlanet != null;
    final regularRewardCoins = _rewardCoins -
        (_milestoneRewardGranted ? kPlanetMilestoneRewardCoins : 0);
    final appreciation = switch (_starsEarned) {
      3 =>
        'Amazing Work! Excellent performance. You completed this level with great accuracy!',
      2 => 'Good Job! You did well. Keep improving your performance!',
      _ =>
        'Level Completed! Keep practicing and try to improve your score next time!',
    };

    return Positioned.fill(
      child: Material(
        color: const Color(0xD9080C1A),
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(compact ? 14 : 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.84, end: 1),
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 18 : 24,
                    vertical: compact ? 18 : 24,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        secondary.withValues(alpha: .98),
                        AppColors.midnightNavy,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: primary, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: widget.planet.glowColor.withValues(alpha: .42),
                        blurRadius: 28,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isFinalLevel || isMilestone
                            ? Icons.emoji_events_rounded
                            : Icons.celebration_rounded,
                        color: AppColors.royalGold,
                        size: compact ? 38 : 46,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        isMilestone
                            ? 'LEVEL COMPLETED!'
                            : isFinalLevel
                                ? 'PLANET COMPLETE!'
                                : 'LEVEL COMPLETED!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.success,
                          fontSize: compact ? 19 : 23,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.planet.name} • LEVEL ${widget.stage}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.cloudWhite,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: compact ? 10 : 14),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(
                          _starsEarned,
                          (index) => Icon(
                            Icons.star_rounded,
                            color: AppColors.royalGold,
                            size: compact ? 30 : 36,
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'Total mistakes: $_mistakes',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        appreciation,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        unlockedPlanet != null
                            ? '${unlockedPlanet.name} is unlocked! Collect your reward and continue ${widget.planet.name}.'
                            : isMilestone
                                ? 'Milestone reached! Collect your reward and keep exploring.'
                                : canAdvancePlanet
                                    ? 'Amazing work! ${unlockedPlanet.name} is now unlocked.'
                                    : isFinalLevel
                                        ? 'Amazing work, explorer! You finished all ${planetUnlockRequirement(widget.planet.id)} levels.'
                                        : 'Amazing work! Your next challenge is ready.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (isMilestone) ...[
                        if (unlockedPlanet != null)
                          _buildPlanetReveal(unlockedPlanet, compact),
                        SizedBox(height: compact ? 10 : 14),
                        _buildMarsMilestoneReward(compact),
                      ],
                      SizedBox(height: compact ? 9 : 12),
                      Text(
                        regularRewardCoins > 0 || _rewardGems > 0
                            ? '+$regularRewardCoins Coins'
                                '${_rewardGems > 0 ? '  •  +$_rewardGems Diamonds' : ''}'
                            : 'First-clear rewards already collected.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.royalGold,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: compact ? 12 : 16),
                      if (widget.planet.mechanic ==
                          PuzzleMechanic.junglePath) ...[
                        ArcadeButton(
                          gradient: const [
                            Color(0xFF658B46),
                            Color(0xFF355C38),
                          ],
                          borderColor: const Color(0xFFB7EB62),
                          onTap: _editJungleConnections,
                          child: const Text(
                            'EDIT CONNECTIONS',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (unlockedPlanet != null && isMilestone) ...[
                        ArcadeButton(
                          gradient: const [
                            AppColors.playGreenTop,
                            AppColors.playGreenBot,
                          ],
                          borderColor: Colors.white,
                          onTap: () => _openUnlockedPlanet(unlockedPlanet),
                          child: Text(
                            'OPEN ${unlockedPlanet.name.toUpperCase()}  ▶',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: compact ? 13 : 15,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ArcadeButton(
                          gradient: const [
                            Color(0xFF70412F),
                            Color(0xFF3F2531),
                          ],
                          borderColor: const Color(0xFFFFB36F),
                          onTap: _goNext,
                          child: Text(
                            'CONTINUE ${widget.planet.name.toUpperCase()}  ▶',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: compact ? 12 : 14,
                            ),
                          ),
                        ),
                      ] else if (isMilestone)
                        ArcadeButton(
                          gradient: const [
                            AppColors.playGreenTop,
                            AppColors.playGreenBot,
                          ],
                          borderColor: Colors.white,
                          onTap: _goNext,
                          child: Text(
                            'CONTINUE ${widget.planet.name.toUpperCase()}  ▶',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: compact ? 13 : 15,
                            ),
                          ),
                        )
                      else
                        ArcadeButton(
                          gradient: const [
                            AppColors.playGreenTop,
                            AppColors.playGreenBot,
                          ],
                          borderColor: Colors.white,
                          onTap: _goNext,
                          child: Text(
                            canAdvancePlanet
                                ? 'NEXT PLANET  ▶'
                                : isFinalLevel
                                    ? 'BACK TO PLANET MAP'
                                    : 'NEXT LEVEL  ▶',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: compact ? 13 : 15,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMarsMilestoneReward(bool compact) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF30233B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.royalGold.withValues(alpha: .8)),
        boxShadow: [
          BoxShadow(
            color: AppColors.royalGold.withValues(alpha: .16),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'LEVEL 15 SPECIAL REWARD',
            style: TextStyle(
              color: AppColors.royalGold,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: .7,
            ),
          ),
          const SizedBox(height: 5),
          if (_milestoneRewardGranted)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutBack,
              builder: (context, progress, _) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform.scale(
                    scale: .65 + progress * .35,
                    child: const Icon(
                      Icons.monetization_on_rounded,
                      color: Color(0xFFFFC857),
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '+${_formatCoins((kPlanetMilestoneRewardCoins * progress).round())} COINS',
                    style: const TextStyle(
                      color: Color(0xFFFFD978),
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            )
          else if (GameState.instance.claimedRewards
              .contains(planetMilestoneRewardId(widget.planet.id)))
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.monetization_on_rounded,
                  color: Color(0xFFFFC857),
                  size: 23,
                ),
                SizedBox(width: 7),
                Text(
                  '1,500 COINS • ALREADY CLAIMED',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFFFD978),
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            )
          else
            ArcadeButton(
              gradient: const [
                Color(0xFFFFD978),
                Color(0xFFCE8A14),
              ],
              borderColor: Colors.white,
              onTap: _collectMilestoneReward,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.card_giftcard_rounded,
                      color: Color(0xFF4A2B05),
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _milestoneClaimInFlight
                          ? 'COLLECTING...'
                          : 'COLLECT REWARD • 1,500 COINS',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF4A2B05),
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlanetReveal(PlanetConfig planet, bool compact) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 12 : 15,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF101A3A), Color(0xFF241744), Color(0xFF101A3A)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: planet.glowColor.withValues(alpha: .75)),
        boxShadow: [
          BoxShadow(
            color: planet.glowColor.withValues(alpha: .18),
            blurRadius: 18,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'NEW PLANET UNLOCKED',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: planet.glowColor,
              fontSize: compact ? 12 : 14,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: .55, end: 1),
            duration: const Duration(milliseconds: 850),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Container(
              width: compact ? 56 : 66,
              height: compact ? 56 : 66,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: planet.gradientColors,
                ),
                border: Border.all(color: Colors.white.withValues(alpha: .8)),
                boxShadow: [
                  BoxShadow(
                    color: planet.glowColor.withValues(alpha: .55),
                    blurRadius: 22,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                planet.emblem,
                color: Colors.white,
                size: compact ? 31 : 37,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Welcome to Planet ${planet.id} - ${planet.name}!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  String _formatCoins(int amount) {
    return amount.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => ',',
        );
  }

  void _openUnlockedPlanet(PlanetConfig planet) {
    if (!_solved || !_completionProcessed || _isNavigating) return;
    _isNavigating = true;
    FeedbackService.tap();
    if (widget.onNextPlanet != null) {
      widget.onNextPlanet!(planet);
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => GameplayScreen(planet: planet, stage: 1),
      ),
    );
  }

  Widget _buildMarsControls(bool compact) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final coins = GameState.instance.coins;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _marsActionButton(
                        'HINT ($_freeHintsLeft)',
                        Icons.lightbulb_rounded,
                        const Color(0xFFFFC857),
                        _triggerHint,
                        compact,
                      ),
                      if (_freeHintsLeft == 0) ...[
                        const SizedBox(height: 4),
                        _buildBuyHintButton(coins),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: compact ? 7 : 10),
                Expanded(
                  child: _marsActionButton(
                    'RESET',
                    Icons.refresh_rounded,
                    const Color(0xFF68D9FF),
                    _triggerReset,
                    compact,
                  ),
                ),
                SizedBox(width: compact ? 7 : 10),
                Expanded(
                  child: _marsActionButton(
                    'NEXT',
                    Icons.arrow_forward_rounded,
                    _solved ? const Color(0xFF79E5A8) : const Color(0xFF77819E),
                    _goNext,
                    compact,
                    enabled: _solved,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _marsActionButton(String label, IconData icon, Color color,
      VoidCallback action, bool compact,
      {bool enabled = true}) {
    return IgnorePointer(
      ignoring: !enabled,
      child: Opacity(
        opacity: enabled || label != 'NEXT' ? 1 : .55,
        child: ArcadeButton(
          padding:
              EdgeInsets.symmetric(vertical: compact ? 9 : 12, horizontal: 4),
          borderRadius: 15,
          gradient: [
            color.withValues(alpha: .28),
            color.withValues(alpha: .12)
          ],
          borderColor: color.withValues(alpha: .85),
          onTap: action,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: compact ? 17 : 19),
              const SizedBox(width: 5),
              Text(label,
                  style: TextStyle(
                      fontSize: compact ? 10 : 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }

  String _marsDifficulty(int stage) {
    return marsDifficultyForStage(stage);
  }

  Widget _walletValue(IconData icon, int value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 13),
        const SizedBox(width: 3),
        Text(
          '$value',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _saveProgress();
    _levelStopwatch.stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = GameState.instance;
    if (!state.isStageUnlocked(widget.planet.id, widget.stage)) {
      return _buildLockedAccessScreen(
        planetUnlocked: state.isPlanetUnlocked(widget.planet.id),
      );
    }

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
              final isCompact =
                  constraints.maxWidth < 520 || constraints.maxHeight < 500;
              final narrowHeader = constraints.maxWidth < 360;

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
                                  if (!narrowHeader)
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
                        SizedBox(
                          width: narrowHeader ? 90 : (isCompact ? 128 : 150),
                          child: FittedBox(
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
                                  border:
                                      Border.all(color: AppColors.royalGold),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _walletValue(
                                      Icons.lightbulb_rounded,
                                      _freeHintsLeft,
                                      AppColors.royalGold,
                                    ),
                                    const SizedBox(width: 8),
                                    _walletValue(
                                      Icons.monetization_on_rounded,
                                      GameState.instance.coins,
                                      const Color(0xFFFFC857),
                                    ),
                                    if (widget.planet.mechanic ==
                                            PuzzleMechanic.jigsaw ||
                                        widget.planet.mechanic ==
                                            PuzzleMechanic.maze ||
                                        widget.planet.mechanic ==
                                            PuzzleMechanic.math ||
                                        widget.planet.mechanic ==
                                            PuzzleMechanic.symbols ||
                                        widget.planet.mechanic ==
                                            PuzzleMechanic.crystalSlide ||
                                        widget.planet.mechanic ==
                                            PuzzleMechanic.junglePath ||
                                        widget.planet.mechanic ==
                                            PuzzleMechanic.galaxyNumber) ...[
                                      const SizedBox(width: 8),
                                      _walletValue(
                                        Icons.diamond_rounded,
                                        GameState.instance.gems,
                                        const Color(0xFFD8A7FF),
                                      ),
                                    ],
                                  ],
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
                              child: IgnorePointer(
                                ignoring: _hintRequestInFlight,
                                child: widget.planet.mechanic ==
                                        PuzzleMechanic.jigsaw
                                    ? _buildPuzzleBody()
                                    : LayoutBuilder(
                                        builder: (context, puzzleConstraints) {
                                          final puzzleWidth =
                                              puzzleConstraints.maxWidth < 480
                                                  ? puzzleConstraints.maxWidth
                                                  : 480.0;
                                          return SingleChildScrollView(
                                            physics: widget.planet.mechanic ==
                                                        PuzzleMechanic
                                                            .junglePath ||
                                                    (widget.planet.mechanic ==
                                                            PuzzleMechanic
                                                                .crystalSlide &&
                                                        widget.stage == 6)
                                                ? const NeverScrollableScrollPhysics()
                                                : null,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 8,
                                            ),
                                            child: ConstrainedBox(
                                              constraints: BoxConstraints(
                                                minHeight:
                                                    puzzleConstraints.maxHeight,
                                              ),
                                              child: Center(
                                                child: SizedBox(
                                                  width: puzzleWidth,
                                                  child: _buildPuzzleBody(),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ),
                            if (_showCompletionOverlay)
                              _buildCompletionOverlay(isCompact),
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
                    if (!_solved)
                      AnimatedBuilder(
                        animation: GameState.instance,
                        builder: (context, _) {
                          final coins = GameState.instance.coins;
                          return FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ArcadeButton(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      onTap: _triggerHint,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.lightbulb_rounded,
                                            color: AppColors.royalGold,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Hint ($_freeHintsLeft)',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_freeHintsLeft == 0) ...[
                                      const SizedBox(height: 4),
                                      _buildBuyHintButton(coins),
                                    ],
                                  ],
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
                                      : const [
                                          Color(0xFF2B6CB0),
                                          Color(0xFF132D63)
                                        ],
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
                          );
                        },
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

  Widget _buildLockedAccessScreen({required bool planetUnlocked}) {
    final planetIndex =
        kPlanets.indexWhere((planet) => planet.id == widget.planet.id);
    final requiredPlanet = planetIndex > 0
        ? kPlanets[planetIndex - 1].name
        : 'the previous planet';
    final title = !planetUnlocked
        ? '${widget.planet.name} is locked'
        : 'Level ${widget.stage} is locked';
    final message = !planetUnlocked
        ? 'Complete all ${planetUnlockRequirement(planetIndex > 0 ? kPlanets[planetIndex - 1].id : widget.planet.id)} levels on $requiredPlanet to unlock this planet.'
        : widget.stage > 1 &&
                (widget.planet.id == kEarthPlanetId ||
                    widget.planet.id == kMarsPlanetId ||
                    widget.stage <= kDefaultPlanetLevelCount)
            ? 'Complete Level ${widget.stage - 1} first to unlock Level ${widget.stage}.'
            : 'This level is not available.';

    return Scaffold(
      backgroundColor: AppColors.midnightNavy,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_rounded,
                  size: 64,
                  color: widget.planet.glowColor,
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 20),
                ArcadeButton(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const Text(
                    'BACK',
                    style: TextStyle(fontWeight: FontWeight.w900),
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
