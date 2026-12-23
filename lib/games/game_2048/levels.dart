import 'models.dart';

/// Structured progression levels + Androbaby board size presets for 2048.
class Levels2048 {
  Levels2048._();

  static const List<Level2048Config> curatedLevels = [
    Level2048Config(
      number: 1,
      title: 'First Merge',
      modeLabel: '4×4 Classic',
      gridSize: 4,
      targetTile: 256,
    ),
    Level2048Config(
      number: 2,
      title: 'Classic Warmup',
      modeLabel: '4×4 Classic',
      gridSize: 4,
      targetTile: 512,
    ),
    Level2048Config(
      number: 3,
      title: 'Halfway Milestone',
      modeLabel: '4×4 Classic',
      gridSize: 4,
      targetTile: 1024,
    ),
    Level2048Config(
      number: 4,
      title: 'The Original 2048',
      modeLabel: '4×4 Classic',
      gridSize: 4,
      targetTile: 2048,
    ),
    Level2048Config(
      number: 5,
      title: 'Overdrive 4096',
      modeLabel: '4×4 Classic',
      gridSize: 4,
      targetTile: 4096,
    ),
    Level2048Config(
      number: 6,
      title: 'Tiny Pocket 128',
      modeLabel: '3×3 Tiny',
      gridSize: 3,
      targetTile: 128,
    ),
    Level2048Config(
      number: 7,
      title: 'Tiny Pocket 256',
      modeLabel: '3×3 Tiny',
      gridSize: 3,
      targetTile: 256,
    ),
    Level2048Config(
      number: 8,
      title: 'Big Board Run',
      modeLabel: '5×5 Big',
      gridSize: 5,
      targetTile: 2048,
    ),
    Level2048Config(
      number: 9,
      title: 'Power Stack',
      modeLabel: '5×5 Big',
      gridSize: 5,
      targetTile: 4096,
    ),
    Level2048Config(
      number: 10,
      title: 'Titan 8192',
      modeLabel: '5×5 Big',
      gridSize: 5,
      targetTile: 8192,
    ),
    Level2048Config(
      number: 11,
      title: 'Bigger Arena',
      modeLabel: '6×6 Bigger',
      gridSize: 6,
      targetTile: 4096,
    ),
    Level2048Config(
      number: 12,
      title: 'Huge Marathon',
      modeLabel: '8×8 Huge',
      gridSize: 8,
      targetTile: 8192,
    ),
  ];

  static const List<Level2048Config> freePlaySizes = [
    Level2048Config(
      number: 103,
      title: 'Tiny Free Play',
      modeLabel: '3×3 Tiny',
      gridSize: 3,
      targetTile: 256,
      isFreePlay: true,
    ),
    Level2048Config(
      number: 104,
      title: 'Classic Free Play',
      modeLabel: '4×4 Classic',
      gridSize: 4,
      targetTile: 2048,
      isFreePlay: true,
    ),
    Level2048Config(
      number: 105,
      title: 'Big Free Play',
      modeLabel: '5×5 Big',
      gridSize: 5,
      targetTile: 2048,
      isFreePlay: true,
    ),
    Level2048Config(
      number: 106,
      title: 'Bigger Free Play',
      modeLabel: '6×6 Bigger',
      gridSize: 6,
      targetTile: 4096,
      isFreePlay: true,
    ),
    Level2048Config(
      number: 108,
      title: 'Huge Free Play',
      modeLabel: '8×8 Huge',
      gridSize: 8,
      targetTile: 8192,
      isFreePlay: true,
    ),
  ];

  static Level2048Config forNumber(int number) {
    for (final free in freePlaySizes) {
      if (free.number == number) return free;
    }
    if (number >= 1 && number <= curatedLevels.length) {
      return curatedLevels[number - 1];
    }
    final sizeCycle = [4, 5, 6, 8];
    final size = sizeCycle[(number - 1) % sizeCycle.length];
    final target = size >= 6 ? 8192 : (size == 5 ? 4096 : 2048);
    return Level2048Config(
      number: number,
      title: 'Master Stage #$number',
      modeLabel: '$size×$size Master',
      gridSize: size,
      targetTile: target,
    );
  }
}
