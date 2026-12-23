import 'package:flutter/material.dart';

enum PuzzleMechanic {
  blockBlast, // 1. Block Blast (Trending Game)
  teaTilt, // 2. TeaTilt (Trending Game)
  colorBlockJam, // 3. Color Block Jam (Trending Game)
  math, // 4. Desert Planet
  symbols, // 5. Magic Planet
  junglePath, // 6. Jungle Planet
  galaxyNumber, // 7. Galaxy Planet
  crystalSlide, // 8. Crystal Planet
}

const int kBlockBlastGameId = 1;
const int kTeaTiltGameId = 2;
const int kColorBlockJamGameId = 3;
const int kFirstPuzzlePlanetId = 4;
const int kLastProgressionPlanetId = 8;
const int kPlanetUnlockStageRequirement = 15;
const int kDefaultPlanetLevelCount = 8;

bool planetSupportsUnlimitedLevels(int planetId) =>
    planetId >= kFirstPuzzlePlanetId && planetId <= kLastProgressionPlanetId;

int planetUnlockRequirement(int planetId) {
  if (planetSupportsUnlimitedLevels(planetId)) {
    return kPlanetUnlockStageRequirement;
  }
  return kDefaultPlanetLevelCount;
}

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
    name: 'Desert',
    subtitle: 'Solve the Math Puzzle',
    mechanic: PuzzleMechanic.math,
    gradientColors: [Color(0xFFFDE047), Color(0xFFD97706), Color(0xFF78350F)],
    glowColor: Color(0xFFFACC15),
    emblem: Icons.wb_sunny,
  ),
  PlanetConfig(
    id: 5,
    name: 'Magic',
    subtitle: 'Craft Magical Spells',
    mechanic: PuzzleMechanic.symbols,
    gradientColors: [Color(0xFFE879F9), Color(0xFF7E22CE), Color(0xFF3B0764)],
    glowColor: Color(0xFFD946EF),
    emblem: Icons.auto_awesome,
  ),
  PlanetConfig(
    id: 6,
    name: 'Jungle',
    subtitle: 'Connect the Path',
    mechanic: PuzzleMechanic.junglePath,
    gradientColors: [Color(0xFFA3E635), Color(0xFF15803D), Color(0xFF14532D)],
    glowColor: Color(0xFF84CC16),
    emblem: Icons.eco,
  ),
  PlanetConfig(
    id: 7,
    name: 'Galaxy',
    subtitle: 'Find the Next Number',
    mechanic: PuzzleMechanic.galaxyNumber,
    gradientColors: [Color(0xFF818CF8), Color(0xFF3730A3), Color(0xFF1E1B4B)],
    glowColor: Color(0xFF6366F1),
    emblem: Icons.rocket_launch,
  ),
  PlanetConfig(
    id: 8,
    name: 'Crystal',
    subtitle: 'Crystal Light Path • Restore the Energy',
    mechanic: PuzzleMechanic.crystalSlide,
    gradientColors: [Color(0xFFF472B6), Color(0xFF9333EA), Color(0xFF311042)],
    glowColor: Color(0xFFEC4899),
    emblem: Icons.diamond,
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
    title: 'Desert Guardian',
    description: 'Complete 8 stages on Desert Planet',
    target: 8,
    rewardCoins: 500,
    icon: Icons.wb_sunny,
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
