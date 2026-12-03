class LevelDefinition {
  final String levelId;
  final String worldId;
  final int number;
  final String title;
  final String objective;
  final String mechanic;
  final int crystalCount;
  final List<int> sequence;
  final int baseXp;
  final int parMoves;

  const LevelDefinition({
    required this.levelId,
    required this.worldId,
    required this.number,
    required this.title,
    required this.objective,
    required this.mechanic,
    required this.crystalCount,
    required this.sequence,
    required this.baseXp,
    required this.parMoves,
  });
}

class WorldDefinition {
  final String worldId;
  final int order;
  final String name;
  final String themeSummary;
  final bool unlockedByDefault;
  final int totalLevels;

  const WorldDefinition({
    required this.worldId,
    required this.order,
    required this.name,
    required this.themeSummary,
    required this.unlockedByDefault,
    required this.totalLevels,
  });
}

abstract final class SeedCatalog {
  static const List<WorldDefinition> worlds = [
    WorldDefinition(
      worldId: 'world_01_crystal_haven',
      order: 1,
      name: 'Crystal Haven',
      themeSummary: 'Blue-violet crystal gardens teaching sequence and observation.',
      unlockedByDefault: true,
      totalLevels: 10,
    ),
    WorldDefinition(
      worldId: 'world_02_sky_kingdom',
      order: 2,
      name: 'Sky Kingdom',
      themeSummary: 'Floating castle paths with rotation and route planning.',
      unlockedByDefault: false,
      totalLevels: 10,
    ),
    WorldDefinition(
      worldId: 'world_03_frozen_peaks',
      order: 3,
      name: 'Frozen Peaks',
      themeSummary: 'Ice halls with mirror reflection and slippery paths.',
      unlockedByDefault: false,
      totalLevels: 10,
    ),
  ];

  static const List<LevelDefinition> crystalHavenLevels = [
    LevelDefinition(
      levelId: 'ch_01',
      worldId: 'world_01_crystal_haven',
      number: 1,
      title: 'First Chime',
      objective: 'Tap crystals #1 then #3 to awaken the garden.',
      mechanic: 'crystal_resonance',
      crystalCount: 4,
      sequence: [0, 2],
      baseXp: 50,
      parMoves: 2,
    ),
    LevelDefinition(
      levelId: 'ch_02',
      worldId: 'world_01_crystal_haven',
      number: 2,
      title: 'Twin Resonance',
      objective: 'Repeat the 3-crystal harmonic sequence.',
      mechanic: 'crystal_resonance',
      crystalCount: 4,
      sequence: [1, 3, 0],
      baseXp: 75,
      parMoves: 3,
    ),
    LevelDefinition(
      levelId: 'ch_03',
      worldId: 'world_01_crystal_haven',
      number: 3,
      title: 'Haven Gate',
      objective: 'Unlock the sanctuary seal with 4 chimes.',
      mechanic: 'crystal_resonance',
      crystalCount: 5,
      sequence: [2, 0, 4, 1],
      baseXp: 100,
      parMoves: 4,
    ),
    LevelDefinition(
      levelId: 'ch_04',
      worldId: 'world_01_crystal_haven',
      number: 4,
      title: 'Prism Echo',
      objective: 'Follow the 4-step crystal prism pattern.',
      mechanic: 'crystal_resonance',
      crystalCount: 5,
      sequence: [0, 4, 2, 3],
      baseXp: 110,
      parMoves: 4,
    ),
    LevelDefinition(
      levelId: 'ch_05',
      worldId: 'world_01_crystal_haven',
      number: 5,
      title: 'Sunken Spire',
      objective: 'Align 5 crystals across the spire ring.',
      mechanic: 'crystal_resonance',
      crystalCount: 5,
      sequence: [3, 1, 4, 0, 2],
      baseXp: 125,
      parMoves: 5,
    ),
    LevelDefinition(
      levelId: 'ch_06',
      worldId: 'world_01_crystal_haven',
      number: 6,
      title: 'Mistbridge',
      objective: 'Complete the 5-crystal bridge resonance.',
      mechanic: 'crystal_resonance',
      crystalCount: 6,
      sequence: [1, 5, 2, 4, 0],
      baseXp: 140,
      parMoves: 5,
    ),
    LevelDefinition(
      levelId: 'ch_07',
      worldId: 'world_01_crystal_haven',
      number: 7,
      title: 'Starlight Pool',
      objective: 'Match the 6-crystal starlight sequence.',
      mechanic: 'crystal_resonance',
      crystalCount: 6,
      sequence: [0, 3, 5, 1, 4, 2],
      baseXp: 155,
      parMoves: 6,
    ),
    LevelDefinition(
      levelId: 'ch_08',
      worldId: 'world_01_crystal_haven',
      number: 8,
      title: 'Amber Vault',
      objective: 'Solve the 6-step vault lock carefully.',
      mechanic: 'crystal_resonance',
      crystalCount: 6,
      sequence: [4, 2, 0, 5, 3, 1],
      baseXp: 170,
      parMoves: 6,
    ),
    LevelDefinition(
      levelId: 'ch_09',
      worldId: 'world_01_crystal_haven',
      number: 9,
      title: 'Echo Sanctum',
      objective: 'Master the 7-crystal sanctum chorus.',
      mechanic: 'crystal_resonance',
      crystalCount: 6,
      sequence: [2, 5, 1, 3, 0, 4, 2],
      baseXp: 190,
      parMoves: 7,
    ),
    LevelDefinition(
      levelId: 'ch_10',
      worldId: 'world_01_crystal_haven',
      number: 10,
      title: 'Heart of Haven',
      objective: 'Finale: complete the 7-crystal core sequence.',
      mechanic: 'crystal_resonance',
      crystalCount: 6,
      sequence: [5, 0, 3, 1, 4, 2, 5],
      baseXp: 250,
      parMoves: 7,
    ),
  ];

  static LevelDefinition? levelById(String levelId) {
    for (final lvl in crystalHavenLevels) {
      if (lvl.levelId == levelId) return lvl;
    }
    return null;
  }

  static String? nextLevelIdFor(String levelId) {
    final idx = crystalHavenLevels.indexWhere((l) => l.levelId == levelId);
    if (idx >= 0 && idx + 1 < crystalHavenLevels.length) {
      return crystalHavenLevels[idx + 1].levelId;
    }
    return null;
  }
}