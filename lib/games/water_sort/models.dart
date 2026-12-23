import 'dart:math';

import 'package:flutter/material.dart';

/// Vibrant liquid colors used in Water Sort test tubes.
enum LiquidColor {
  red,
  blue,
  green,
  yellow,
  purple,
  orange,
  cyan,
  pink,
  lime,
  teal,
}

extension LiquidColorStyle on LiquidColor {
  String get label => switch (this) {
        LiquidColor.red => 'Red',
        LiquidColor.blue => 'Blue',
        LiquidColor.green => 'Green',
        LiquidColor.yellow => 'Yellow',
        LiquidColor.purple => 'Purple',
        LiquidColor.orange => 'Orange',
        LiquidColor.cyan => 'Cyan',
        LiquidColor.pink => 'Pink',
        LiquidColor.lime => 'Lime',
        LiquidColor.teal => 'Teal',
      };

  Color get body => switch (this) {
        LiquidColor.red => const Color(0xFFEF4444),
        LiquidColor.blue => const Color(0xFF2563EB),
        LiquidColor.green => const Color(0xFF16A34A),
        LiquidColor.yellow => const Color(0xFFFACC15),
        LiquidColor.purple => const Color(0xFF9333EA),
        LiquidColor.orange => const Color(0xFFF97316),
        LiquidColor.cyan => const Color(0xFF06B6D4),
        LiquidColor.pink => const Color(0xFFEC4899),
        LiquidColor.lime => const Color(0xFF84CC16),
        LiquidColor.teal => const Color(0xFF0D9488),
      };

  Color get meniscus => switch (this) {
        LiquidColor.red => const Color(0xFFFCA5A5),
        LiquidColor.blue => const Color(0xFF93C5FD),
        LiquidColor.green => const Color(0xFF86EFAC),
        LiquidColor.yellow => const Color(0xFFFEF08A),
        LiquidColor.purple => const Color(0xFFD8B4FE),
        LiquidColor.orange => const Color(0xFFFDBA74),
        LiquidColor.cyan => const Color(0xFF67E8F9),
        LiquidColor.pink => const Color(0xFFF9A8D4),
        LiquidColor.lime => const Color(0xFFBEF264),
        LiquidColor.teal => const Color(0xFF5EEAD4),
      };

  Color get deep => switch (this) {
        LiquidColor.red => const Color(0xFFB91C1C),
        LiquidColor.blue => const Color(0xFF1E40AF),
        LiquidColor.green => const Color(0xFF14532D),
        LiquidColor.yellow => const Color(0xFFCA8A04),
        LiquidColor.purple => const Color(0xFF6B21A8),
        LiquidColor.orange => const Color(0xFFC2410C),
        LiquidColor.cyan => const Color(0xFF0E7490),
        LiquidColor.pink => const Color(0xFFBE185D),
        LiquidColor.lime => const Color(0xFF4D7C0F),
        LiquidColor.teal => const Color(0xFF115E59),
      };
}

/// Immutable state of a single test tube (bottom-to-top list of liquids).
class TubeState {
  static const int defaultCapacity = 4;

  final List<LiquidColor> colors;
  final int capacity;

  /// Number of layers from the bottom (`0..hiddenCount-1`) currently hidden
  /// as `?` mystery layers until uncovered to the top.
  final int hiddenCount;

  const TubeState({
    required this.colors,
    this.capacity = defaultCapacity,
    this.hiddenCount = 0,
  });

  bool get isEmpty => colors.isEmpty;
  bool get isFull => colors.length >= capacity;
  int get freeSpace => max(0, capacity - colors.length);
  LiquidColor? get topColor => colors.isEmpty ? null : colors.last;

  bool get isUniform =>
      colors.isNotEmpty && colors.every((c) => c == colors.first);

  bool get isCompleted => colors.length == capacity && isUniform;

  /// Contiguous visible units of [topColor] at the top of this tube.
  /// Hidden layers beneath never merge automatically until revealed.
  int get topRunLength {
    if (colors.isEmpty) return 0;
    final top = colors.last;
    var count = 0;
    for (var i = colors.length - 1; i >= hiddenCount; i--) {
      if (colors[i] == top) {
        count++;
      } else {
        break;
      }
    }
    return count;
  }

  bool isHiddenAt(int index) => index < hiddenCount;

  TubeState copyWith({
    List<LiquidColor>? colors,
    int? hiddenCount,
  }) {
    final nextColors = colors ?? this.colors;
    // Never leave the top-most liquid hidden once exposed.
    final maxAllowedHidden = max(0, nextColors.length - 1);
    final nextHidden = min(hiddenCount ?? this.hiddenCount, maxAllowedHidden);
    return TubeState(
      colors: nextColors,
      capacity: capacity,
      hiddenCount: nextHidden,
    );
  }
}

/// Pure, immutable Water Sort board engine.
class WaterSortBoard {
  final List<TubeState> tubes;

  const WaterSortBoard({required this.tubes});

  bool get isSolved =>
      tubes.every((tube) => tube.isEmpty || tube.isCompleted);

  /// Returns true if pouring from [from] to [to] is a valid, meaningful move.
  bool canPour(int from, int to) {
    if (from == to || from < 0 || to < 0) return false;
    if (from >= tubes.length || to >= tubes.length) return false;

    final src = tubes[from];
    final dst = tubes[to];
    if (src.isEmpty || dst.freeSpace <= 0) return false;
    if (src.isCompleted) return false;

    // Avoid pointless move of pouring a purely monochrome stack into an empty tube.
    if (dst.isEmpty && src.isUniform && src.hiddenCount == 0) {
      return false;
    }

    return dst.isEmpty || dst.topColor == src.topColor;
  }

  /// Returns a helpful reason when [canPour] is false, or null if valid.
  String? invalidPourReason(int from, int to) {
    if (from == to) return null;
    final src = tubes[from];
    final dst = tubes[to];
    if (src.isCompleted) return 'This bottle is already complete!';
    if (dst.freeSpace <= 0) return 'Target bottle is full!';
    if (!dst.isEmpty && dst.topColor != src.topColor) {
      return 'Top liquid colors must match!';
    }
    if (dst.isEmpty && src.isUniform && src.hiddenCount == 0) {
      return 'Already grouped in its own bottle';
    }
    return null;
  }

  /// Pours matching top units from [from] into [to] and returns the next board
  /// along with how many units were poured.
  (WaterSortBoard, int) pour(int from, int to) {
    if (!canPour(from, to)) return (this, 0);

    final src = tubes[from];
    final dst = tubes[to];
    final units = min(src.topRunLength, dst.freeSpace);
    if (units <= 0) return (this, 0);

    final color = src.topColor!;
    final nextSrcColors = src.colors.sublist(0, src.colors.length - units);
    final nextDstColors = [
      ...dst.colors,
      ...List<LiquidColor>.filled(units, color),
    ];

    final nextTubes = [
      for (var i = 0; i < tubes.length; i++)
        if (i == from)
          src.copyWith(colors: nextSrcColors)
        else if (i == to)
          dst.copyWith(colors: nextDstColors)
        else
          tubes[i],
    ];
    return (WaterSortBoard(tubes: nextTubes), units);
  }

  /// Appends a fresh empty test tube booster.
  WaterSortBoard withExtraTube() {
    return WaterSortBoard(
      tubes: [
        ...tubes,
        const TubeState(colors: []),
      ],
    );
  }

  bool get hasAnyLegalMove {
    for (var i = 0; i < tubes.length; i++) {
      for (var j = 0; j < tubes.length; j++) {
        if (canPour(i, j)) return true;
      }
    }
    return false;
  }
}

class WaterSortLevel {
  final int number;
  final String title;
  final int colorCount;
  final int emptyTubes;
  final bool isMystery;
  final WaterSortBoard initialBoard;

  const WaterSortLevel({
    required this.number,
    required this.title,
    required this.colorCount,
    required this.emptyTubes,
    this.isMystery = false,
    required this.initialBoard,
  });
}
