import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/games/block_blast/block_blast_entry.dart';
import 'package:world_puzzle/games/teatilt/teatilt_entry.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/puzzle/crystal_slide_widget.dart';
import 'package:world_puzzle/puzzle/galaxy_number_widget.dart';
import 'package:world_puzzle/puzzle/jungle_path_widget.dart';
import 'package:world_puzzle/puzzle/magic_symbol_widget.dart';
import 'package:world_puzzle/puzzle/math_puzzle_widget.dart';
import 'package:world_puzzle/puzzle/maze_puzzle_widget.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';
import 'package:world_puzzle/widgets/cosmic_ui.dart';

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
        final configuration = jsonEncode({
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
      _showCompletionOverlay = true;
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
      case PuzzleMechanic.blockBlast:
        return const BlockBlastEntryScreen();
      case PuzzleMechanic.teaTilt:
        return const TeaTiltEntryScreen();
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

  @override
  void dispose() {
    _saveProgress();
    _levelStopwatch.stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.planet.mechanic == PuzzleMechanic.blockBlast) {
      return const BlockBlastEntryScreen();
    }
    if (widget.planet.mechanic == PuzzleMechanic.teaTilt) {
      return const TeaTiltEntryScreen();
    }

    final state = GameState.instance;
    if (!state.isStageUnlocked(widget.planet.id, widget.stage)) {
      return _buildLockedAccessScreen(
        planetUnlocked: state.isPlanetUnlocked(widget.planet.id),
      );
    }

    final primaryColor = widget.planet.gradientColors.first;
    final secondaryColor = widget.planet.gradientColors.length > 1
        ? widget.planet.gradientColors[1]
        : primaryColor;

    return Scaffold(
      backgroundColor: AppColors.spaceAbyss,
      body: CosmicBackground(
        accentColor: secondaryColor,
        secondaryAccent: primaryColor,
        starSeed: widget.planet.id * 41 + widget.stage,
        starCount: 75,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isShort = constraints.maxHeight < 480;
              final isCompact =
                  constraints.maxWidth < 400 || constraints.maxHeight < 620;
              final narrowHeader = constraints.maxWidth < 360;

              return Padding(
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 10 : 16,
                  isShort ? 4 : (isCompact ? 8 : 12),
                  isCompact ? 10 : 16,
                  isShort ? 4 : (isCompact ? 8 : 12),
                ),
                child: Column(
                  children: [
                    // TOP COSMIC HEADER
                    CosmicGlassCard(
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 9 : 12,
                        vertical: isShort ? 5 : (isCompact ? 7 : 9),
                      ),
                      borderRadius: 18,
                      borderColor: widget.planet.glowColor,
                      glowColor: widget.planet.glowColor,
                      child: Row(
                        children: [
                          ArcadeButton(
                            padding: EdgeInsets.all(
                              isShort ? 6 : (isCompact ? 7 : 9),
                            ),
                            borderRadius: 13,
                            onTap: () => Navigator.of(context).pop(),
                            child:
                                const Icon(Icons.arrow_back_rounded, size: 18),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: isShort ? 30 : (isCompact ? 34 : 40),
                            height: isShort ? 30 : (isCompact ? 34 : 40),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                center: const Alignment(-0.3, -0.3),
                                colors: widget.planet.gradientColors,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.75),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: widget.planet.glowColor
                                      .withValues(alpha: 0.4),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Icon(
                              widget.planet.emblem,
                              color: Colors.white,
                              size: isShort ? 16 : (isCompact ? 18 : 21),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${widget.planet.name} Planet',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: isCompact ? 13.5 : 16,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Level ${widget.stage} ',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.royalGold,
                                        ),
                                      ),
                                      if (!narrowHeader)
                                        ...List.generate(
                                          3,
                                          (i) => Icon(
                                            Icons.star_rounded,
                                            size: 14,
                                            color: _solved
                                                ? AppColors.royalGold
                                                : AppColors.royalGold
                                                    .withValues(alpha: 0.32),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          AnimatedBuilder(
                            animation: GameState.instance,
                            builder: (_, __) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _marsWalletPill(
                                  Icons.monetization_on_rounded,
                                  GameState.instance.coins,
                                  isCompact || narrowHeader,
                                  AppColors.royalGold,
                                ),
                                const SizedBox(width: 5),
                                _marsWalletPill(
                                  Icons.diamond_rounded,
                                  GameState.instance.gems,
                                  isCompact || narrowHeader,
                                  const Color(0xFF91D8FF),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (!isShort) ...[
                      SizedBox(height: isCompact ? 7 : 10),

                      // OBJECTIVE STRIP
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: isCompact ? 6 : 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC0D1838),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: primaryColor.withValues(alpha: 0.38),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              color: AppColors.royalGold,
                              size: isCompact ? 14 : 16,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                widget.planet.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isCompact ? 11 : 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.cloudWhite,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black38,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppColors.royalGold
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.lightbulb_rounded,
                                    color: AppColors.royalGold,
                                    size: 12,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '$_freeHintsLeft',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.royalGold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    SizedBox(height: isShort ? 5 : (isCompact ? 7 : 10)),

                    // PUZZLE STAGE AREA
                    Expanded(
                      child: CosmicGlassCard(
                        padding: EdgeInsets.all(
                          isShort ? 4 : (isCompact ? 6 : 10),
                        ),
                        borderRadius: 22,
                        borderColor: primaryColor.withValues(alpha: 0.55),
                        glowColor: widget.planet.glowColor,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(
                                child: IgnorePointer(
                                  ignoring: _hintRequestInFlight,
                                  child: LayoutBuilder(
                                    builder: (context, puzzleConstraints) {
                                      final puzzleWidth =
                                          puzzleConstraints.maxWidth < 480
                                              ? puzzleConstraints.maxWidth
                                              : 480.0;
                                      return SingleChildScrollView(
                                        physics: widget.planet.mechanic ==
                                                    PuzzleMechanic.junglePath ||
                                                (widget.planet.mechanic ==
                                                        PuzzleMechanic
                                                            .crystalSlide &&
                                                    widget.stage == 6)
                                            ? const NeverScrollableScrollPhysics()
                                            : null,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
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
                    ),

                    SizedBox(height: isShort ? 5 : (isCompact ? 7 : 10)),

                    // HINT / RESET / NEXT CONTROLS
                    if (!_solved)
                      AnimatedBuilder(
                        animation: GameState.instance,
                        builder: (context, _) {
                          final coins = GameState.instance.coins;
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ArcadeButton(
                                      padding: EdgeInsets.symmetric(
                                        vertical:
                                            isShort ? 6 : (isCompact ? 8 : 11),
                                        horizontal: 6,
                                      ),
                                      borderRadius: 16,
                                      gradient: const [
                                        Color(0xFF3B2F13),
                                        Color(0xFF1F180A),
                                      ],
                                      borderColor: AppColors.royalGold,
                                      onTap: _triggerHint,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.lightbulb_rounded,
                                              color: AppColors.royalGold,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              'Hint ($_freeHintsLeft)',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (_freeHintsLeft == 0) ...[
                                      const SizedBox(height: 4),
                                      _buildBuyHintButton(coins),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ArcadeButton(
                                  padding: EdgeInsets.symmetric(
                                    vertical:
                                        isShort ? 6 : (isCompact ? 8 : 11),
                                    horizontal: 6,
                                  ),
                                  borderRadius: 16,
                                  gradient: const [
                                    Color(0xFF163C66),
                                    Color(0xFF0C2142),
                                  ],
                                  borderColor: const Color(0xFF38BDF8),
                                  onTap: _triggerReset,
                                  child: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.refresh_rounded,
                                          color: Color(0xFF38BDF8),
                                          size: 18,
                                        ),
                                        SizedBox(width: 5),
                                        Text(
                                          'Reset',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ArcadeButton(
                                  gradient: _solved
                                      ? const [
                                          AppColors.playGreenTop,
                                          AppColors.playGreenBot,
                                        ]
                                      : const [
                                          Color(0xFF1E293B),
                                          Color(0xFF0F172A),
                                        ],
                                  borderColor: _solved
                                      ? const Color(0xFF86EFAC)
                                      : Colors.white30,
                                  padding: EdgeInsets.symmetric(
                                    vertical:
                                        isShort ? 6 : (isCompact ? 8 : 11),
                                    horizontal: 6,
                                  ),
                                  borderRadius: 16,
                                  onTap: _goNext,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.arrow_forward_rounded,
                                          color: _solved
                                              ? Colors.white
                                              : AppColors.royalGold,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 5),
                                        const Text(
                                          'Next',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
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
                (planetSupportsUnlimitedLevels(widget.planet.id) ||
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
