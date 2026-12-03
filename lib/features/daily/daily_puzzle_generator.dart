import 'package:world_puzzle/features/worlds/domain/world_level_model.dart';

abstract final class DailyPuzzleGenerator {
  static String dateKey(DateTime now) {
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static LevelDefinition forDate(DateTime date) {
    final key = dateKey(date);
    var hash = 17;
    for (final codeUnit in key.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7fffffff;
    }

    const crystalCount = 5;
    const seqLength = 4;
    final sequence = <int>[];
    var state = hash;
    for (var i = 0; i < seqLength; i++) {
      state = (state * 1103515245 + 12345) & 0x7fffffff;
      sequence.add(state % crystalCount);
    }

    return LevelDefinition(
      levelId: 'daily_$key',
      worldId: 'world_01_crystal_haven',
      number: 0,
      title: 'Daily Challenge ($key)',
      objective: 'Solve today\'s 4-crystal sequence to earn bonus XP.',
      mechanic: 'crystal_resonance',
      crystalCount: crystalCount,
      sequence: sequence,
      baseXp: 120,
      parMoves: seqLength,
    );
  }
}