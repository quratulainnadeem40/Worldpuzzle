import 'dart:collection';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:world_puzzle/puzzle/puzzle_snapshot.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

class MazePuzzleWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const MazePuzzleWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<MazePuzzleWidget> createState() => _MazePuzzleWidgetState();
}

class _MazePuzzleWidgetState extends State<MazePuzzleWidget> {
  late List<List<int>> _grid;

  late int _playerRow;
  late int _playerCol;
  late int _goalRow;
  late int _goalCol;

  List<int>? _hintCell;
  bool _completed = false;

  int get _size => _grid.length;

  @override
  void initState() {
    super.initState();
    _setupMaze();
    final row = snapshotInt(widget.initialState, 'playerRow');
    final column = snapshotInt(widget.initialState, 'playerColumn');
    if (row != null &&
        column != null &&
        row >= 0 &&
        row < _size &&
        column >= 0 &&
        column < _size &&
        _grid[row][column] == 0) {
      _playerRow = row;
      _playerCol = column;
      _completed = snapshotBool(widget.initialState, 'completed') ?? false;
    }
  }

  void _setupMaze() {
    _grid = _createMaze(widget.stage);

    if (widget.stage == 1) {
      // Original Level 1 maze: intentionally preserved.
      _playerRow = 0;
      _playerCol = 0;
      _goalRow = 4;
      _goalCol = 4;
    } else {
      _playerRow = 0;
      _playerCol = 1;
      _goalRow = _grid.length - 1;
      _goalCol = _grid.length - 2;
    }

    _hintCell = null;
    _completed = false;
  }

  @override
  void didUpdateWidget(covariant MazePuzzleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.stage != oldWidget.stage) {
      _setupMaze();
    }
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      _showNextMoveHint();
    }
  }

  // ---------------------------------------------------------------------------
  // MAZE GENERATION
  // ---------------------------------------------------------------------------

  List<List<int>> _createMaze(int stage) {
    if (stage == 1) {
      return [
        [0, 0, 1, 0, 0],
        [1, 0, 1, 0, 1],
        [0, 0, 0, 0, 0],
        [0, 1, 1, 1, 0],
        [0, 0, 0, 1, 0],
      ];
    }

    // Larger mazes are introduced gradually.
    final size = switch (stage) {
      2 || 3 => 7,
      4 || 5 => 9,
      6 || 7 => 11,
      _ => 13,
    };

    return _generatePerfectMaze(size, stage);
  }

  List<List<int>> _generatePerfectMaze(int size, int stage) {
    // 1 = wall, 0 = walkable path.
    final maze = List.generate(
      size,
      (_) => List<int>.filled(size, 1),
    );

    // A fixed seed makes each level's layout repeatable.
    final random = Random(9281 + (stage * 7919));

    final visited = List.generate(
      size,
      (_) => List<bool>.filled(size, false),
    );

    final stack = <List<int>>[];

    // Carve the maze using randomized depth-first search.
    const startRow = 1;
    const startCol = 1;

    maze[startRow][startCol] = 0;
    visited[startRow][startCol] = true;
    stack.add([startRow, startCol]);

    const directions = [
      [-2, 0],
      [2, 0],
      [0, -2],
      [0, 2],
    ];

    while (stack.isNotEmpty) {
      final current = stack.last;
      final row = current[0];
      final col = current[1];

      final available = <List<int>>[];

      for (final direction in directions) {
        final nextRow = row + direction[0];
        final nextCol = col + direction[1];

        if (nextRow > 0 &&
            nextRow < size - 1 &&
            nextCol > 0 &&
            nextCol < size - 1 &&
            !visited[nextRow][nextCol]) {
          available.add(direction);
        }
      }

      if (available.isEmpty) {
        stack.removeLast();
        continue;
      }

      final direction = available[random.nextInt(available.length)];

      final nextRow = row + direction[0];
      final nextCol = col + direction[1];

      final wallRow = row + (direction[0] ~/ 2);
      final wallCol = col + (direction[1] ~/ 2);

      // Open the wall between the current cell and next cell.
      maze[wallRow][wallCol] = 0;
      maze[nextRow][nextCol] = 0;

      visited[nextRow][nextCol] = true;
      stack.add([nextRow, nextCol]);
    }

    // Entrance and exit.
    maze[0][1] = 0;
    maze[size - 1][size - 2] = 0;

    return maze;
  }

  // ---------------------------------------------------------------------------
  // PLAYER MOVEMENT
  // ---------------------------------------------------------------------------

  void _move(int rowChange, int colChange) {
    if (_completed) return;

    final nextRow = _playerRow + rowChange;
    final nextCol = _playerCol + colChange;

    final outsideGrid =
        nextRow < 0 || nextRow >= _size || nextCol < 0 || nextCol >= _size;

    if (outsideGrid || _grid[nextRow][nextCol] == 1) {
      widget.onMistake?.call();
      FeedbackService.error();
      return;
    }

    FeedbackService.tap();

    setState(() {
      _playerRow = nextRow;
      _playerCol = nextCol;

      // Remove the previous hint after a successful move.
      _hintCell = null;
    });
    _saveState();

    if (_playerRow == _goalRow && _playerCol == _goalCol) {
      _completeMaze();
    }
  }

  void _completeMaze() {
    if (_completed) return;

    setState(() {
      _completed = true;
      _hintCell = null;
    });
    _saveState();

    widget.onSolved();
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'playerRow': _playerRow,
      'playerColumn': _playerCol,
      'completed': _completed,
    });
  }

  // ---------------------------------------------------------------------------
  // HINT SYSTEM
  // ---------------------------------------------------------------------------

  void _showNextMoveHint() {
    if (_completed) return;

    final nextMove = _findNextMove();

    setState(() {
      _hintCell = nextMove;
    });
  }

  List<int>? _findNextMove() {
    if (_playerRow == _goalRow && _playerCol == _goalCol) {
      return null;
    }

    final visited = List.generate(
      _size,
      (_) => List<bool>.filled(_size, false),
    );

    final firstStep = List.generate(
      _size,
      (_) => List<List<int>?>.filled(_size, null),
    );

    final queue = Queue<List<int>>();

    queue.add([_playerRow, _playerCol]);
    visited[_playerRow][_playerCol] = true;

    const directions = [
      [-1, 0],
      [1, 0],
      [0, -1],
      [0, 1],
    ];

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();

      final row = current[0];
      final col = current[1];

      if (row == _goalRow && col == _goalCol) {
        return firstStep[row][col];
      }

      for (final direction in directions) {
        final nextRow = row + direction[0];
        final nextCol = col + direction[1];

        if (nextRow < 0 ||
            nextRow >= _size ||
            nextCol < 0 ||
            nextCol >= _size) {
          continue;
        }

        if (_grid[nextRow][nextCol] == 1 || visited[nextRow][nextCol]) {
          continue;
        }

        visited[nextRow][nextCol] = true;

        if (row == _playerRow && col == _playerCol) {
          firstStep[nextRow][nextCol] = [nextRow, nextCol];
        } else {
          firstStep[nextRow][nextCol] = firstStep[row][col];
        }

        queue.add([nextRow, nextCol]);
      }
    }

    return null;
  }

  // ---------------------------------------------------------------------------
  // RESPONSIVE MAZE BOARD
  // ---------------------------------------------------------------------------

  Widget _buildMazeBoard(double boardSize) {
    return Container(
      width: boardSize,
      height: boardSize,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFF082F49),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFF7DD3FC),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF38BDF8).withValues(alpha: 0.25),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        children: List.generate(_size, (row) {
          return Expanded(
            child: Row(
              children: List.generate(_size, (col) {
                return Expanded(
                  child: _buildCell(row, col),
                );
              }),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCell(int row, int col) {
    final isWall = _grid[row][col] == 1;

    final isPlayer = row == _playerRow && col == _playerCol;

    final isGoal = row == _goalRow && col == _goalCol;

    final isHint =
        _hintCell != null && _hintCell![0] == row && _hintCell![1] == col;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      margin: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        color: isWall
            ? const Color(0xFF164E63)
            : isHint
                ? const Color(0xFFFDE68A)
                : const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(4),
        border: isHint
            ? Border.all(
                color: const Color(0xFFF59E0B),
                width: 2,
              )
            : null,
        boxShadow: isHint
            ? [
                BoxShadow(
                  color: const Color(0xFFFACC15).withValues(alpha: 0.55),
                  blurRadius: 6,
                ),
              ]
            : null,
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: isPlayer
              ? const Text('🐧', style: TextStyle(fontSize: 22))
              : isGoal
                  ? const Text('🏁', style: TextStyle(fontSize: 20))
                  : isHint
                      ? const Icon(
                          Icons.lightbulb_rounded,
                          color: Color(0xFF92400E),
                          size: 17,
                        )
                      : null,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MOVEMENT CONTROLS
  // ---------------------------------------------------------------------------

  Widget _directionButton(
    IconData icon,
    VoidCallback onTap,
  ) {
    return SizedBox(
      width: 44,
      height: 44,
      child: ArcadeButton(
        padding: const EdgeInsets.all(4),
        borderRadius: 10,
        gradient: const [
          Color(0xFF38BDF8),
          Color(0xFF0369A1),
        ],
        borderColor: const Color(0xFFBAE6FD),
        onTap: onTap,
        child: Icon(
          icon,
          size: 20,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _directionButton(
          Icons.keyboard_arrow_up_rounded,
          () => _move(-1, 0),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _directionButton(
              Icons.keyboard_arrow_left_rounded,
              () => _move(0, -1),
            ),
            const SizedBox(width: 4),
            _directionButton(
              Icons.keyboard_arrow_down_rounded,
              () => _move(1, 0),
            ),
            const SizedBox(width: 4),
            _directionButton(
              Icons.keyboard_arrow_right_rounded,
              () => _move(0, 1),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMazeInfo() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'MOVE',
          style: TextStyle(
            color: Color(0xFFBAE6FD),
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 10),
        _buildControls(),
        const SizedBox(height: 12),
        Text(
          'LEVEL ${widget.stage}',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _hintCell == null ? 'Find the exit!' : 'Follow the clue!',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFFDE68A),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // MAIN UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final availableHeight = constraints.maxHeight;

        if (availableWidth < 360) {
          final boardSize = min(210.0, availableWidth);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildMazeBoard(boardSize),
              const SizedBox(height: 8),
              SizedBox(width: 140, child: _buildMazeInfo()),
            ],
          );
        }

        const controlsWidth = 140.0;
        final gap = min(10.0, availableWidth * 0.03);
        final boardSize = min(
          availableHeight - 8,
          availableWidth - controlsWidth - gap,
        ).clamp(100.0, 210.0);

        return Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildMazeBoard(boardSize),
              SizedBox(width: gap),
              SizedBox(width: controlsWidth, child: _buildMazeInfo()),
            ],
          ),
        );
      },
    );
  }
}
