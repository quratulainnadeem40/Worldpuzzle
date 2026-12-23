import 'package:flutter/material.dart';

enum PuzzleMechanic {
  blockBlast, // 1. Block Blast (Trending Game)
  teaTilt, // 2. TeaTilt (Trending Game)
  colorBlockJam, // 3. Color Block Jam (Trending Game)
  waterSort, // 4. Water Sort (Trending Game)
  wordSearch, // 5. Word Search Explorer (Trending Game)
  game2048, // 6. 2048 Original (Trending Game)
}

const int kBlockBlastGameId = 1;
const int kTeaTiltGameId = 2;
const int kColorBlockJamGameId = 3;
const int kWaterSortGameId = 4;
const int kWordSearchGameId = 5;
const int kGame2048Id = 6;
const int kFirstPuzzlePlanetId = 1;
const int kLastProgressionPlanetId = 6;
const int kPlanetUnlockStageRequirement = 15;
const int kDefaultPlanetLevelCount = 8;

bool planetSupportsUnlimitedLevels(int planetId) => false;

int planetUnlockRequirement(int planetId) => kDefaultPlanetLevelCount;

int starsForMistakes(int mistakes) {
  if (mistakes < 0) {
    throw ArgumentError.value(mistakes, 'mistakes', 'Must not be negative.');
  }
  if (mistakes <= 3) return 3;
  if (mistakes <= 6) return 2;
  return 1;
}

String difficultyLabelForStage(int stage) {
  if (stage < 1) {
    throw ArgumentError.value(stage, 'stage', 'Must be a positive level.');
  }
  if (stage <= 5) return 'BEGINNER';
  if (stage <= 10) return 'EASY-MEDIUM';
  if (stage <= 15) return 'MEDIUM-CHALLENGING';
  if (stage <= 30) return 'ADVANCED';
  if (stage <= 50) return 'EXPERT';
  if (stage <= 100) return 'HIGHLY CHALLENGING';
  return 'CONTINUOUSLY ADVANCED';
}

class PlanetConfig {
  final int id;
  final String name;
  final String subtitle;
  final PuzzleMechanic mechanic;
  final List<Color> gradientColors;
  final Color glowColor;
  final IconData emblem;
  final bool isStandaloneGame;

  const PlanetConfig({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.mechanic,
    required this.gradientColors,
    required this.glowColor,
    required this.emblem,
    this.isStandaloneGame = false,
  });
}

const List<PlanetConfig> kPlanets = [
  PlanetConfig(
    id: 1,
    name: 'Block Blast',
    subtitle: 'Build Combos • Rule the Board',
    mechanic: PuzzleMechanic.blockBlast,
    gradientColors: [Color(0xFF60A5FA), Color(0xFF2563EB), Color(0xFF1E1B4B)],
    glowColor: Color(0xFF38BDF8),
    emblem: Icons.grid_view_rounded,
    isStandaloneGame: true,
  ),
  PlanetConfig(
    id: 2,
    name: 'TeaTilt',
    subtitle: 'Balance Chai • Dodge Traffic',
    mechanic: PuzzleMechanic.teaTilt,
    gradientColors: [Color(0xFFFBBF24), Color(0xFFB45309), Color(0xFF450A0A)],
    glowColor: Color(0xFFF59E0B),
    emblem: Icons.local_cafe_rounded,
    isStandaloneGame: true,
  ),
  PlanetConfig(
    id: 3,
    name: 'Color Block Jam',
    subtitle: 'Slide Blocks • Clear Every Gate',
    mechanic: PuzzleMechanic.colorBlockJam,
    gradientColors: [Color(0xFFF43F5E), Color(0xFF7C3AED), Color(0xFF1E1B4B)],
    glowColor: Color(0xFFFB7185),
    emblem: Icons.extension_rounded,
    isStandaloneGame: true,
  ),
  PlanetConfig(
    id: 4,
    name: 'Water Sort',
    subtitle: 'Colorful Challenge',
    mechanic: PuzzleMechanic.waterSort,
    gradientColors: [Color(0xFF38BDF8), Color(0xFF0284C7), Color(0xFF1E3A8A)],
    glowColor: Color(0xFF0EA5E9),
    emblem: Icons.science_rounded,
    isStandaloneGame: true,
  ),
  PlanetConfig(
    id: 5,
    name: 'Word Search',
    subtitle: 'Find All Words',
    mechanic: PuzzleMechanic.wordSearch,
    gradientColors: [Color(0xFF34D399), Color(0xFF059669), Color(0xFF064E3B)],
    glowColor: Color(0xFF10B981),
    emblem: Icons.search_rounded,
    isStandaloneGame: true,
  ),
  PlanetConfig(
    id: 6,
    name: '2048',
    subtitle: 'Slide & Merge',
    mechanic: PuzzleMechanic.game2048,
    gradientColors: [Color(0xFFFBBF24), Color(0xFFEA580C), Color(0xFF7C2D12)],
    glowColor: Color(0xFFF59E0B),
    emblem: Icons.filter_2_rounded,
    isStandaloneGame: true,
  ),
];

class AchievementItem {
  final String id;
  final String title;
  final String description;
  final int target;
  final int rewardCoins;
  final IconData icon;

  const AchievementItem({
    required this.id,
    required this.title,
    required this.description,
    required this.target,
    required this.rewardCoins,
    required this.icon,
  });
}

class RewardItem {
  final String id;
  final String title;
  final String description;
  final int targetStars;
  final int rewardCoins;
  final int rewardGems;
  final IconData icon;

  const RewardItem({
    required this.id,
    required this.title,
    required this.description,
    required this.targetStars,
    required this.rewardCoins,
    required this.rewardGems,
    required this.icon,
  });
}

const List<AchievementItem> kAchievements = [
  AchievementItem(
    id: 'first_star',
    title: 'Cosmic Explorer',
    description: 'Complete your first puzzle stage',
    target: 1,
    rewardCoins: 150,
    icon: Icons.star_rounded,
  ),
  AchievementItem(
    id: 'five_stars',
    title: 'Star Collector',
    description: 'Earn 5 total stars across any planets',
    target: 5,
    rewardCoins: 300,
    icon: Icons.auto_awesome,
  ),
  AchievementItem(
    id: 'earth_master',
    title: 'Puzzle Master',
    description: 'Complete 8 puzzle stages across games',
    target: 8,
    rewardCoins: 500,
    icon: Icons.rocket_launch,
  ),
  AchievementItem(
    id: 'rich_astronaut',
    title: 'Galactic Tycoon',
    description: 'Hold at least 1,500 Coins in your wallet',
    target: 1500,
    rewardCoins: 250,
    icon: Icons.monetization_on,
  ),
];

const List<RewardItem> kRewards = [
  RewardItem(
    id: 'star_gift_1',
    title: 'First Star Gift',
    description: 'Collect 1 star from any puzzle',
    targetStars: 1,
    rewardCoins: 100,
    rewardGems: 5,
    icon: Icons.card_giftcard_rounded,
  ),
  RewardItem(
    id: 'star_gift_5',
    title: 'Star Chest',
    description: 'Collect 5 total stars',
    targetStars: 5,
    rewardCoins: 250,
    rewardGems: 10,
    icon: Icons.inventory_2_rounded,
  ),
  RewardItem(
    id: 'star_gift_10',
    title: 'Explorer Vault',
    description: 'Collect 10 total stars',
    targetStars: 10,
    rewardCoins: 500,
    rewardGems: 15,
    icon: Icons.workspace_premium_rounded,
  ),
];
