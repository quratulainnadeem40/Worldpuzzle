import 'dart:math';

import 'package:flutter/material.dart';

import 'models.dart';

class _TopicSpec {
  final String title;
  final int size;
  final int chapterIndex;
  final List<String> words;

  const _TopicSpec(this.title, this.size, this.chapterIndex, this.words);
}

const List<WordSearchTheme> kWordSearchChapters = [
  WordSearchTheme(
    chapterName: 'Meadow Morning',
    accent: Color(0xFF2E7D5B),
    softTint: Color(0xFFEAF5EF),
    icon: Icons.park_rounded,
  ),
  WordSearchTheme(
    chapterName: 'Coastal Breeze',
    accent: Color(0xFF0F766E),
    softTint: Color(0xFFE6F4F3),
    icon: Icons.sailing_rounded,
  ),
  WordSearchTheme(
    chapterName: 'Autumn Orchard',
    accent: Color(0xFFB45309),
    softTint: Color(0xFFFCF3E6),
    icon: Icons.wb_sunny_rounded,
  ),
  WordSearchTheme(
    chapterName: 'Alpine Dusk',
    accent: Color(0xFF3730A3),
    softTint: Color(0xFFEEF0FB),
    icon: Icons.landscape_rounded,
  ),
];

const List<_TopicSpec> _kTopics = [
  _TopicSpec('Morning Cafe', 6, 0, ['COFFEE', 'TOAST', 'LATTE', 'CREAM', 'SUGAR']),
  _TopicSpec('Forest Trail', 6, 0, ['PINE', 'MOSS', 'DEER', 'FERN', 'RIVER', 'TRAIL']),
  _TopicSpec('Ocean Cove', 7, 1, ['CORAL', 'WHALE', 'SHELL', 'PEARL', 'TIDE', 'WAVE']),
  _TopicSpec('Orchard Harvest', 7, 2, ['APPLE', 'PEACH', 'MANGO', 'GRAPE', 'BERRY', 'HONEY']),
  _TopicSpec('Night Sky', 7, 3, ['COMET', 'ORBIT', 'LUNAR', 'STAR', 'PLANET', 'NOVA']),
  _TopicSpec('Spice Kitchen', 8, 2, ['CUMIN', 'BASIL', 'THYME', 'GARLIC', 'PEPPER', 'CLOVE', 'SAGE']),
  _TopicSpec('Savanna Safari', 8, 0, ['ZEBRA', 'LION', 'GIRAFFE', 'HYENA', 'EAGLE', 'VIPER', 'HERD']),
  _TopicSpec('Cozy Home', 8, 2, ['SOFA', 'LAMP', 'QUILT', 'SHELF', 'CLOCK', 'CANDLE', 'RUG']),
  _TopicSpec('Music Studio', 8, 3, ['PIANO', 'CHORD', 'TEMPO', 'DRUM', 'FLUTE', 'VIOLIN', 'BEAT']),
  _TopicSpec('Mountain Peak', 8, 3, ['RIDGE', 'GLACIER', 'SUMMIT', 'CLIFF', 'VALLEY', 'SNOW', 'PEAK']),
  _TopicSpec('Artisan Bakery', 9, 2, ['BREAD', 'MUFFIN', 'SCONE', 'BAGEL', 'DONUT', 'PRETZEL', 'TART']),
  _TopicSpec('Rainy Weather', 9, 1, ['DRIZZLE', 'THUNDER', 'CLOUD', 'BREEZE', 'MIST', 'PUDDLE', 'STORM']),
  _TopicSpec('Precious Gems', 9, 3, ['RUBY', 'TOPAZ', 'AMBER', 'QUARTZ', 'EMERALD', 'OPAL', 'JADE']),
  _TopicSpec('Garden Blooms', 9, 0, ['TULIP', 'DAISY', 'ORCHID', 'LILY', 'LOTUS', 'JASMINE', 'ROSE']),
  _TopicSpec('Art Studio', 9, 2, ['BRUSH', 'CANVAS', 'EASEL', 'SKETCH', 'SHADE', 'PASTEL', 'INK']),
  _TopicSpec('Desert Oasis', 9, 2, ['CACTUS', 'DUNES', 'PALM', 'MIRAGE', 'CAMEL', 'SAND', 'HEAT']),
  _TopicSpec('Winter Cabin', 9, 3, ['FROST', 'CEDAR', 'HEARTH', 'SCARF', 'MITTEN', 'COCOA', 'CHILL']),
  _TopicSpec('Science Lab', 10, 1, ['ATOM', 'BEAKER', 'PRISM', 'ORBITAL', 'MAGNET', 'PROTON', 'LASER', 'CELL']),
  _TopicSpec('Harbor Voyage', 10, 1, ['ANCHOR', 'COMPASS', 'DECK', 'BEACON', 'HARBOR', 'VESSEL', 'ROPE', 'MAST']),
  _TopicSpec('World Capitals', 10, 0, ['PARIS', 'TOKYO', 'CAIRO', 'ROME', 'BERLIN', 'MADRID', 'SEOUL', 'OSLO']),
];

class WordSearchLevels {
  WordSearchLevels._();

  static const int curatedCount = 20;

  static WordSearchLevel forNumber(int number) {
    final lvl = number < 1 ? 1 : number;
    final topic = _kTopics[(lvl - 1) % _kTopics.length];
    final theme = kWordSearchChapters[topic.chapterIndex % kWordSearchChapters.length];
    final allowDiagonal = lvl >= 2;
    final allowReverse = lvl >= 4;

    final sortedWords = List<String>.from(topic.words)
      ..sort((a, b) => b.length.compareTo(a.length));

    final (grid, placements) = _generateGrid(
      seed: lvl * 7919,
      size: topic.size,
      words: sortedWords,
      allowDiagonal: allowDiagonal,
      allowReverse: allowReverse,
    );

    return WordSearchLevel(
      number: lvl,
      title: lvl <= curatedCount ? topic.title : '${topic.title} II',
      theme: theme,
      size: topic.size,
      grid: grid,
      placements: placements,
    );
  }

  static (List<List<String>>, List<WordPlacement>) _generateGrid({
    required int seed,
    required int size,
    required List<String> words,
    required bool allowDiagonal,
    required bool allowReverse,
  }) {
    final dirs = <Point<int>>[
      const Point(0, 1), // right
      const Point(1, 0), // down
      if (allowDiagonal) const Point(1, 1),
      if (allowDiagonal) const Point(1, -1),
      if (allowReverse) const Point(0, -1),
      if (allowReverse) const Point(-1, 0),
      if (allowDiagonal && allowReverse) const Point(-1, -1),
      if (allowDiagonal && allowReverse) const Point(-1, 1),
    ];

    for (var retry = 0; retry < 16; retry++) {
      final rng = Random(seed + retry * 101);
      final grid = List.generate(size, (_) => List.filled(size, ''));
      final placed = <WordPlacement>[];
      var allPlaced = true;

      for (final word in words) {
        if (word.length > size) {
          allPlaced = false;
          break;
        }
        final placement = _placeWord(grid, size, word, dirs, rng);
        if (placement == null) {
          allPlaced = false;
          break;
        }
        placed.add(placement);
      }

      if (allPlaced) {
        const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
        // Bias filler letters slightly toward letters present in the theme so
        // boards feel more engaging and realistic.
        final wordLetters = words.join();
        for (var r = 0; r < size; r++) {
          for (var c = 0; c < size; c++) {
            if (grid[r][c].isEmpty) {
              if (wordLetters.isNotEmpty && rng.nextInt(10) < 4) {
                grid[r][c] = wordLetters[rng.nextInt(wordLetters.length)];
              } else {
                grid[r][c] = alphabet[rng.nextInt(alphabet.length)];
              }
            }
          }
        }
        return (grid, placed);
      }
    }

    // Guaranteed fallback: horizontal rows without collision.
    final fallbackGrid = List.generate(
      size,
      (r) => List.generate(size, (c) => String.fromCharCode(65 + ((r * 7 + c * 3) % 26))),
    );
    final fallbackPlaced = <WordPlacement>[];
    for (var i = 0; i < words.length && i < size; i++) {
      final w = words[i].substring(0, min(words[i].length, size));
      for (var c = 0; c < w.length; c++) {
        fallbackGrid[i][c] = w[c];
      }
      fallbackPlaced.add(
        WordPlacement(
          word: w,
          start: Point<int>(i, 0),
          end: Point<int>(i, w.length - 1),
        ),
      );
    }
    return (fallbackGrid, fallbackPlaced);
  }

  static WordPlacement? _placeWord(
    List<List<String>> grid,
    int size,
    String word,
    List<Point<int>> dirs,
    Random rng,
  ) {
    final candidates = <(WordPlacement, int)>[];

    for (final dir in dirs) {
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          final endR = r + dir.x * (word.length - 1);
          final endC = c + dir.y * (word.length - 1);
          if (endR < 0 || endR >= size || endC < 0 || endC >= size) continue;

          var overlaps = 0;
          var valid = true;
          for (var i = 0; i < word.length; i++) {
            final existing = grid[r + dir.x * i][c + dir.y * i];
            if (existing.isNotEmpty) {
              if (existing == word[i]) {
                overlaps++;
              } else {
                valid = false;
                break;
              }
            }
          }
          if (valid) {
            candidates.add((
              WordPlacement(
                word: word,
                start: Point<int>(r, c),
                end: Point<int>(endR, endC),
              ),
              overlaps,
            ));
          }
        }
      }
    }

    if (candidates.isEmpty) return null;

    // Prefer placements that intersect existing words cleanly, with jitter.
    candidates.sort((a, b) => b.$2.compareTo(a.$2));
    final bestOverlap = candidates.first.$2;
    final topPool = candidates.where((c) => c.$2 >= max(0, bestOverlap - 1)).toList();
    final chosen = topPool[rng.nextInt(topPool.length)].$1;

    for (var i = 0; i < word.length; i++) {
      final cells = chosen.cells;
      grid[cells[i].x][cells[i].y] = word[i];
    }
    return chosen;
  }
}
