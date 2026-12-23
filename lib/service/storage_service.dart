import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart'
    show
        kAchievements,
        kDefaultPlanetLevelCount,
        kFirstPuzzlePlanetId,
        kLastProgressionPlanetId,
        kPlanetUnlockStageRequirement,
        kPlanets,
        kRewards,
        PlanetConfig,
        planetSupportsUnlimitedLevels,
        planetUnlockRequirement;
import 'audio_manager.dart';
import 'feedback_service.dart';

const String kMarsLevel15MilestoneRewardId = 'mars_level_15_milestone';
const int kMarsLevel15MilestoneRewardCoins = 1500;
const int kPlanetMilestoneRewardCoins = 1500;
const int kMaximumStoredAnalyticsEvents = 1000;
const int kFreeHintsPerGame = 3;
const int kDefaultHintCoinCost = 50;
const String _activeGameplayKey = 'activeGameplay';

String planetMilestoneRewardId(int planetId) =>
    'planet_${planetId}_level_15_milestone';

class StageReward {
  final int coins;
  final int gems;

  const StageReward({required this.coins, required this.gems});
}

class GameState extends ChangeNotifier with WidgetsBindingObserver {
  static final GameState instance = GameState._internal();
  GameState._internal() {
    WidgetsBinding.instance.addObserver(this);
  }

  bool _initialized = false;

  late SharedPreferences _prefs;

  String playerName = 'Player';
  int playerLevel = 1;
  double levelProgress = 0.0;
  int coins = 0;
  int gems = 0;
  int hints = 3;
  int selectedPlanetId = 1;
  int equippedSuitIndex = 0;
  int dailyStreakDay = 1;
  String lastDailyClaimDate = '';
  bool ratedApp = false;
  Map<String, dynamic>? _activeGameplay;
  String? _activeGameplayJson;
  Future<void>? _gameplaySaveQueue;

  String? _activeGameSessionKey;
  int _gameFreeHintsRemaining = kFreeHintsPerGame;
  bool _hintTransactionInProgress = false;

  Map<String, int> stageStars = {};
  Map<int, String> marsLevelConfigurations = {};
  Map<String, String> levelConfigurations = {};
  List<Map<String, dynamic>> analyticsEvents = [];
  Set<String> claimedAchievements = {};
  Set<String> unlockedAchievements = {};
  Set<String> claimedRewards = {};
  Set<int> ownedSuits = {0};

  int get gameFreeHintsRemaining => _gameFreeHintsRemaining;

  void prepareGameSession({
    required int planetId,
    required int stage,
    int? restoredFreeHints,
    bool forceReset = false,
    bool notify = true,
  }) {
    final sessionKey = '${planetId}_$stage';
    if (forceReset || _activeGameSessionKey != sessionKey) {
      _activeGameSessionKey = sessionKey;
      _gameFreeHintsRemaining =
          (restoredFreeHints ?? kFreeHintsPerGame).clamp(0, kFreeHintsPerGame);
      if (notify) notifyListeners();
    } else if (restoredFreeHints != null) {
      _gameFreeHintsRemaining = restoredFreeHints.clamp(0, kFreeHintsPerGame);
      if (notify) notifyListeners();
    }
  }

  Future<bool> consumeGameFreeHint() async {
    if (_hintTransactionInProgress) return false;
    if (_gameFreeHintsRemaining <= 0) return false;
    _hintTransactionInProgress = true;
    try {
      _gameFreeHintsRemaining--;
      notifyListeners();
      return true;
    } finally {
      _hintTransactionInProgress = false;
    }
  }

  Future<bool> buyHintWithCoins({int coinCost = kDefaultHintCoinCost}) async {
    if (_hintTransactionInProgress) return false;
    if (coinCost < 0 || coins < coinCost) return false;
    _hintTransactionInProgress = true;
    try {
      coins -= coinCost;
      if (coins < 0) coins = 0;
      await _save();
      return true;
    } finally {
      _hintTransactionInProgress = false;
    }
  }

  Future<void> init() async {
    final pendingGameplayWrite = _gameplaySaveQueue;
    if (pendingGameplayWrite != null) await pendingGameplayWrite;
    _prefs = await SharedPreferences.getInstance();
    _activeGameplay = null;
    _activeGameplayJson = null;

    final storedName = _prefs.getString('playerName');
    playerName = (storedName == null ||
            storedName.trim().isEmpty ||
            storedName == 'Player_Abdullah')
        ? 'Player'
        : storedName;
    playerLevel = _prefs.getInt('playerLevel') ?? 1;
    levelProgress = _prefs.getDouble('levelProgress') ?? 0.0;
    coins = _prefs.getInt('coins') ?? 0;
    gems = _prefs.getInt('gems') ?? 0;
    hints = _prefs.getInt('hints') ?? 3;
    selectedPlanetId = _prefs.getInt('selectedPlanetId') ?? 1;
    equippedSuitIndex = _prefs.getInt('equippedSuitIndex') ?? 0;
    dailyStreakDay = _prefs.getInt('dailyStreakDay') ?? 1;
    lastDailyClaimDate = _prefs.getString('lastDailyClaimDate') ?? '';
    if (lastDailyClaimDate.isNotEmpty &&
        lastDailyClaimDate != _todayKey(DateTime.now()) &&
        lastDailyClaimDate !=
            _todayKey(DateTime.now().subtract(const Duration(days: 1)))) {
      dailyStreakDay = 1;
    }
    ratedApp = _prefs.getBool('ratedApp') ?? false;
    FeedbackService.soundEnabled = _prefs.getBool('soundEnabled') ?? true;
    FeedbackService.vibrationEnabled =
        _prefs.getBool('vibrationEnabled') ?? true;

    final rawStars = _prefs.getString('stageStars');
    final decodedStars = rawStars == null
        ? <String, dynamic>{}
        : jsonDecode(rawStars) as Map<String, dynamic>;
    stageStars = decodedStars.map(
      (key, value) => MapEntry(key, value as int),
    );

    final rawActiveGameplay = _prefs.getString(_activeGameplayKey);
    if (rawActiveGameplay != null) {
      try {
        final decoded = jsonDecode(rawActiveGameplay);
        if (decoded is Map<String, dynamic> &&
            decoded['planetId'] is int &&
            decoded['stage'] is int &&
            decoded['planetId'] >= 1 &&
            decoded['planetId'] <= kPlanets.last.id &&
            decoded['stage'] >= 1) {
          final planetId = decoded['planetId'] as int;
          final stage = decoded['stage'] as int;
          if ((stageStars['${planetId}_$stage'] ?? 0) == 0) {
            _activeGameplay = decoded;
            _activeGameplayJson = rawActiveGameplay;
          } else {
            await _prefs.remove(_activeGameplayKey);
          }
        } else {
          debugPrint('Discarding invalid saved gameplay progress.');
          await _prefs.remove(_activeGameplayKey);
        }
      } on FormatException catch (error) {
        debugPrint('Discarding malformed saved gameplay progress: $error');
        await _prefs.remove(_activeGameplayKey);
      }
    }

    final rawMarsConfigurations = _prefs.getString('marsLevelConfigurations');
    final decodedMarsConfigurations = rawMarsConfigurations == null
        ? <String, dynamic>{}
        : jsonDecode(rawMarsConfigurations) as Map<String, dynamic>;
    marsLevelConfigurations = decodedMarsConfigurations.map(
      (key, value) => MapEntry(int.parse(key), value as String),
    );
    final rawLevelConfigurations = _prefs.getString('levelConfigurations');
    final decodedLevelConfigurations = rawLevelConfigurations == null
        ? <String, dynamic>{}
        : jsonDecode(rawLevelConfigurations) as Map<String, dynamic>;
    levelConfigurations = decodedLevelConfigurations.map(
      (key, value) => MapEntry(key, value as String),
    );
    for (final entry in marsLevelConfigurations.entries) {
      levelConfigurations.putIfAbsent('2_${entry.key}', () => entry.value);
    }

    final rawAnalyticsEvents = _prefs.getString('gameplayAnalyticsEvents');
    analyticsEvents = rawAnalyticsEvents == null
        ? <Map<String, dynamic>>[]
        : (jsonDecode(rawAnalyticsEvents) as List<dynamic>)
            .map((event) => Map<String, dynamic>.from(event as Map))
            .toList();

    claimedAchievements =
        (_prefs.getStringList('claimedAchievements') ?? []).toSet();
    unlockedAchievements =
        (_prefs.getStringList('unlockedAchievements') ?? []).toSet();
    claimedRewards = (_prefs.getStringList('claimedRewards') ?? []).toSet();

    ownedSuits =
        (_prefs.getStringList('ownedSuits') ?? ['0']).map(int.parse).toSet();

    _captureUnlockedAchievements();
    await _prefs.setStringList(
      'unlockedAchievements',
      unlockedAchievements.toList(),
    );

    _initialized = true;
    refreshDailyBonusAvailability(notify: false);
    notifyListeners();
  }

  Future<void> _save() async {
    _captureUnlockedAchievements();
    await _prefs.setString('playerName', playerName);
    await _prefs.setInt('playerLevel', playerLevel);
    await _prefs.setDouble('levelProgress', levelProgress);
    await _prefs.setInt('coins', coins);
    await _prefs.setInt('gems', gems);
    await _prefs.setInt('hints', hints);
    await _prefs.setInt('selectedPlanetId', selectedPlanetId);
    await _prefs.setInt('equippedSuitIndex', equippedSuitIndex);
    await _prefs.setInt('dailyStreakDay', dailyStreakDay);
    await _prefs.setBool('dailyClaimedToday', dailyClaimedToday);
    await _prefs.setString('lastDailyClaimDate', lastDailyClaimDate);
    await _prefs.setBool('ratedApp', ratedApp);
    await _prefs.setBool('soundEnabled', FeedbackService.soundEnabled);
    await _prefs.setBool('vibrationEnabled', FeedbackService.vibrationEnabled);

    await _prefs.setString('stageStars', jsonEncode(stageStars));
    await _prefs.setString(
      'marsLevelConfigurations',
      jsonEncode({
        for (final entry in marsLevelConfigurations.entries)
          entry.key.toString(): entry.value,
      }),
    );
    await _prefs.setString(
      'levelConfigurations',
      jsonEncode(levelConfigurations),
    );
    await _prefs.setStringList(
        'claimedAchievements', claimedAchievements.toList());
    await _prefs.setStringList(
        'unlockedAchievements', unlockedAchievements.toList());
    await _prefs.setStringList('claimedRewards', claimedRewards.toList());
    await _prefs.setStringList(
        'ownedSuits', ownedSuits.map((e) => e.toString()).toList());

    notifyListeners();
  }

  void notifyStateChanged() => notifyListeners();

  bool get isInitialized => _initialized;

  Map<String, dynamic>? get activeGameplay => _activeGameplay == null
      ? null
      : Map<String, dynamic>.unmodifiable(_activeGameplay!);

  Future<void> saveGameplayProgress(Map<String, dynamic> progress) {
    if (!_initialized) {
      throw StateError('GameState.init must complete before saving gameplay.');
    }
    final planetId = progress['planetId'];
    final stage = progress['stage'];
    if (planetId is! int ||
        planetId < 1 ||
        planetId > kPlanets.last.id ||
        stage is! int ||
        stage < 1) {
      throw ArgumentError.value(progress, 'progress', 'Invalid active level.');
    }
    if ((stageStars['${planetId}_$stage'] ?? 0) > 0) {
      if (_activeGameplay?['planetId'] == planetId &&
          _activeGameplay?['stage'] == stage) {
        return clearGameplayProgress();
      }
      return _gameplaySaveQueue ?? Future<void>.value();
    }
    final encoded = jsonEncode(progress);
    _activeGameplayJson = encoded;
    _activeGameplay = Map<String, dynamic>.from(
      jsonDecode(encoded) as Map<String, dynamic>,
    );
    return _queueGameplayWrite(() async {
      await _prefs.setString(_activeGameplayKey, encoded);
    });
  }

  Future<void> clearGameplayProgress() {
    _activeGameplay = null;
    _activeGameplayJson = null;
    return _queueGameplayWrite(() async {
      await _prefs.remove(_activeGameplayKey);
    });
  }

  Future<void> flushGameplayProgress() {
    final encoded = _activeGameplayJson;
    if (encoded == null || !_initialized) {
      return _gameplaySaveQueue ?? Future<void>.value();
    }
    return _queueGameplayWrite(() async {
      await _prefs.setString(_activeGameplayKey, encoded);
    });
  }

  Future<void> _queueGameplayWrite(Future<void> Function() write) {
    final pendingWrite = _gameplaySaveQueue;
    final completer = Completer<void>();
    final completion = completer.future;
    _gameplaySaveQueue = completion;

    unawaited(() async {
      try {
        if (pendingWrite != null) await pendingWrite;
        await write();
        completer.complete();
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      } finally {
        if (identical(_gameplaySaveQueue, completion)) {
          _gameplaySaveQueue = null;
        }
      }
    }());
    return completion;
  }

  Future<void> saveMarsLevelConfiguration(
      int stage, String configuration) async {
    await saveLevelConfiguration(kFirstPuzzlePlanetId, stage, configuration);
  }

  Future<void> saveLevelConfiguration(
    int planetId,
    int stage,
    String configuration,
  ) async {
    if (stage < 1) {
      throw ArgumentError.value(stage, 'stage', 'Must be a positive level.');
    }
    if (planetId < 1 || planetId > kPlanets.last.id) {
      throw ArgumentError.value(planetId, 'planetId', 'Unknown planet.');
    }
    if (!_initialized) {
      throw StateError('GameState.init must complete before saving a level.');
    }
    final key = '${planetId}_$stage';
    if (levelConfigurations.containsKey(key)) return;

    levelConfigurations[key] = configuration;
    await _prefs.setString(
        'levelConfigurations', jsonEncode(levelConfigurations));
  }

  String? levelConfiguration(int planetId, int stage) =>
      levelConfigurations['${planetId}_$stage'];

  Future<void> recordAnalyticsEvent({
    required String event,
    required int planetId,
    int? stage,
    String? difficulty,
    int? durationMilliseconds,
    Map<String, Object?> details = const {},
  }) async {
    if (!_initialized) return;
    analyticsEvents.add({
      'event': event,
      'planetId': planetId,
      if (stage != null) 'stage': stage,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      if (difficulty != null) 'difficulty': difficulty,
      if (durationMilliseconds != null)
        'durationMilliseconds': durationMilliseconds,
      if (details.isNotEmpty) 'details': details,
    });
    if (analyticsEvents.length > kMaximumStoredAnalyticsEvents) {
      analyticsEvents.removeRange(
        0,
        analyticsEvents.length - kMaximumStoredAnalyticsEvents,
      );
    }
    await _prefs.setString(
      'gameplayAnalyticsEvents',
      jsonEncode(analyticsEvents),
    );
  }

  Map<String, int> get analyticsEventCounts {
    final counts = <String, int>{};
    for (final event in analyticsEvents) {
      final name = event['event'];
      if (name is String) {
        counts.update(name, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    return Map.unmodifiable(counts);
  }

  Map<String, Object?> gameplayAnalyticsSummary({
    int? planetId,
    int? stage,
  }) {
    final events = analyticsEvents.where((event) {
      return (planetId == null || event['planetId'] == planetId) &&
          (stage == null || event['stage'] == stage);
    }).toList();
    final completed =
        events.where((event) => event['event'] == 'level_completed').toList();
    final durations = completed
        .map((event) => event['durationMilliseconds'])
        .whereType<int>()
        .toList();
    final hintsUsed =
        events.where((event) => event['event'] == 'hint_used').length;

    final difficultyCompletions = <String, int>{};
    for (final event in completed) {
      final difficulty = event['difficulty'];
      if (difficulty is String) {
        difficultyCompletions.update(
          difficulty,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }
    final startedCount =
        events.where((event) => event['event'] == 'level_started').length;
    final completedCount = completed.length;
    return Map.unmodifiable({
      'levelsStarted': startedCount,
      'attempts': startedCount,
      'levelsCompleted': completedCount,
      'completionRate': startedCount == 0 ? 0.0 : completedCount / startedCount,
      'averageCompletionMilliseconds': durations.isEmpty
          ? 0
          : durations.reduce((first, second) => first + second) /
              durations.length,
      'hintsUsed': hintsUsed,
      'difficultyCompletions': Map.unmodifiable(difficultyCompletions),
    });
  }

  int getPlanetCompletedStages(int planetId) {
    return stageStars.entries.where((entry) {
      if (!entry.key.startsWith('${planetId}_') || entry.value <= 0) {
        return false;
      }
      final stage =
          int.tryParse(entry.key.substring(planetId.toString().length + 1));
      return stage != null &&
          stage >= 1 &&
          (planetSupportsUnlimitedLevels(planetId) ||
              stage <= kDefaultPlanetLevelCount);
    }).length;
  }

  int getPlanetLevelCount(int planetId) {
    var highestCompletedStage = 0;
    for (final key in stageStars.keys) {
      if (!key.startsWith('${planetId}_')) continue;
      final stage = int.tryParse(key.substring(planetId.toString().length + 1));
      if (stage != null && stage > highestCompletedStage) {
        highestCompletedStage = stage;
      }
    }
    if (planetSupportsUnlimitedLevels(planetId)) {
      return (highestCompletedStage + 1)
          .clamp(kPlanetUnlockStageRequirement, 0x7fffffff)
          .toInt();
    }
    return kDefaultPlanetLevelCount;
  }

  bool isPlanetUnlocked(int planetId) {
    final planetIndex = kPlanets.indexWhere((planet) => planet.id == planetId);
    if (planetIndex < 0) return false;
    final planet = kPlanets[planetIndex];
    if (planet.isStandaloneGame) return true;

    final puzzlePlanets =
        kPlanets.where((item) => !item.isStandaloneGame).toList();
    final puzzleIndex = puzzlePlanets.indexWhere((item) => item.id == planetId);
    if (puzzleIndex <= 0) return true;

    final previousPlanetId = puzzlePlanets[puzzleIndex - 1].id;
    return _hasCompletedPlanetUnlockStages(previousPlanetId);
  }

  bool _hasCompletedPlanetUnlockStages(int planetId) {
    final requirement = planetUnlockRequirement(planetId);
    for (var stage = 1; stage <= requirement; stage++) {
      if ((stageStars['${planetId}_$stage'] ?? 0) <= 0) {
        return false;
      }
    }
    return true;
  }

  bool isStageUnlocked(int planetId, int stage) {
    final planetIndex = kPlanets.indexWhere((planet) => planet.id == planetId);
    if (planetIndex < 0 || kPlanets[planetIndex].isStandaloneGame) {
      return false;
    }
    if (stage < 1 ||
        (!planetSupportsUnlimitedLevels(planetId) &&
            stage > kDefaultPlanetLevelCount) ||
        !isPlanetUnlocked(planetId)) {
      return false;
    }
    if (stage == 1) return true;

    return (stageStars['${planetId}_${stage - 1}'] ?? 0) > 0;
  }

  PlanetConfig? nextPlanetAfter(int planetId) {
    final planetIndex = kPlanets.indexWhere((planet) => planet.id == planetId);
    if (planetIndex < 0 ||
        kPlanets[planetIndex].isStandaloneGame ||
        planetIndex == kPlanets.length - 1 ||
        !isPlanetUnlocked(planetId) ||
        !_hasCompletedPlanetUnlockStages(planetId)) {
      return null;
    }

    return kPlanets[planetIndex + 1];
  }

  Future<bool> claimMarsLevel15MilestoneReward() async {
    return claimPlanetMilestoneReward(kFirstPuzzlePlanetId);
  }

  Future<bool> claimPlanetMilestoneReward(int planetId) async {
    final rewardId = planetMilestoneRewardId(planetId);
    final requirement = planetUnlockRequirement(planetId);
    if (planetId < 1 ||
        planetId > kLastProgressionPlanetId ||
        (stageStars['${planetId}_$requirement'] ?? 0) <= 0 ||
        !_hasCompletedPlanetUnlockStages(planetId) ||
        claimedRewards.contains(rewardId)) {
      return false;
    }

    claimedRewards.add(rewardId);
    coins += kPlanetMilestoneRewardCoins;
    await _save();
    return true;
  }

  int get totalStars => stageStars.values.fold(0, (a, b) => a + b);

  static String _todayKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  bool get dailyClaimedToday => lastDailyClaimDate == _todayKey(DateTime.now());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(flushGameplayProgress());
    }
    if (_initialized && state == AppLifecycleState.resumed) {
      refreshDailyBonusAvailability();
    }
  }

  void refreshDailyBonusAvailability({bool notify = true}) {
    final today = _todayKey(DateTime.now());
    if (lastDailyClaimDate == today) return;

    final yesterday = _todayKey(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    if (lastDailyClaimDate.isNotEmpty && lastDailyClaimDate != yesterday) {
      dailyStreakDay = 1;
    }

    if (notify) notifyListeners();
  }

  int achievementProgress(String id) {
    switch (id) {
      case 'first_star':
      case 'five_stars':
        return totalStars;
      case 'earth_master':
        return stageStars.values.where((stars) => stars > 0).length;
      case 'rich_astronaut':
        return coins;
      default:
        return 0;
    }
  }

  bool isAchievementUnlocked(String id) {
    if (unlockedAchievements.contains(id)) return true;
    final matches = kAchievements.where((item) => item.id == id);
    if (matches.isEmpty) return false;

    return achievementProgress(id) >= matches.first.target;
  }

  void _captureUnlockedAchievements() {
    for (final item in kAchievements) {
      if (achievementProgress(item.id) >= item.target) {
        unlockedAchievements.add(item.id);
      }
    }
  }

  int get achievementsNotificationCount => kAchievements.where((item) {
        return isAchievementUnlocked(item.id) &&
            !claimedAchievements.contains(item.id);
      }).length;

  int get unclaimedAchievementsCount => achievementsNotificationCount;
  int get unclaimedAchievementCount => achievementsNotificationCount;

  int get dailyBonusNotificationCount => dailyClaimedToday ? 0 : 1;

  int get rateUsNotificationCount => ratedApp ? 0 : 1;

  int get rewardsNotificationCount => kRewards.where((item) {
        return totalStars >= item.targetStars &&
            !claimedRewards.contains(item.id);
      }).length;

  int get unclaimedRewardsCount => rewardsNotificationCount;

  int get totalNotificationCount =>
      achievementsNotificationCount +
      rewardsNotificationCount +
      dailyBonusNotificationCount +
      rateUsNotificationCount;

  void selectPlanet(int id) {
    if (!isPlanetUnlocked(id)) return;
    selectedPlanetId = id;
    _save();
  }

  Future<StageReward> recordStageWin(
    int planetId,
    int stage,
    int starsEarned,
  ) async {
    if (stage < 1) {
      throw ArgumentError.value(stage, 'stage', 'Must be a positive level.');
    }
    if (starsEarned < 1 || starsEarned > 3) {
      throw ArgumentError.value(starsEarned, 'starsEarned', 'Must be 1 to 3.');
    }
    final key = '${planetId}_$stage';
    final previous = stageStars[key] ?? 0;
    final isFirstClear = previous == 0;
    var reward = const StageReward(coins: 0, gems: 0);

    if (starsEarned > previous) {
      stageStars[key] = starsEarned;
      const coinRewards = [0, 60, 90, 120];
      const gemRewards = [0, 2, 5, 10];
      reward = StageReward(
        coins: coinRewards[starsEarned] - coinRewards[previous],
        gems: gemRewards[starsEarned] - gemRewards[previous],
      );
      coins += reward.coins;
      gems += reward.gems;
    }

    if (isFirstClear) {
      levelProgress += 0.25;

      if (levelProgress >= 1.0) {
        playerLevel++;
        levelProgress -= 1.0;
      }
    }

    await _save();
    if (_activeGameplay?['planetId'] == planetId &&
        _activeGameplay?['stage'] == stage) {
      unawaited(clearGameplayProgress());
    }
    return reward;
  }

  Future<bool> useHint() async {
    if (_gameFreeHintsRemaining > 0) {
      return consumeGameFreeHint();
    }
    return false;
  }

  Future<void> buyShopItem({
    required int coinCost,
    required int gemCost,
    int addCoins = 0,
    int addGems = 0,
    int addHints = 0,
    int? unlockSuit,
  }) async {
    if (coins < coinCost || gems < gemCost) return;
    if (unlockSuit != null && ownedSuits.contains(unlockSuit)) return;

    coins = coins - coinCost + addCoins;
    gems = gems - gemCost + addGems;
    hints += addHints;

    if (unlockSuit != null) {
      ownedSuits.add(unlockSuit);
      equippedSuitIndex = unlockSuit;
    }

    await _save();
  }

  Future<void> equipSuit(int index) async {
    if (ownedSuits.contains(index)) {
      equippedSuitIndex = index;
      await _save();
    }
  }

  Future<bool> claimDailyBonus() async {
    refreshDailyBonusAvailability(notify: false);
    final today = _todayKey(DateTime.now());
    if (lastDailyClaimDate == today) return false;

    lastDailyClaimDate = today;
    coins += 200 * dailyStreakDay;
    gems += 15;

    if (dailyStreakDay < 7) {
      dailyStreakDay++;
    }

    await _save();
    return true;
  }

  Future<bool> claimReward(String id) async {
    final matches = kRewards.where((item) => item.id == id);
    if (matches.isEmpty || claimedRewards.contains(id)) return false;

    final reward = matches.first;
    if (totalStars < reward.targetStars) return false;

    claimedRewards.add(id);
    coins += reward.rewardCoins;
    gems += reward.rewardGems;
    await _save();
    return true;
  }

  Future<bool> claimAchievement(String id) async {
    final matches = kAchievements.where((item) => item.id == id);

    if (matches.isEmpty || claimedAchievements.contains(id)) {
      return false;
    }

    final achievement = matches.first;

    if (!isAchievementUnlocked(id)) {
      return false;
    }

    claimedAchievements.add(id);
    coins += achievement.rewardCoins;

    await _save();
    return true;
  }

  Future<void> submitRating() async {
    if (!ratedApp) {
      ratedApp = true;
      coins += 100;
      await _save();
    }
  }

  Future<void> updateProfileName(String name) async {
    if (name.trim().isNotEmpty) {
      playerName = name.trim();
      await _save();
    }
  }

  Future<void> toggleSound(bool val) async {
    FeedbackService.soundEnabled = val;
    await AudioManager.instance.setSfxEnabled(val);
    await _save();
  }

  Future<void> toggleVibration(bool val) async {
    FeedbackService.vibrationEnabled = val;
    await _save();
  }

  Future<void> resetAllProgress() async {
    final pendingGameplayWrite = _gameplaySaveQueue;
    if (pendingGameplayWrite != null) await pendingGameplayWrite;
    await _prefs.clear();
    _activeGameplay = null;
    _activeGameplayJson = null;
    _activeGameSessionKey = null;
    _gameFreeHintsRemaining = kFreeHintsPerGame;

    stageStars.clear();
    marsLevelConfigurations.clear();
    levelConfigurations.clear();
    analyticsEvents.clear();
    claimedAchievements.clear();
    unlockedAchievements.clear();
    claimedRewards.clear();
    ownedSuits = {0};

    playerName = 'Player';
    playerLevel = 1;
    levelProgress = 0.0;
    coins = 0;
    gems = 0;
    hints = 3;
    selectedPlanetId = 1;
    equippedSuitIndex = 0;
    dailyStreakDay = 1;
    lastDailyClaimDate = '';
    ratedApp = false;

    await _save();
  }
}
