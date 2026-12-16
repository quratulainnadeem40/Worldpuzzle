import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/puzzle/earth_image_catalog.dart';
import 'package:world_puzzle/puzzle/earth_picture_artwork.dart';
import 'package:world_puzzle/puzzle/puzzle_placement.dart';
import 'package:world_puzzle/puzzle/puzzle_snapshot.dart';
import 'package:world_puzzle/service/feedback_service.dart';

class JigsawPuzzleWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const JigsawPuzzleWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<JigsawPuzzleWidget> createState() => _JigsawPuzzleWidgetState();
}

List<int> createEarthPieceOrder(int pieceCount, {math.Random? random}) {
  if (pieceCount < 0) {
    throw ArgumentError.value(pieceCount, 'pieceCount', 'Must not be negative');
  }

  final order = List<int>.generate(pieceCount, (index) => index)
    ..shuffle(random);
  if (order.length > 1 &&
      order.indexed.every((entry) => entry.$1 == entry.$2)) {
    final first = order[0];
    order[0] = order[1];
    order[1] = first;
  }
  return order;
}

class _JigsawPuzzleWidgetState extends State<JigsawPuzzleWidget> {
  late PuzzlePlacementState _placement;
  late List<int> _trayOrder;
  int? _hintedPiece;
  bool _completionReported = false;

  _EarthLevel get _level {
    final generated = _earthLevelForStage(widget.stage);
    final image = _image;
    if (generated.imageId != image.id) {
      throw StateError(
        'Earth level ${widget.stage} image assignment does not match its '
        'level configuration.',
      );
    }
    return _EarthLevel(
      imageId: generated.imageId,
      title: image.title,
      difficulty: generated.difficulty,
      rows: generated.rows,
      columns: generated.columns,
    );
  }

  EarthPuzzleImageSource get _image => EarthImageCatalog.forLevel(widget.stage);

  int get _placedCount => _placement.placedCount;

  @override
  void initState() {
    super.initState();
    _resetPuzzle();
    _precacheEarthImage();
    final slots = snapshotSlots(
      widget.initialState,
      'slots',
      _level.pieceCount,
    );
    if (slots != null) {
      _placement = PuzzlePlacementState.fromSlots(
        pieceCount: _level.pieceCount,
        slotsByPiece: slots,
      );
      _completionReported = _placement.isComplete;
    }
  }

  @override
  void didUpdateWidget(covariant JigsawPuzzleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stage != oldWidget.stage) {
      _resetPuzzle();
      _precacheEarthImage();
    }
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      _showNextHint();
    }
  }

  void _precacheEarthImage() {
    final path = _image.assetPath;
    if (path == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      precacheImage(AssetImage(path), context).catchError((Object _) {});
    });
  }

  void _resetPuzzle() {
    _placement = PuzzlePlacementState(pieceCount: _level.pieceCount);
    _trayOrder = createEarthPieceOrder(
      _level.pieceCount,
      random: math.Random(widget.stage * 7919 + 17),
    );
    _hintedPiece = null;
    _completionReported = false;
  }

  void _showNextHint() {
    if (_completionReported) return;
    final nextPiece =
        List<int>.generate(_level.pieceCount, (index) => index).firstWhere(
      (piece) => !_placement.isPieceCorrect(piece),
      orElse: () => -1,
    );
    if (nextPiece < 0) return;

    _placement.movePiece(nextPiece, nextPiece);
    setState(() => _hintedPiece = nextPiece);
    unawaited(FeedbackService.hint());
    _saveState();

    if (_placement.isComplete) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reportSolved();
      });
    }
  }

  void _handleDrop(int slot, PuzzlePieceDrag drag) {
    if (_completionReported || !_placement.movePiece(drag.pieceId, slot)) {
      return;
    }
    setState(() {
      _hintedPiece = null;
    });
    _saveState();
    unawaited(FeedbackService.place());
    if (!_placement.isCorrectAtSlot(slot)) {
      widget.onMistake?.call();
      unawaited(FeedbackService.error());
    }

    if (_placement.isComplete) _reportSolved();
  }

  void _returnToTray(PuzzlePieceDrag drag) {
    if (_completionReported || !_placement.returnPieceToTray(drag.pieceId)) {
      return;
    }
    setState(() => _hintedPiece = null);
    _saveState();
    unawaited(FeedbackService.place());
  }

  void _reportSolved() {
    if (_completionReported) return;
    setState(() => _completionReported = true);
    _saveState();
    unawaited(FeedbackService.levelComplete());
    widget.onSolved();
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'slots': _placement.slotsByPiece,
      'completed': _placement.isComplete,
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxWidth < 380 || constraints.maxHeight < 420;
        final trayHeight = math.min(
          150.0,
          math.max(compact ? 56.0 : 82.0, constraints.maxHeight * 0.32),
        );

        return AnimatedContainer(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOut,
          width: double.infinity,
          height: double.infinity,
          padding: EdgeInsets.all(compact ? 7 : 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF174936), Color(0xFF10263A)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _completionReported
                  ? AppColors.royalGold
                  : const Color(0xFF8BE0A1).withValues(alpha: 0.65),
              width: _completionReported ? 2.5 : 1.5,
            ),
            boxShadow: [
              const BoxShadow(
                color: Color(0x4422C55E),
                blurRadius: 16,
                offset: Offset(0, 5),
              ),
              if (_completionReported)
                const BoxShadow(
                  color: Color(0x66FFC857),
                  blurRadius: 20,
                ),
            ],
          ),
          child: Column(
            children: [
              _buildHeader(compact),
              SizedBox(height: compact ? 6 : 9),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 420),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: .94, end: 1).animate(
                        CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutBack,
                        ),
                      ),
                      child: child,
                    ),
                  ),
                  child: _completionReported
                      ? _buildCompletedImage()
                      : _buildBoard(compact),
                ),
              ),
              if (_completionReported)
                _buildCompletedNotice(compact)
              else ...[
                SizedBox(height: compact ? 6 : 9),
                SizedBox(
                  height: trayHeight,
                  child: _buildTray(compact),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCompletedImage() {
    return Center(
      key: const ValueKey('earth-completed-image'),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: CustomPaint(
            key: const ValueKey('earth-complete-picture'),
            painter:
                _image.assetPath == null ? EarthPicturePainter(_image) : null,
            child: _image.assetPath == null
                ? const SizedBox.expand()
                : Image.asset(
                    _image.assetPath!,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.high,
                    cacheWidth: 1600,
                    cacheHeight: 1200,
                    gaplessPlayback: true,
                    errorBuilder: (context, error, stackTrace) =>
                        CustomPaint(painter: EarthPicturePainter(_image)),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompletedNotice(bool compact) {
    return Padding(
      padding: EdgeInsets.only(top: compact ? 6 : 9),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: compact ? 10 : 13,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF123D2D),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.royalGold.withValues(alpha: .8),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_rounded,
                color: Color(0xFF9CF0AE), size: 18),
            SizedBox(width: 7),
            Text(
              'PICTURE RESTORED',
              style: TextStyle(
                color: AppColors.royalGold,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: .9,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool compact) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'EARTH • LEVEL ${widget.stage}: ${_level.title}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 10 : 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${_level.difficulty}  •  Drag a piece to its matching slot',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.76),
                  fontSize: compact ? 8 : 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 7),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF0B2A22),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: AppColors.royalGold.withValues(alpha: .8)),
          ),
          child: Text(
            '$_placedCount/${_level.pieceCount}',
            style: const TextStyle(
              color: AppColors.royalGold,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: compact ? 43 : 54,
            height: compact ? 33 : 39,
            child: EarthPicturePreview(stage: widget.stage),
          ),
        ),
      ],
    );
  }

  Widget _buildBoard(bool compact) {
    final columns = _level.columns;
    final rows = _level.rows;
    final isHintActive = _hintedPiece != null;

    return Column(
      children: [
        Row(
          children: [
            const Icon(
              Icons.photo_outlined,
              color: Color(0xFFB8F1C4),
              size: 14,
            ),
            const SizedBox(width: 5),
            Text(
              isHintActive
                  ? 'GLOWING SLOT MATCHES THE HINTED PIECE'
                  : 'TARGET PICTURE',
              style: TextStyle(
                color: const Color(0xFFD8F6DE),
                fontSize: compact ? 7 : 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.45,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0xFF071C1A),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFB5F1BF),
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x6622C55E),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: GridView.builder(
                  key: const ValueKey('earth-picture-board'),
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 2,
                    mainAxisSpacing: 2,
                    childAspectRatio: (4 / 3) * rows / columns,
                  ),
                  itemCount: _level.pieceCount,
                  itemBuilder: (context, slot) => _buildTargetSlot(slot),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTargetSlot(int slot) {
    final piece = _placement.pieceAtSlot(slot);
    final isPlaced = piece != null;
    final isCorrect = _placement.isCorrectAtSlot(slot);
    final isHinted = _hintedPiece == slot;
    final isWrong = isPlaced && !isCorrect;

    return DragTarget<PuzzlePieceDrag>(
      key: ValueKey('earth-slot-$slot'),
      onWillAcceptWithDetails: (details) =>
          !_completionReported && details.data.sourceSlot != slot,
      onAcceptWithDetails: (details) => _handleDrop(slot, details.data),
      builder: (context, candidates, rejected) {
        final isHovering = candidates.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: isWrong
                ? const Color(0xFF7F2937)
                : isHovering
                    ? const Color(0xFF91E7A8).withValues(alpha: 0.24)
                    : const Color(0xFF15352B),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: isWrong
                  ? const Color(0xFFFF7082)
                  : isHinted
                      ? AppColors.royalGold
                      : isCorrect
                          ? Colors.white.withValues(alpha: .88)
                          : Colors.white.withValues(alpha: .42),
              width: isHinted || isWrong ? 2.4 : 1,
            ),
            boxShadow: isHinted
                ? const [
                    BoxShadow(
                      color: Color(0xAAFFC857),
                      blurRadius: 11,
                    ),
                  ]
                : null,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (piece == null)
                _slotArtwork(slot, false, isHinted, true)
              else
                Draggable<PuzzlePieceDrag>(
                  key: ValueKey('earth-board-piece-$piece'),
                  data: PuzzlePieceDrag(pieceId: piece, sourceSlot: slot),
                  maxSimultaneousDrags: 1,
                  dragAnchorStrategy: pointerDragAnchorStrategy,
                  onDragStarted: () => unawaited(FeedbackService.pickup()),
                  feedback: Material(
                    color: Colors.transparent,
                    child: SizedBox(
                      width: 58,
                      height: 52,
                      child: _pieceArtwork(piece),
                    ),
                  ),
                  childWhenDragging: Opacity(
                    opacity: 0.2,
                    child: _slotArtwork(piece, true, isHinted, isCorrect),
                  ),
                  child: _slotArtwork(piece, true, isHinted, isCorrect),
                ),
              if (isHinted)
                const Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(
                      Icons.lightbulb_rounded,
                      size: 14,
                      color: AppColors.royalGold,
                    ),
                  ),
                ),
              if (isCorrect)
                const Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: Color(0xFF9CF0AE),
                    ),
                  ),
                ),
              if (isWrong)
                const Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(
                      Icons.error_rounded,
                      size: 14,
                      color: Color(0xFFFF7082),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTray(bool compact) {
    final trayColumns = math.min(_level.columns, 5);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 5 : 7),
      decoration: BoxDecoration(
        color: const Color(0xFF0A211C).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: DragTarget<PuzzlePieceDrag>(
        onWillAcceptWithDetails: (details) =>
            !_completionReported && details.data.sourceSlot != null,
        onAcceptWithDetails: (details) => _returnToTray(details.data),
        builder: (context, candidates, rejected) => Column(
          children: [
            Row(
              children: [
                const Icon(
                  Icons.touch_app_rounded,
                  color: AppColors.royalGold,
                  size: 13,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'SWIPE TO SCROLL • DRAG A PIECE TO PLACE',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: compact ? 7 : 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.35,
                    ),
                  ),
                ),
                Text(
                  '${_level.pieceCount - _placedCount} left',
                  style: const TextStyle(
                    color: Color(0xFFB8F1C4),
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: GridView.builder(
                key: const ValueKey('earth-picture-piece-tray'),
                padding: EdgeInsets.zero,
                primary: false,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                dragStartBehavior: DragStartBehavior.start,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: trayColumns,
                  crossAxisSpacing: compact ? 4 : 6,
                  mainAxisSpacing: compact ? 4 : 6,
                  childAspectRatio: 1.12,
                ),
                itemCount: _level.pieceCount,
                itemBuilder: (context, trayIndex) {
                  final piece = _trayOrder[trayIndex];
                  if (_placement.isPiecePlaced(piece)) {
                    return Opacity(
                      opacity: 0.3,
                      child: _pieceTile(piece, compact, isPlaced: true),
                    );
                  }

                  final isHinted = _hintedPiece == piece;
                  final tile = _pieceTile(
                    piece,
                    compact,
                    isHinted: isHinted,
                  );
                  return Draggable<PuzzlePieceDrag>(
                    key: ValueKey('earth-piece-$piece'),
                    data: PuzzlePieceDrag(pieceId: piece, sourceSlot: null),
                    maxSimultaneousDrags: 1,
                    dragAnchorStrategy: pointerDragAnchorStrategy,
                    onDragStarted: () => unawaited(FeedbackService.pickup()),
                    feedback: Material(
                      color: Colors.transparent,
                      child: SizedBox(
                        width: compact ? 50 : 58,
                        height: compact ? 46 : 52,
                        child: _pieceArtwork(piece),
                      ),
                    ),
                    childWhenDragging: Opacity(opacity: 0.2, child: tile),
                    child: tile,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pieceTile(
    int piece,
    bool compact, {
    bool isHinted = false,
    bool isPlaced = false,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: EdgeInsets.all(compact ? 2 : 3),
      decoration: BoxDecoration(
        color: isHinted ? const Color(0xFF5A4714) : const Color(0xFF173B2C),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isHinted
              ? AppColors.royalGold
              : isPlaced
                  ? Colors.white38
                  : Colors.white.withValues(alpha: 0.42),
          width: isHinted ? 2.2 : 1.1,
        ),
        boxShadow: isHinted
            ? const [
                BoxShadow(
                  color: Color(0xAAFFC857),
                  blurRadius: 9,
                ),
              ]
            : null,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _pieceArtwork(piece),
          if (isHinted)
            const Align(
              alignment: Alignment.topRight,
              child: Icon(
                Icons.lightbulb_rounded,
                size: 12,
                color: AppColors.royalGold,
              ),
            ),
        ],
      ),
    );
  }

  Widget _pieceArtwork(int piece) {
    return EarthImageSegment(
      source: _image,
      stage: widget.stage,
      rows: _level.rows,
      columns: _level.columns,
      pieceIndex: piece,
    );
  }

  Widget _slotArtwork(
    int piece,
    bool isPlaced,
    bool isHinted,
    bool isCorrect,
  ) {
    return EarthImageSegment(
      source: _image,
      stage: widget.stage,
      rows: _level.rows,
      columns: _level.columns,
      pieceIndex: piece,
      opacity: isPlaced ? 1 : 0.32,
      outlineColor: isPlaced && !isCorrect
          ? const Color(0xFFFF7082)
          : isHinted
              ? AppColors.royalGold
              : Colors.white.withValues(alpha: .6),
    );
  }
}

class _EarthLevel {
  final String title;
  final String difficulty;
  final int rows;
  final int columns;
  final String imageId;

  const _EarthLevel({
    required this.imageId,
    required this.title,
    required this.difficulty,
    required this.rows,
    required this.columns,
  });

  int get pieceCount => rows * columns;
}

const _earthLevels = <_EarthLevel>[
  _EarthLevel(
    imageId: 'earth-panda',
    title: 'Panda',
    difficulty: 'VERY EASY',
    rows: 2,
    columns: 2,
  ),
  _EarthLevel(
    imageId: 'earth-rabbit',
    title: 'Rabbit',
    difficulty: 'EASY',
    rows: 2,
    columns: 3,
  ),
  _EarthLevel(
    imageId: 'earth-butterfly',
    title: 'Butterfly',
    difficulty: 'EASY',
    rows: 3,
    columns: 3,
  ),
  _EarthLevel(
    imageId: 'earth-lion',
    title: 'Lion',
    difficulty: 'MEDIUM',
    rows: 3,
    columns: 4,
  ),
  _EarthLevel(
    imageId: 'earth-elephant',
    title: 'Elephant',
    difficulty: 'MEDIUM',
    rows: 4,
    columns: 4,
  ),
  _EarthLevel(
    imageId: 'earth-parrot',
    title: 'Parrot',
    difficulty: 'MEDIUM-HARD',
    rows: 4,
    columns: 5,
  ),
  _EarthLevel(
    imageId: 'earth-forest-friends',
    title: 'Forest Friends',
    difficulty: 'HARD',
    rows: 5,
    columns: 5,
  ),
  _EarthLevel(
    imageId: 'earth-nature-adventure',
    title: 'Nature Adventure',
    difficulty: 'VERY HARD',
    rows: 5,
    columns: 6,
  ),
];

_EarthLevel _earthLevelForStage(int stage) {
  if (stage < 1) {
    throw ArgumentError.value(stage, 'stage', 'Must be a positive level.');
  }
  if (stage <= _earthLevels.length) {
    return _earthLevels[stage - 1];
  }

  final image = EarthImageCatalog.forLevel(stage);
  final difficultyStep = (stage - _earthLevels.length - 1).clamp(0, 8);
  final rows = 6 + difficultyStep ~/ 2;
  final columns = rows + difficultyStep % 2;
  return _EarthLevel(
    imageId: image.id,
    title: image.title,
    difficulty: stage <= 15 ? 'VERY HARD' : 'EXPERT',
    rows: rows,
    columns: columns,
  );
}
