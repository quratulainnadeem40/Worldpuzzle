class AchievementItem {
  final String id;
  final String title;
  final String description;
  final int crystalReward;
  final int requiredCompletedLevels;

  const AchievementItem({
    required this.id,
    required this.title,
    required this.description,
    required this.crystalReward,
    required this.requiredCompletedLevels,
  });
}

class CosmeticItem {
  final String id;
  final String name;
  final String category;
  final int crystalCost;

  const CosmeticItem({
    required this.id,
    required this.name,
    required this.category,
    required this.crystalCost,
  });
}

abstract final class RewardsCatalog {
  static const List<AchievementItem> achievements = [
    AchievementItem(
      id: 'ach_first_spark',
      title: 'First Spark',
      description: 'Complete 1 Crystal Haven level.',
      crystalReward: 15,
      requiredCompletedLevels: 1,
    ),
    AchievementItem(
      id: 'ach_harmonic_adept',
      title: 'Harmonic Adept',
      description: 'Complete 5 Crystal Haven levels.',
      crystalReward: 40,
      requiredCompletedLevels: 5,
    ),
    AchievementItem(
      id: 'ach_haven_keeper',
      title: 'Haven Keeper',
      description: 'Complete all 10 Crystal Haven levels.',
      crystalReward: 100,
      requiredCompletedLevels: 10,
    ),
  ];

  static const List<CosmeticItem> cosmetics = [
    CosmeticItem(
      id: 'cos_trail_cyan',
      name: 'Cyan Crystal Trail',
      category: 'Trail',
      crystalCost: 15,
    ),
    CosmeticItem(
      id: 'cos_trail_gold',
      name: 'Royal Gold Aura',
      category: 'Trail',
      crystalCost: 35,
    ),
    CosmeticItem(
      id: 'cos_frame_mystic',
      name: 'Mystic Seal Frame',
      category: 'Badge Frame',
      crystalCost: 50,
    ),
  ];
}