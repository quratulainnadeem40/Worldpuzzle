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

class _JigsawPuzzleWidgetState extends State<JigsawPuzzleWidget> {
  final List<bool> _placed = [false, false, false, false];
  int? _selectedPiece;

  final List<_JigsawTileData> _tiles = const [
    _JigsawTileData(index: 0, label: '🐼 Ears', color: Color(0xFF22C55E), icon: Icons.pets),
    _JigsawTileData(index: 1, label: '🎋 Bamboo', color: Color(0xFF16A34A), icon: Icons.grass),
    _JigsawTileData(index: 2, label: '🐾 Paws', color: Color(0xFF0284C7), icon: Icons.cruelty_free),
    _JigsawTileData(index: 3, label: '🌿 Forest', color: Color(0xFF15803D), icon: Icons.park),
  ];

  @override
  void didUpdateWidget(covariant JigsawPuzzleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      final nextEmpty = _placed.indexOf(false);
      if (nextEmpty != -1) {
        _placePiece(nextEmpty);
      }
    }
  }

  void _placePiece(int idx) {
    setState(() {
      _placed[idx] = true;
      _selectedPiece = null;
    });
    FeedbackService.tap();
    if (_placed.every((e) => e)) {
      widget.onSolved();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // 2x2 Panda Jigsaw Frame
        Container(
          width: 210,
          height: 190,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF064E3B),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF4ADE80), width: 2.5),
          ),
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
            ),
            itemCount: 4,
            itemBuilder: (_, idx) {
              final tile = _tiles[idx];
              final isDone = _placed[idx];
              return GestureDetector(
                onTap: () {
                  if (isDone) return;
                  if (_selectedPiece == idx) {
                    _placePiece(idx);
                  } else {
                    FeedbackService.error();
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  decoration: BoxDecoration(
                    color: isDone ? tile.color : Colors.black38,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDone
                          ? Colors.white
                          : (_selectedPiece == idx
                              ? AppColors.royalGold
                              : Colors.white30),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isDone ? tile.icon : Icons.extension_rounded,
                        color: isDone ? Colors.white : Colors.white38,
                        size: 28,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isDone ? tile.label : 'Slot ${idx + 1}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isDone ? Colors.white : Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 18),
        // Right Tray of Jigsaw Pieces (Exact Match to Mockup)
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [3, 1, 0, 2].map((pieceIdx) {
            final tile = _tiles[pieceIdx];
            final used = _placed[pieceIdx];
            final selected = _selectedPiece == pieceIdx;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: GestureDetector(
                onTap: used
                    ? null
                    : () {
                        FeedbackService.tap();
                        setState(() => _selectedPiece = pieceIdx);
                      },
                child: Opacity(
                  opacity: used ? 0.25 : 1.0,
                  child: Container(
                    width: 110,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: tile.color,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? AppColors.royalGold : Colors.white,
                        width: selected ? 3 : 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(tile.icon, color: Colors.white, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          tile.label,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _JigsawTileData {
  final int index;
  final String label;
  final Color color;
  final IconData icon;
  const _JigsawTileData({
    required this.index,
    required this.label,
    required this.color,
    required this.icon,
  });
}