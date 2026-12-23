import 'dart:math';

import 'package:flutter/material.dart';

enum SwipeDir { up, right, down, left }

/// Curated Androbaby-inspired warm tile palette for 2..8192+.
class Tile2048Palette {
  final Color bg;
  final Color fg;

  const Tile2048Palette(this.bg, this.fg);

  static Tile2048Palette forValue(int value) {
    return switch (value) {
      2 => const Tile2048Palette(Color(0xFFEEE4DA), Color(0xFF776E65)),
      4 => const Tile2048Palette(Color(0xFFEDE0C8), Color(0xFF776E65)),
      8 => const Tile2048Palette(Color(0xFFF2B179), Colors.white),
      16 => const Tile2048Palette(Color(0xFFF59563), Colors.white),
      32 => const Tile2048Palette(Color(0xFFF67C5F), Colors.white),
      64 => const Tile2048Palette(Color(0xFFF65E3B), Colors.white),
      128 => const Tile2048Palette(Color(0xFFEDCF72), Colors.white),
      256 => const Tile2048Palette(Color(0xFFEDCC61), Colors.white),
      512 => const Tile2048Palette(Color(0xFFEDC850), Colors.white),
      1024 => const Tile2048Palette(Color(0xFFEDC53F), Colors.white),
      2048 => const Tile2048Palette(Color(0xFFEDC22E), Colors.white),
      _ => const Tile2048Palette(Color(0xFF3C3A32), Color(0xFFF9F6F2)),
    };
  }
}

/// Represents a single tile instance so UI can animate smooth slides & merges.
class Tile2048 {
  final int id;
  final int value;
  final int row;
  final int col;
  final bool isNew;
  final bool justMerged;

  const Tile2048({
    required this.id,
    required this.value,
    required this.row,
    required this.col,
    this.isNew = false,
    this.justMerged = false,
  });

  Tile2048 copyWith({
    int? value,
    int? row,
    int? col,
    bool? isNew,
    bool? justMerged,
  }) {
    return Tile2048(
      id: id,
      value: value ?? this.value,
      row: row ?? this.row,
      col: col ?? this.col,
      isNew: isNew ?? this.isNew,
      justMerged: justMerged ?? this.justMerged,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'v': value,
        'r': row,
        'c': col,
      };

  static Tile2048 fromJson(Map<String, dynamic> json) => Tile2048(
        id: json['id'] as int,
        value: json['v'] as int,
        row: json['r'] as int,
        col: json['c'] as int,
      );
}

class Level2048Config {
  final int number;
  final String title;
  final String modeLabel;
  final int gridSize;
  final int targetTile;
  final bool isFreePlay;

  const Level2048Config({
    required this.number,
    required this.title,
    required this.modeLabel,
    required this.gridSize,
    required this.targetTile,
    this.isFreePlay = false,
  });
}

/// Immutable snapshot of a 2048 board state for Undo & persistence.
class Board2048State {
  final int gridSize;
  final List<Tile2048> tiles;
  final int score;
  final int moves;
  final int nextTileId;

  const Board2048State({
    required this.gridSize,
    required this.tiles,
    required this.score,
    required this.moves,
    required this.nextTileId,
  });

  int get highestTile {
    var best = 0;
    for (final t in tiles) {
      if (t.value > best) best = t.value;
    }
    return best;
  }

  List<List<Tile2048?>> toMatrix() {
    final matrix = List.generate(
      gridSize,
      (_) => List<Tile2048?>.filled(gridSize, null),
    );
    for (final t in tiles) {
      if (t.row >= 0 && t.row < gridSize && t.col >= 0 && t.col < gridSize) {
        matrix[t.row][t.col] = t;
      }
    }
    return matrix;
  }

  bool get canMove {
    if (tiles.length < gridSize * gridSize) return true;
    final matrix = toMatrix();
    for (var r = 0; r < gridSize; r++) {
      for (var c = 0; c < gridSize; c++) {
        final cur = matrix[r][c]?.value;
        if (cur == null) return true;
        if (r + 1 < gridSize && matrix[r + 1][c]?.value == cur) return true;
        if (c + 1 < gridSize && matrix[r][c + 1]?.value == cur) return true;
      }
    }
    return false;
  }

  Map<String, dynamic> toJson() => {
        'size': gridSize,
        'score': score,
        'moves': moves,
        'nextId': nextTileId,
        'tiles': [for (final t in tiles) t.toJson()],
      };

  static Board2048State? fromJson(Map<String, dynamic> json) {
    final size = json['size'];
    final score = json['score'];
    final moves = json['moves'];
    final nextId = json['nextId'];
    final rawTiles = json['tiles'];
    if (size is! int ||
        score is! int ||
        moves is! int ||
        nextId is! int ||
        rawTiles is! List) {
      return null;
    }
    final tiles = <Tile2048>[
      for (final item in rawTiles)
        if (item is Map<String, dynamic>) Tile2048.fromJson(item),
    ];
    return Board2048State(
      gridSize: size,
      tiles: tiles,
      score: score,
      moves: moves,
      nextTileId: nextId,
    );
  }
}

/// Pure 2048 slide/merge engine with deterministic testing support.
class Game2048Engine {
  Game2048Engine._();

  static Board2048State createInitial(int gridSize, {Random? rng}) {
    final random = rng ?? Random();
    var state = Board2048State(
      gridSize: gridSize,
      tiles: const [],
      score: 0,
      moves: 0,
      nextTileId: 1,
    );
    state = _spawnTile(state, random);
    state = _spawnTile(state, random);
    return state;
  }

  static Board2048State _spawnTile(Board2048State state, Random rng) {
    final occupied = <(int, int)>{
      for (final t in state.tiles) (t.row, t.col),
    };
    final empty = <(int, int)>[];
    for (var r = 0; r < state.gridSize; r++) {
      for (var c = 0; c < state.gridSize; c++) {
        if (!occupied.contains((r, c))) empty.add((r, c));
      }
    }
    if (empty.isEmpty) return state;

    final pick = empty[rng.nextInt(empty.length)];
    final value = rng.nextInt(10) == 0 ? 4 : 2;
    return Board2048State(
      gridSize: state.gridSize,
      tiles: [
        ...state.tiles,
        Tile2048(
          id: state.nextTileId,
          value: value,
          row: pick.$1,
          col: pick.$2,
          isNew: true,
        ),
      ],
      score: state.score,
      moves: state.moves,
      nextTileId: state.nextTileId + 1,
    );
  }

  /// Applies [dir] swipe. Returns `(nextState, didMove, mergedPoints)`.
  static (Board2048State, bool, int) slide(
    Board2048State state,
    SwipeDir dir, {
    Random? rng,
  }) {
    final n = state.gridSize;
    final matrix = state.toMatrix();
    final nextTiles = <Tile2048>[];
    var gainedScore = 0;
    var nextId = state.nextTileId;
    var changed = false;

    for (var line = 0; line < n; line++) {
      final lineTiles = <Tile2048>[];
      for (var step = 0; step < n; step++) {
        final (r, c) = switch (dir) {
          SwipeDir.left => (line, step),
          SwipeDir.right => (line, n - 1 - step),
          SwipeDir.up => (step, line),
          SwipeDir.down => (n - 1 - step, line),
        };
        final tile = matrix[r][c];
        if (tile != null) lineTiles.add(tile);
      }

      var targetIdx = 0;
      var i = 0;
      while (i < lineTiles.length) {
        final first = lineTiles[i];
        final (destR, destC) = switch (dir) {
          SwipeDir.left => (line, targetIdx),
          SwipeDir.right => (line, n - 1 - targetIdx),
          SwipeDir.up => (targetIdx, line),
          SwipeDir.down => (n - 1 - targetIdx, line),
        };

        if (i + 1 < lineTiles.length && lineTiles[i + 1].value == first.value) {
          final second = lineTiles[i + 1];
          final mergedValue = first.value * 2;
          gainedScore += mergedValue;
          changed = true;
          final survivingId =
              (first.row != destR || first.col != destC) ? first.id : second.id;
          nextTiles.add(
            Tile2048(
              id: survivingId,
              value: mergedValue,
              row: destR,
              col: destC,
              justMerged: true,
            ),
          );
          i += 2;
        } else {
          if (first.row != destR || first.col != destC) changed = true;
          nextTiles.add(
            first.copyWith(
              row: destR,
              col: destC,
              isNew: false,
              justMerged: false,
            ),
          );
          i += 1;
        }
        targetIdx++;
      }
    }

    if (!changed) {
      return (state, false, 0);
    }

    final movedState = Board2048State(
      gridSize: n,
      tiles: nextTiles,
      score: state.score + gainedScore,
      moves: state.moves + 1,
      nextTileId: nextId,
    );
    final afterSpawn = _spawnTile(movedState, rng ?? Random());
    return (afterSpawn, true, gainedScore);
  }
}
