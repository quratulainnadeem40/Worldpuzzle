import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/puzzle_placement.dart';

void main() {
  test('wrong placements stay put and correctness updates after movement', () {
    final placement = PuzzlePlacementState(pieceCount: 3);

    expect(placement.movePiece(1, 0), isTrue);
    expect(placement.pieceAtSlot(0), 1);
    expect(placement.isPiecePlaced(1), isTrue);
    expect(placement.isPieceCorrect(1), isFalse);
    expect(placement.isComplete, isFalse);

    expect(placement.movePiece(1, 1), isTrue);
    expect(placement.pieceAtSlot(0), isNull);
    expect(placement.isPieceCorrect(1), isTrue);
  });

  test(
      'swaps preserve identity, completion is validated, and tray return works',
      () {
    final placement = PuzzlePlacementState(pieceCount: 3);
    for (var piece = 0; piece < 3; piece++) {
      expect(placement.movePiece(piece, piece), isTrue);
    }
    expect(placement.isComplete, isTrue);

    expect(placement.movePiece(0, 2), isTrue);
    expect(placement.pieceAtSlot(0), 2);
    expect(placement.pieceAtSlot(2), 0);
    expect(placement.placedCount, 3);
    expect(placement.isComplete, isFalse);

    expect(placement.movePiece(0, 0), isTrue);
    expect(placement.isComplete, isTrue);
    expect(placement.returnPieceToTray(1), isTrue);
    expect(placement.isComplete, isFalse);
    expect(placement.isPiecePlaced(1), isFalse);
  });
}
