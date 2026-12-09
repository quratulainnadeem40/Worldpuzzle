class JunglePathPair {
  final String name;
  final int color;
  final List<int> solution;

  const JunglePathPair({
    required this.name,
    required this.color,
    required this.solution,
  });

  int get start => solution.first;
  int get goal => solution.last;
}

class JunglePathLevel {
  final int number;
  final String name;
  final String difficulty;
  final String instruction;
  final int rows;
  final int columns;
  final Set<int> obstacles;
  final List<JunglePathPair> pairs;

  const JunglePathLevel({
    required this.number,
    required this.name,
    required this.difficulty,
    required this.instruction,
    required this.rows,
    required this.columns,
    required this.obstacles,
    required this.pairs,
  });

  int get cellCount => rows * columns;
}

class JunglePathRules {
  static bool isAdjacent(int first, int second, int columns) {
    final firstRow = first ~/ columns;
    final firstColumn = first % columns;
    final secondRow = second ~/ columns;
    final secondColumn = second % columns;
    return (firstRow - secondRow).abs() + (firstColumn - secondColumn).abs() ==
        1;
  }

  static bool isValidRoute(
    JunglePathLevel level,
    JunglePathPair pair,
    List<int> route, {
    Set<int> occupiedCells = const {},
  }) {
    if (route.length < 2) return false;
    final startsAtMatchingEndpoint =
        (route.first == pair.start && route.last == pair.goal) ||
            (route.first == pair.goal && route.last == pair.start);
    if (!startsAtMatchingEndpoint) return false;

    final visited = <int>{};
    for (var index = 0; index < route.length; index++) {
      final cell = route[index];
      if (cell < 0 ||
          cell >= level.cellCount ||
          level.obstacles.contains(cell) ||
          occupiedCells.contains(cell) ||
          !visited.add(cell)) {
        return false;
      }
      if (index > 0 && !isAdjacent(route[index - 1], cell, level.columns)) {
        return false;
      }
      if (index < route.length - 1 &&
          level.pairs.any(
            (other) =>
                other != pair && (other.start == cell || other.goal == cell),
          )) {
        return false;
      }
    }
    return true;
  }

  static bool isSolvedConfiguration(JunglePathLevel level) {
    final occupied = <int>{};
    for (final pair in level.pairs) {
      if (!isValidRoute(
        level,
        pair,
        pair.solution,
        occupiedCells: occupied,
      )) {
        return false;
      }
      occupied.addAll(pair.solution);
    }
    return true;
  }
}

const List<JunglePathLevel> junglePathLevels = [
  JunglePathLevel(
    number: 1,
    name: 'Jungle Trail',
    difficulty: 'VERY EASY',
    instruction: 'Drag each glowing vine between matching fruit.',
    rows: 4,
    columns: 4,
    obstacles: {4, 5, 8, 9, 10},
    pairs: [
      JunglePathPair(name: 'Emerald', color: 0, solution: [0, 1, 2, 6]),
      JunglePathPair(name: 'River', color: 1, solution: [3, 7, 11]),
      JunglePathPair(name: 'Orchid', color: 2, solution: [12, 13, 14, 15]),
    ],
  ),
  JunglePathLevel(
    number: 2,
    name: 'River Crossing',
    difficulty: 'EASY',
    instruction: 'Wind around the river stones to reach every matching fruit.',
    rows: 5,
    columns: 5,
    obstacles: {5, 6, 11, 17, 22},
    pairs: [
      JunglePathPair(name: 'Sunfruit', color: 3, solution: [0, 1, 2, 7, 12]),
      JunglePathPair(name: 'Fern', color: 4, solution: [4, 9, 14, 19]),
      JunglePathPair(name: 'Orchid', color: 2, solution: [20, 21, 16, 15, 10]),
      JunglePathPair(name: 'Lagoon', color: 1, solution: [24, 23, 18, 13, 8]),
    ],
  ),
  JunglePathLevel(
    number: 3,
    name: 'Hidden Forest',
    difficulty: 'EASY',
    instruction: 'Find clear winding routes through the forest rocks.',
    rows: 5,
    columns: 5,
    obstacles: {6, 11, 16, 23},
    pairs: [
      JunglePathPair(name: 'Emerald', color: 0, solution: [2, 1, 0, 5, 10, 15]),
      JunglePathPair(name: 'Lagoon', color: 1, solution: [4, 3, 8, 13, 18]),
      JunglePathPair(
          name: 'Sunfruit', color: 3, solution: [20, 21, 22, 17, 12, 7]),
      JunglePathPair(name: 'Orchid', color: 2, solution: [24, 19, 14, 9]),
    ],
  ),
  JunglePathLevel(
    number: 4,
    name: 'Jungle Bridge',
    difficulty: 'MEDIUM',
    instruction: 'Plan each turn carefully to cross the narrow bridges.',
    rows: 6,
    columns: 6,
    obstacles: {4, 10, 16, 22, 28, 34},
    pairs: [
      JunglePathPair(name: 'Emerald', color: 0, solution: [0, 1, 2, 8, 14, 20]),
      JunglePathPair(
          name: 'Lagoon', color: 1, solution: [5, 11, 17, 23, 29, 35]),
      JunglePathPair(
          name: 'Orchid', color: 2, solution: [30, 31, 25, 19, 13, 7]),
      JunglePathPair(
        name: 'Sunfruit',
        color: 3,
        solution: [33, 32, 26, 27, 21, 15, 9, 3],
      ),
    ],
  ),
  JunglePathLevel(
    number: 5,
    name: 'Ancient Temple',
    difficulty: 'MEDIUM',
    instruction: 'Connect five relics without crossing another vine.',
    rows: 6,
    columns: 6,
    obstacles: {4, 8, 10, 14, 20, 26, 28, 34},
    pairs: [
      JunglePathPair(name: 'Emerald', color: 0, solution: [0, 1, 2, 3, 9, 15]),
      JunglePathPair(
          name: 'Lagoon', color: 1, solution: [5, 11, 17, 23, 29, 35]),
      JunglePathPair(
          name: 'Orchid', color: 2, solution: [30, 31, 25, 19, 13, 7]),
      JunglePathPair(
          name: 'Sunfruit', color: 3, solution: [32, 33, 27, 21, 22, 16]),
      JunglePathPair(name: 'Fern', color: 4, solution: [24, 18, 12, 6]),
    ],
  ),
  JunglePathLevel(
    number: 6,
    name: 'Wild Jungle Maze',
    difficulty: 'MEDIUM-HARD',
    instruction: 'Thread five long vines through the overgrown maze.',
    rows: 7,
    columns: 7,
    obstacles: {7, 10, 14, 17, 21, 24, 28, 31, 35, 38, 40, 47},
    pairs: [
      JunglePathPair(
        name: 'Emerald',
        color: 0,
        solution: [0, 1, 2, 3, 4, 11, 18, 25],
      ),
      JunglePathPair(
        name: 'Lagoon',
        color: 1,
        solution: [6, 13, 20, 27, 34, 41, 48],
      ),
      JunglePathPair(
        name: 'Orchid',
        color: 2,
        solution: [42, 43, 36, 29, 22, 15, 8],
      ),
      JunglePathPair(
        name: 'Sunfruit',
        color: 3,
        solution: [45, 46, 39, 32, 33, 26, 19, 12, 5],
      ),
      JunglePathPair(
        name: 'Fern',
        color: 4,
        solution: [44, 37, 30, 23, 16, 9],
      ),
    ],
  ),
  JunglePathLevel(
    number: 7,
    name: 'Lost Expedition',
    difficulty: 'HARD',
    instruction: 'Six expedition trails compete for the remaining clear tiles.',
    rows: 8,
    columns: 8,
    obstacles: {
      3,
      4,
      11,
      12,
      19,
      20,
      27,
      28,
      34,
      35,
      42,
      43,
      50,
      51,
      58,
      59,
      63,
    },
    pairs: [
      JunglePathPair(
          name: 'Emerald', color: 0, solution: [0, 1, 2, 10, 18, 26]),
      JunglePathPair(
        name: 'Lagoon',
        color: 1,
        solution: [7, 15, 23, 31, 39, 47, 55],
      ),
      JunglePathPair(
        name: 'Orchid',
        color: 2,
        solution: [56, 57, 49, 41, 33, 25, 17, 9],
      ),
      JunglePathPair(
        name: 'Sunfruit',
        color: 3,
        solution: [60, 61, 53, 45, 37, 29, 21, 13, 5],
      ),
      JunglePathPair(
        name: 'Fern',
        color: 4,
        solution: [62, 54, 46, 38, 30, 22, 14, 6],
      ),
      JunglePathPair(name: 'Jade', color: 5, solution: [48, 40, 32, 24, 16, 8]),
    ],
  ),
  JunglePathLevel(
    number: 8,
    name: 'Ultimate Jungle Challenge',
    difficulty: 'VERY HARD',
    instruction: 'Guide all seven colors through the ancient canopy.',
    rows: 8,
    columns: 8,
    obstacles: {10, 18, 26, 28, 34, 36, 42, 44, 50, 52},
    pairs: [
      JunglePathPair(
        name: 'Emerald',
        color: 0,
        solution: [0, 1, 2, 3, 4, 12, 20],
      ),
      JunglePathPair(
        name: 'Lagoon',
        color: 1,
        solution: [7, 15, 23, 31, 39, 47, 55, 63],
      ),
      JunglePathPair(
        name: 'Orchid',
        color: 2,
        solution: [56, 57, 49, 41, 33, 25, 17, 9],
      ),
      JunglePathPair(
        name: 'Sunfruit',
        color: 3,
        solution: [60, 61, 53, 45, 37, 29, 21, 13, 5],
      ),
      JunglePathPair(
        name: 'Fern',
        color: 4,
        solution: [62, 54, 46, 38, 30, 22, 14, 6],
      ),
      JunglePathPair(name: 'Jade', color: 5, solution: [48, 40, 32, 24, 16, 8]),
      JunglePathPair(
        name: 'Mango',
        color: 6,
        solution: [58, 59, 51, 43, 35, 27, 19, 11],
      ),
    ],
  ),
];
