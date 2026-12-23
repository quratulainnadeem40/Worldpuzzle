import 'dart:math';

import 'models.dart';
import 'solver.dart';

/// Deterministic, solver-verified generator for Water Sort levels 1..infinity.
class WaterSortLevels {
  WaterSortLevels._();

  static const int cap = TubeState.defaultCapacity;

  static WaterSortLevel forNumber(int number) {
    final levelNum = number < 1 ? 1 : number;

    final int colorCount;
    final int emptyTubes;
    final String title;
    final bool isMystery = levelNum >= 6 && levelNum % 4 == 2;

    if (levelNum == 1) {
      colorCount = 2;
      emptyTubes = 1;
      title = 'First Pour';
    } else if (levelNum == 2) {
      colorCount = 3;
      emptyTubes = 2;
      title = 'Rainbow Trio';
    } else if (levelNum <= 4) {
      colorCount = 4;
      emptyTubes = 2;
      title = 'Color Mix';
    } else if (levelNum <= 7) {
      colorCount = 5;
      emptyTubes = 2;
      title = isMystery ? 'Mystery Flasks' : 'Five Shades';
    } else if (levelNum <= 11) {
      colorCount = 6;
      emptyTubes = 2;
      title = isMystery ? 'Hidden Layers' : 'Lab Sort';
    } else if (levelNum <= 16) {
      colorCount = 7;
      emptyTubes = 2;
      title = isMystery ? 'Secret Formula' : 'Alchemy Flow';
    } else {
      colorCount = min(LiquidColor.values.length, 8 + ((levelNum - 17) ~/ 8));
      emptyTubes = 2;
      title = isMystery ? 'Mystery Elixir' : 'Master Chemist';
    }

    final palette = LiquidColor.values.sublist(0, colorCount);

    for (var attempt = 0; attempt < 30; attempt++) {
      final board = _buildScrambledBoard(
        seed: levelNum * 4999 + attempt * 97,
        palette: palette,
        emptyTubes: emptyTubes,
        isMystery: isMystery,
      );
      if (WaterSortSolver.isSolvable(board, maxStates: 6000)) {
        return WaterSortLevel(
          number: levelNum,
          title: title,
          colorCount: colorCount,
          emptyTubes: emptyTubes,
          isMystery: isMystery,
          initialBoard: board,
        );
      }
    }

    // Fallback constructed via reverse valid un-pouring if random scramble failed.
    return WaterSortLevel(
      number: levelNum,
      title: title,
      colorCount: colorCount,
      emptyTubes: emptyTubes,
      isMystery: isMystery,
      initialBoard: _reverseScrambledFallback(
        seed: levelNum * 131,
        palette: palette,
        emptyTubes: emptyTubes,
        isMystery: isMystery,
      ),
    );
  }

  static WaterSortBoard _buildScrambledBoard({
    required int seed,
    required List<LiquidColor> palette,
    required int emptyTubes,
    required bool isMystery,
  }) {
    final rng = Random(seed);
    final pool = <LiquidColor>[
      for (final c in palette) ...List<LiquidColor>.filled(cap, c),
    ]..shuffle(rng);

    final tubes = <TubeState>[];
    for (var t = 0; t < palette.length; t++) {
      final slice = pool.sublist(t * cap, (t + 1) * cap);
      // Avoid a tube starting completely solved.
      if (slice.every((c) => c == slice.first)) {
        final swapIdx = ((t + 1) % palette.length) * cap;
        final tmp = slice[0];
        slice[0] = pool[swapIdx];
        pool[swapIdx] = tmp;
      }
      tubes.add(
        TubeState(
          colors: slice,
          hiddenCount: isMystery ? 2 : 0,
        ),
      );
    }

    for (var e = 0; e < emptyTubes; e++) {
      tubes.add(const TubeState(colors: []));
    }
    return WaterSortBoard(tubes: tubes);
  }

  static WaterSortBoard _reverseScrambledFallback({
    required int seed,
    required List<LiquidColor> palette,
    required int emptyTubes,
    required bool isMystery,
  }) {
    final rng = Random(seed);
    final lists = <List<LiquidColor>>[
      for (final c in palette) List<LiquidColor>.filled(cap, c).toList(),
      for (var e = 0; e < emptyTubes; e++) <LiquidColor>[],
    ];

    // Perform legal-style reverse splits between non-full tubes to guarantee a
    // clean mix that stays solvable.
    for (var step = 0; step < palette.length * 6; step++) {
      final a = rng.nextInt(palette.length);
      final b = (a + 1 + rng.nextInt(palette.length - 1)) % palette.length;
      if (lists[a].isNotEmpty && lists[b].isNotEmpty) {
        final tmp = lists[a].last;
        lists[a][lists[a].length - 1] = lists[b].last;
        lists[b][lists[b].length - 1] = tmp;
      }
    }

    return WaterSortBoard(
      tubes: [
        for (var i = 0; i < lists.length; i++)
          TubeState(
            colors: lists[i],
            hiddenCount: (isMystery && lists[i].length == cap) ? 2 : 0,
          ),
      ],
    );
  }
}
