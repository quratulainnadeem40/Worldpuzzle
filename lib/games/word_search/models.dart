import 'dart:math';

import 'package:flutter/material.dart';

/// Serene travel chapter palette for Word Search Explorer levels.
class WordSearchTheme {
  final String chapterName;
  final Color accent;
  final Color softTint;
  final IconData icon;

  const WordSearchTheme({
    required this.chapterName,
    required this.accent,
    required this.softTint,
    required this.icon,
  });
}

/// Curated marker highlighter colors for solved words on the board.
const List<Color> kWordHighlightPalette = [
  Color(0xFF0EA5E9), // sky blue
  Color(0xFF10B981), // meadow green
  Color(0xFFF59E0B), // warm amber
  Color(0xFFEC4899), // rose coral
  Color(0xFF8B5CF6), // soft violet
  Color(0xFF14B8A6), // coastal teal
  Color(0xFFF97316), // tangerine
  Color(0xFF6366F1), // indigo
];

/// Exact span of a placed target word on the grid.
class WordPlacement {
  final String word;
  final Point<int> start;
  final Point<int> end;

  const WordPlacement({
    required this.word,
    required this.start,
    required this.end,
  });

  List<Point<int>> get cells {
    final len = max((end.x - start.x).abs(), (end.y - start.y).abs()) + 1;
    final dr = end.x.compareTo(start.x);
    final dc = end.y.compareTo(start.y);
    return [
      for (var i = 0; i < len; i++) Point<int>(start.x + dr * i, start.y + dc * i),
    ];
  }

  bool matchesSpan(Point<int> a, Point<int> b) =>
      (a == start && b == end) || (a == end && b == start);
}

class FoundWordSpan {
  final String word;
  final Point<int> start;
  final Point<int> end;
  final Color color;

  const FoundWordSpan({
    required this.word,
    required this.start,
    required this.end,
    required this.color,
  });
}

class WordSearchLevel {
  final int number;
  final String title;
  final WordSearchTheme theme;
  final int size;
  final List<List<String>> grid;
  final List<WordPlacement> placements;

  const WordSearchLevel({
    required this.number,
    required this.title,
    required this.theme,
    required this.size,
    required this.grid,
    required this.placements,
  });

  List<String> get words => [for (final p in placements) p.word];
}
