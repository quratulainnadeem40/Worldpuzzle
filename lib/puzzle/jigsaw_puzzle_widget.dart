import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/service/feedback_service.dart';


class JigsawPuzzleWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;

  const JigsawPuzzleWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
  });

  @override
  State<JigsawPuzzleWidget> createState() => _JigsawPuzzleWidgetState();
}

class _JigsawPuzzleWidgetState extends State<JigsawPuzzleWidget>
    with SingleTickerProviderStateMixin {
  late int _rows;
  late int _cols;
  late int _totalPieces;
  late List<bool> _attached;
  late List<_PieceEdges> _edges;
  late List<int> _trayOrder;
  int? _selectedIndex;
  int? _lastSnappedIndex;

  late AnimationController _popController;
  late Animation<double> _popScale;

  @override
  void initState() {
    super.initState();
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _popScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.22)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.22, end: 1.0)
            .chain(CurveTween(curve: Curves.bounceOut)),
        weight: 50,
      ),
    ]).animate(_popController);

    _setupStage();
  }

  String get _difficultyLabel {
    if (widget.stage <= 2) return 'EASY';
    if (widget.stage <= 5) return 'MEDIUM';
    return 'HARD';
  }

  void _setupStage() {
    if (widget.stage <= 2) {
      _rows = 2;
      _cols = 2;
    } else if (widget.stage <= 5) {
      _rows = 2;
      _cols = 3;
    } else {
      _rows = 3;
      _cols = 3;
    }
    _totalPieces = _rows * _cols;
    _attached = List<bool>.filled(_totalPieces, false);
    _selectedIndex = null;
    _lastSnappedIndex = null;
    _generateInterlockingEdges();

    // Shuffle tray order deterministically per stage so pieces look scattered
    final indices = List<int>.generate(_totalPieces, (i) => i);
    indices.sort((a, b) =>
        ((a * 7 + widget.stage * 3) % 11).compareTo((b * 7 + widget.stage * 3) % 11));
    _trayOrder = indices;
  }

  void _generateInterlockingEdges() {
    // Generate horizontal & vertical shared edge signs (+1 or -1)
    final hEdge = List.generate(
      _rows,
      (r) => List.generate(
        _cols > 1 ? _cols - 1 : 0,
        (c) => ((r + c + widget.stage) % 2 == 0) ? 1 : -1,
      ),
    );
    final vEdge = List.generate(
      _rows > 1 ? _rows - 1 : 0,
      (r) => List.generate(
        _cols,
        (c) => ((r * 2 + c + widget.stage) % 2 == 0) ? -1 : 1,
      ),
    );

    _edges = List.generate(_totalPieces, (index) {
      final r = index ~/ _cols;
      final c = index % _cols;
      return _PieceEdges(
        top: r == 0 ? 0 : -vEdge[r - 1][c],
        right: c == _cols - 1 ? 0 : hEdge[r][c],
        bottom: r == _rows - 1 ? 0 : vEdge[r][c],
        left: c == 0 ? 0 : -hEdge[r][c - 1],
      );
    });
  }

  @override
  void didUpdateWidget(covariant JigsawPuzzleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stage != widget.stage) {
      _setupStage();
    }
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      final nextIdx = _attached.indexOf(false);
      if (nextIdx != -1) {
        _attachPiece(nextIdx);
      }
    }
  }

  void _attachPiece(int index) {
    setState(() {
      _attached[index] = true;
      _selectedIndex = null;
      _lastSnappedIndex = index;
    });
    _popController.forward(from: 0.0);
    FeedbackService.tap();

    if (_attached.every((e) => e)) {
      FeedbackService.success();
      widget.onSolved();
    }
  }

  @override
  void dispose() {
    _popController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = _attached.where((e) => e).length;

    return Column(
      children: [
        // Difficulty & Attached Pieces Counter Bar
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: _difficultyLabel == 'EASY'
                    ? const Color(0xFF16A34A)
                    : _difficultyLabel == 'MEDIUM'
                        ? const Color(0xFFD97706)
                        : const Color(0xFFDC2626),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white70),
              ),
              child: Text(
                '$_difficultyLabel  •  $_rows×$_cols',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Pieces Attached: $completedCount / $_totalPieces',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.royalGold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Main Jigsaw Scene: Picture Board (Left/Center) + Piece Tray (Right)
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Interlocking Puzzle Board
              AspectRatio(
                aspectRatio: _cols / _rows,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF38BDF8), Color(0xFF166534)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: const Color(0xFF4ADE80), width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black54,
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _cols,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 2,
                    ),
                    itemCount: _totalPieces,
                    itemBuilder: (_, idx) {
                      final isDone = _attached[idx];
                      final isTargetOfSelected = _selectedIndex == idx;
                      final isJustPopped = _lastSnappedIndex == idx;

                      Widget pieceWidget = GestureDetector(
                        onTap: () {
                          if (isDone) return;
                          if (_selectedIndex == idx) {
                            _attachPiece(idx);
                          } else {
                            FeedbackService.error();
                          }
                        },
                        child: CustomPaint(
                          painter: _JigsawPiecePainter(
                            edges: _edges[idx],
                            fillColor: isDone
                                ? _pieceColor(idx)
                                : isTargetOfSelected
                                    ? AppColors.royalGold.withValues(alpha: 0.35)
                                    : Colors.black.withValues(alpha: 0.35),
                            strokeColor: isDone
                                ? Colors.white
                                : isTargetOfSelected
                                    ? AppColors.royalGold
                                    : Colors.white54,
                            strokeWidth: isDone ? 2.2 : 1.6,
                            isAttached: isDone,
                            pieceNumber: idx + 1,
                          ),
                        ),
                      );

                      if (isJustPopped) {
                        return ScaleTransition(
                          scale: _popScale,
                          child: pieceWidget,
                        );
                      }
                      return pieceWidget;
                    },
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Right-Side Jigsaw Piece Tray (Matches image_9e8185.png)
              Container(
                width: 96,
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF052E16).withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF86EFAC), width: 1.8),
                ),
                child: ListView.builder(
                  itemCount: _trayOrder.length,
                  itemBuilder: (_, listIdx) {
                    final pieceIdx = _trayOrder[listIdx];
                    final isDone = _attached[pieceIdx];
                    final isSelected = _selectedIndex == pieceIdx;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: GestureDetector(
                        onTap: isDone
                            ? null
                            : () {
                                FeedbackService.tap();
                                setState(() => _selectedIndex = pieceIdx);
                              },
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 200),
                          opacity: isDone ? 0.2 : 1.0,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            height: 54,
                            transform: isSelected
                                ? (Matrix4.identity()..scale(1.08))
                                : Matrix4.identity(),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.royalGold.withValues(alpha: 0.25)
                                  : Colors.white10,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.royalGold
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: CustomPaint(
                              painter: _JigsawPiecePainter(
                                edges: _edges[pieceIdx],
                                fillColor: _pieceColor(pieceIdx),
                                strokeColor: Colors.white,
                                strokeWidth: 1.8,
                                isAttached: true,
                                pieceNumber: pieceIdx + 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _pieceColor(int index) {
    const palette = [
      Color(0xFF22C55E),
      Color(0xFF0EA5E9),
      Color(0xFF16A34A),
      Color(0xFFF59E0B),
      Color(0xFF10B981),
      Color(0xFF0284C7),
      Color(0xFF65A30D),
      Color(0xFF059669),
      Color(0xFF3B82F6),
    ];
    return palette[index % palette.length];
  }
}

class _PieceEdges {
  final int top;    // +1 tab out, -1 blank in, 0 flat edge
  final int right;
  final int bottom;
  final int left;

  const _PieceEdges({
    required this.top,
    required this.right,
    required this.bottom,
    required this.left,
  });
}

class _JigsawPiecePainter extends CustomPainter {
  final _PieceEdges edges;
  final Color fillColor;
  final Color strokeColor;
  final double strokeWidth;
  final bool isAttached;
  final int pieceNumber;

  const _JigsawPiecePainter({
    required this.edges,
    required this.fillColor,
    required this.strokeColor,
    required this.strokeWidth,
    required this.isAttached,
    required this.pieceNumber,
  });

  Path _buildJigsawPath(Size size) {
    final w = size.width;
    final h = size.height;
    final tab = (w < h ? w : h) * 0.16;
    final path = Path();

    path.moveTo(0, 0);

    // Top edge
    if (edges.top == 0) {
      path.lineTo(w, 0);
    } else {
      final dir = -edges.top.toDouble();
      path.lineTo(w * 0.35, 0);
      path.cubicTo(
        w * 0.38,
        tab * 0.8 * dir,
        w * 0.62,
        tab * 0.8 * dir,
        w * 0.65,
        0,
      );
      path.lineTo(w, 0);
    }

    // Right edge
    if (edges.right == 0) {
      path.lineTo(w, h);
    } else {
      final dir = edges.right.toDouble();
      path.lineTo(w, h * 0.35);
      path.cubicTo(
        w + tab * 0.8 * dir,
        h * 0.38,
        w + tab * 0.8 * dir,
        h * 0.62,
        w,
        h * 0.65,
      );
      path.lineTo(w, h);
    }

    // Bottom edge
    if (edges.bottom == 0) {
      path.lineTo(0, h);
    } else {
      final dir = edges.bottom.toDouble();
      path.lineTo(w * 0.65, h);
      path.cubicTo(
        w * 0.62,
        h + tab * 0.8 * dir,
        w * 0.38,
        h + tab * 0.8 * dir,
        w * 0.35,
        h,
      );
      path.lineTo(0, h);
    }

    // Left edge
    if (edges.left == 0) {
      path.lineTo(0, 0);
    } else {
      final dir = -edges.left.toDouble();
      path.lineTo(0, h * 0.65);
      path.cubicTo(
        tab * 0.8 * dir,
        h * 0.62,
        tab * 0.8 * dir,
        h * 0.38,
        0,
        h * 0.35,
      );
      path.lineTo(0, 0);
    }

    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildJigsawPath(size);

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, fillPaint);

    // Draw Panda / Earth scenery emblem inside attached piece
    if (isAttached) {
      final iconPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(size.width * 0.5, size.height * 0.5),
        (size.width < size.height ? size.width : size.height) * 0.22,
        iconPaint,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: '#$pieceNumber',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          (size.width - tp.width) / 2,
          (size.height - tp.height) / 2,
        ),
      );
    }

    final borderPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _JigsawPiecePainter oldDelegate) => true;
}