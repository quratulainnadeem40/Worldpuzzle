import 'dart:math';

/// Ek piece ki shape: cells [row, col] ki list.
class Shape {
  final List<List<int>> cells;
  final double wt;
  final int w;
  final int h;

  Shape(this.cells, this.wt)
      : w = cells.map((e) => e[1]).reduce(max) + 1,
        h = cells.map((e) => e[0]).reduce(max) + 1;

  int get size => cells.length;
}

/// Base shapes aur un ka wazan (kitni baar aani chahiye). Rotations khud ban jati hain.
const List<(List<List<int>>, double)> _base = [
  ([[0, 0]], 3.0), // 1 block
  ([[0, 0], [0, 1]], 4.0), // 2 line
  ([[0, 0], [0, 1], [0, 2]], 4.0), // 3 line
  ([[0, 0], [0, 1], [0, 2], [0, 3]], 2.5), // 4 line
  ([[0, 0], [0, 1], [0, 2], [0, 3], [0, 4]], 1.5), // 5 line
  ([[0, 0], [0, 1], [1, 0], [1, 1]], 4.0), // 2x2
  ([[0, 0], [0, 1], [0, 2], [1, 0], [1, 1], [1, 2], [2, 0], [2, 1], [2, 2]], 1.0), // 3x3
  ([[0, 0], [1, 0], [1, 1]], 4.0), // chhota L
  ([[0, 0], [1, 0], [2, 0], [2, 1]], 3.0), // L
  ([[0, 1], [1, 1], [2, 1], [2, 0]], 3.0), // J
  ([[0, 0], [0, 1], [0, 2], [1, 1]], 3.0), // T
  ([[0, 1], [0, 2], [1, 0], [1, 1]], 2.0), // S
  ([[0, 0], [0, 1], [1, 1], [1, 2]], 2.0), // Z
  ([[0, 0], [1, 0], [2, 0], [2, 1], [2, 2]], 1.2), // bada L
];

List<List<int>> _norm(List<List<int>> cs) {
  final mr = cs.map((e) => e[0]).reduce(min);
  final mc = cs.map((e) => e[1]).reduce(min);
  final n = cs.map((e) => [e[0] - mr, e[1] - mc]).toList();
  n.sort((a, b) => a[0] != b[0] ? a[0] - b[0] : a[1] - b[1]);
  return n;
}

List<Shape> _build() {
  final out = <Shape>[];
  for (final b in _base) {
    var cur = b.$1.map((e) => [e[0], e[1]]).toList();
    final seen = <String>{};
    final rots = <List<List<int>>>[];
    for (var i = 0; i < 4; i++) {
      final n = _norm(cur);
      final key = n.map((e) => '${e[0]},${e[1]}').join(';');
      if (seen.add(key)) rots.add(n);
      cur = cur.map((e) => [e[1], -e[0]]).toList();
    }
    for (final r in rots) {
      out.add(Shape(r, b.$2 / rots.length));
    }
  }
  return out;
}

final List<Shape> shapes = _build();
final Shape luckyShape = Shape([
  [0, 0]
], 0);
final List<int> smallShapes = [
  for (var i = 0; i < shapes.length; i++)
    if (shapes[i].size <= 3) i
];
final double _totalWt = shapes.fold(0.0, (a, s) => a + s.wt);

int pickShape(Random rng) {
  var x = rng.nextDouble() * _totalWt;
  for (var i = 0; i < shapes.length; i++) {
    x -= shapes[i].wt;
    if (x <= 0) return i;
  }
  return 0;
}

/// Game ka ek piece. s = shape index (-1 = lucky star), k = rang (1-9).
class Piece {
  final int s;
  final int k;
  const Piece(this.s, this.k);

  bool get lucky => s < 0;
  Shape get shape => s < 0 ? luckyShape : shapes[s];

  Map<String, dynamic> toJson() => {'s': s, 'k': k};

  static Piece? fromJson(dynamic j) {
    if (j == null) return null;
    final m = j as Map<String, dynamic>;
    return Piece(m['s'] as int, m['k'] as int);
  }
}
