import 'package:world_puzzle/core/errors/puzzle_contracts.dart';
import 'package:world_puzzle/features/worlds/domain/world_level_model.dart';



enum CrystalPuzzleStatus { idle, showingSequence, awaitingInput, wrongInput, solved }

class CrystalResonanceController implements PuzzleController {
  final LevelDefinition level;

  CrystalResonanceController({required this.level});

  CrystalPuzzleStatus _status = CrystalPuzzleStatus.idle;
  int _inputIndex = 0;
  int _totalMoves = 0;
  int _wrongAttempts = 0;
  DateTime? _startedAt;
  Duration _elapsed = Duration.zero;
  bool _completed = false;

  CrystalPuzzleStatus get status => _status;
  int get inputIndex => _inputIndex;
  int get totalMoves => _totalMoves;
  int get wrongAttempts => _wrongAttempts;
  Duration get elapsed => _elapsed;

  @override
  String get puzzleId => level.levelId;

  @override
  bool get isCompleted => _completed;

  @override
  void start() {
    _startedAt ??= DateTime.now();
    _status = CrystalPuzzleStatus.awaitingInput;
    _inputIndex = 0;
  }

  @override
  void reset() {
    _status = CrystalPuzzleStatus.awaitingInput;
    _inputIndex = 0;
    _totalMoves = 0;
    _wrongAttempts = 0;
    _completed = false;
    _elapsed = Duration.zero;
    _startedAt = DateTime.now();
  }

  /// Returns a [PuzzleResult] when the puzzle is solved, or `null` while in progress or on wrong tap.
  PuzzleResult? tapCrystal(int crystalIndex) {
    if (_completed) {
      return _buildResult();
    }
    if (_status == CrystalPuzzleStatus.idle) {
      start();
    }
    if (crystalIndex < 0 || crystalIndex >= level.crystalCount) {
      return null;
    }
    if (level.sequence.isEmpty) {
      return null;
    }

    _totalMoves += 1;
    final expected = level.sequence[_inputIndex];

    if (crystalIndex == expected) {
      _inputIndex += 1;
      if (_inputIndex >= level.sequence.length) {
        _completed = true;
        _status = CrystalPuzzleStatus.solved;
        _elapsed = _startedAt != null
            ? DateTime.now().difference(_startedAt!)
            : Duration.zero;
        return _buildResult();
      }
      _status = CrystalPuzzleStatus.awaitingInput;
      return null;
    } else {
      _wrongAttempts += 1;
      _inputIndex = 0;
      _status = CrystalPuzzleStatus.wrongInput;
      return null;
    }
  }

  String currentHint() {
    if (level.sequence.isEmpty) return 'Tap crystals to explore.';
    final nextCrystal = level.sequence[_inputIndex] + 1;
    return 'Next crystal in sequence: Crystal #$nextCrystal (Step ${_inputIndex + 1} of ${level.sequence.length}).';
  }

  PuzzleResult _buildResult() {
    int stars = 1;
    if (_wrongAttempts == 0) stars += 1;
    if (_totalMoves <= level.parMoves) stars += 1;
    if (stars > 3) stars = 3;

    return PuzzleResult(
      completed: true,
      moves: _totalMoves,
      elapsed: _elapsed,
      stars: stars,
      xp: level.baseXp,
    );
  }

  @override
  void dispose() {
    // No external stream/timer resources held by pure controller.
  }
}