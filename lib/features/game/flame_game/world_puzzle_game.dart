import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:world_puzzle/core/errors/puzzle_contracts.dart';
import 'package:world_puzzle/features/puzzles/core/puzzle_controller.dart';
import '../../../app/theme/app_colors.dart';


class WorldPuzzleGame extends FlameGame {
  final CrystalResonanceController controller;
  final void Function(PuzzleResult result) onSolved;
  final void Function(int crystalIndex)? onCrystalTapped;

  WorldPuzzleGame({
    required this.controller,
    required this.onSolved,
    this.onCrystalTapped,
  });

  final List<_CrystalNodeComponent> _nodes = [];
  bool _pausedByLifecycle = false;

  @override
  Color backgroundColor() => AppColors.midnightNavy;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    controller.start();
    _rebuildCrystalNodes();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _layoutNodes();
  }

  void _rebuildCrystalNodes() {
    removeAll(_nodes);
    _nodes.clear();

    for (var i = 0; i < controller.level.crystalCount; i++) {
      final node = _CrystalNodeComponent(
        index: i,
        onTap: () => _handleCrystalPress(i),
      );
      _nodes.add(node);
      add(node);
    }
    _layoutNodes();
  }

  void _layoutNodes() {
    if (_nodes.isEmpty || size.x <= 0 || size.y <= 0) return;
    final count = _nodes.length;
    final spacing = (size.x / (count + 1)).clamp(64.0, 120.0);
    final totalWidth = spacing * (count - 1);
    final startX = (size.x - totalWidth) / 2;
    final centerY = size.y * 0.5;

    for (var i = 0; i < count; i++) {
      _nodes[i].position = Vector2(startX + (i * spacing), centerY);
    }
  }

  void _handleCrystalPress(int index) {
    if (paused) return;
    onCrystalTapped?.call(index);
    final result = controller.tapCrystal(index);
    if (controller.status == CrystalPuzzleStatus.wrongInput) {
      for (final node in _nodes) {
        node.flashError();
      }
    } else {
      _nodes[index].flashSuccess();
    }
    if (result != null && result.completed) {
      onSolved(result);
    }
  }

  void setGamePaused(bool isPaused) {
    _pausedByLifecycle = isPaused;
    paused = isPaused;
  }

  bool get isPausedByLifecycle => _pausedByLifecycle;
}

class _CrystalNodeComponent extends PositionComponent with TapCallbacks {
  final int index;
  final VoidCallback onTap;

  _CrystalNodeComponent({
    required this.index,
    required this.onTap,
  }) : super(
          size: Vector2.all(64),
          anchor: Anchor.center,
        );

  Color _currentColor = AppColors.crystalCyan;
  double _highlightTimer = 0;

  void flashSuccess() {
    _currentColor = AppColors.success;
    _highlightTimer = 0.25;
  }

  void flashError() {
    _currentColor = AppColors.error;
    _highlightTimer = 0.35;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_highlightTimer > 0) {
      _highlightTimer -= dt;
      if (_highlightTimer <= 0) {
        _currentColor = AppColors.crystalCyan;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final center = Offset(size.x / 2, size.y / 2);
    final radius = size.x * 0.42;

    final glowPaint = Paint()
      ..color = _currentColor.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 1.2, glowPaint);

    final bodyPaint = Paint()
      ..color = _currentColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bodyPaint);

    final borderPaint = Paint()
      ..color = AppColors.cloudWhite
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius, borderPaint);
  }

  @override
  void onTapUp(TapUpEvent event) {
    onTap();
  }
}