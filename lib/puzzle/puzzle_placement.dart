class PuzzlePieceDrag {
  final int pieceId;
  final int? sourceSlot;

  const PuzzlePieceDrag({
    required this.pieceId,
    required this.sourceSlot,
  });
}

class PuzzlePlacementState {
  final List<int> correctSlotByPiece;
  final List<int?> _pieceAtSlot;
  final List<int?> _slotByPiece;

  PuzzlePlacementState({
    required int pieceCount,
    List<int>? correctSlotByPiece,
  })  : correctSlotByPiece = List<int>.unmodifiable(
          correctSlotByPiece ??
              List<int>.generate(pieceCount, (index) => index),
        ),
        _pieceAtSlot = List<int?>.filled(pieceCount, null),
        _slotByPiece = List<int?>.filled(pieceCount, null) {
    if (pieceCount < 1 ||
        this.correctSlotByPiece.length != pieceCount ||
        this.correctSlotByPiece.toSet().length != pieceCount ||
        this.correctSlotByPiece.any((slot) => slot < 0 || slot >= pieceCount)) {
      throw ArgumentError.value(
        correctSlotByPiece,
        'correctSlotByPiece',
        'Must be a permutation of all target slots.',
      );
    }
  }

  factory PuzzlePlacementState.fromSlots({
    required int pieceCount,
    required List<int?> slotsByPiece,
  }) {
    if (slotsByPiece.length != pieceCount ||
        slotsByPiece
            .any((slot) => slot != null && (slot < 0 || slot >= pieceCount)) ||
        slotsByPiece.whereType<int>().toSet().length !=
            slotsByPiece.whereType<int>().length) {
      throw ArgumentError.value(slotsByPiece, 'slotsByPiece');
    }

    final placement = PuzzlePlacementState(pieceCount: pieceCount);
    for (var piece = 0; piece < slotsByPiece.length; piece++) {
      final slot = slotsByPiece[piece];
      if (slot != null) placement.movePiece(piece, slot);
    }
    return placement;
  }

  int get pieceCount => _slotByPiece.length;

  List<int?> get slotsByPiece => List<int?>.unmodifiable(_slotByPiece);

  int get placedCount => _slotByPiece.whereType<int>().length;

  int get correctCount => List<bool>.generate(pieceCount, isPieceCorrect)
      .where((correct) => correct)
      .length;

  int? pieceAtSlot(int slot) => _pieceAtSlot[slot];

  int? slotForPiece(int pieceId) => _slotByPiece[pieceId];

  bool isPiecePlaced(int pieceId) => _slotByPiece[pieceId] != null;

  bool isPieceCorrect(int pieceId) =>
      _slotByPiece[pieceId] == correctSlotByPiece[pieceId];

  bool isCorrectAtSlot(int slot) {
    final pieceId = _pieceAtSlot[slot];
    return pieceId != null && isPieceCorrect(pieceId);
  }

  bool get isComplete =>
      placedCount == pieceCount &&
      List<bool>.generate(pieceCount, isPieceCorrect)
          .every((correct) => correct);

  List<int> get trayPieceIds => [
        for (var piece = 0; piece < pieceCount; piece++)
          if (!isPiecePlaced(piece)) piece,
      ];

  bool movePiece(int pieceId, int targetSlot) {
    if (pieceId < 0 ||
        pieceId >= pieceCount ||
        targetSlot < 0 ||
        targetSlot >= pieceCount) {
      throw RangeError('Piece or target slot is outside this puzzle.');
    }

    final sourceSlot = _slotByPiece[pieceId];
    if (sourceSlot == targetSlot) return false;

    final displacedPiece = _pieceAtSlot[targetSlot];
    if (sourceSlot == null) {
      if (displacedPiece != null) {
        _slotByPiece[displacedPiece] = null;
      }
    } else if (displacedPiece == null) {
      _pieceAtSlot[sourceSlot] = null;
    } else {
      _pieceAtSlot[sourceSlot] = displacedPiece;
      _slotByPiece[displacedPiece] = sourceSlot;
    }

    _pieceAtSlot[targetSlot] = pieceId;
    _slotByPiece[pieceId] = targetSlot;
    return true;
  }

  bool returnPieceToTray(int pieceId) {
    if (pieceId < 0 || pieceId >= pieceCount) {
      throw RangeError.value(pieceId, 'pieceId');
    }

    final sourceSlot = _slotByPiece[pieceId];
    if (sourceSlot == null) return false;

    _pieceAtSlot[sourceSlot] = null;
    _slotByPiece[pieceId] = null;
    return true;
  }
}
