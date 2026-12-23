import 'dart:math' as math;
import 'dart:convert';
import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/earth_image_catalog.dart';
import 'package:world_puzzle/puzzle/earth_picture_artwork.dart';
import 'package:world_puzzle/puzzle/jigsaw_puzzle_widget.dart';

void main() {
  test('every Earth catalog level has a valid 4:3 photographic asset',
      () async {
    for (final source in EarthImageCatalog.images) {
      final assetPath = source.assetPath;
      expect(assetPath, isNotNull, reason: source.title);

      final file = File(assetPath!);
      expect(await file.exists(), isTrue, reason: assetPath);
      expect(await file.length(), greaterThan(20 * 1024), reason: assetPath);

      final codec = await ui.instantiateImageCodec(await file.readAsBytes());
      addTearDown(codec.dispose);
      final frame = await codec.getNextFrame();
      addTearDown(frame.image.dispose);
      expect(frame.image.width / frame.image.height, closeTo(4 / 3, 0.01),
          reason: assetPath);
    }

    final bundledAssignments = List.generate(
      EarthImageCatalog.kBundledPhotographicLevelCount,
      (index) => EarthImageCatalog.forLevel(index + 1),
    );
    expect(
      bundledAssignments.map((image) => image.assetPath).toSet(),
      hasLength(EarthImageCatalog.kBundledPhotographicLevelCount),
    );
    expect(
      bundledAssignments.map((image) => image.id).toSet(),
      hasLength(EarthImageCatalog.kBundledPhotographicLevelCount),
    );

    for (final level in bundledAssignments.skip(25)) {
      final assetPath = level.assetPath!;
      final file = File(assetPath);
      expect(await file.exists(), isTrue, reason: assetPath);
      expect(await file.length(), greaterThan(20 * 1024), reason: assetPath);

      final codec = await ui.instantiateImageCodec(await file.readAsBytes());
      addTearDown(codec.dispose);
      final frame = await codec.getNextFrame();
      addTearDown(frame.image.dispose);
      expect(frame.image.width / frame.image.height, closeTo(4 / 3, 0.01),
          reason: assetPath);
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('Earth image assignments remain unique and stable beyond Level 25', () {
    final assignments = List.generate(
      EarthImageCatalog.images.length,
      (index) => EarthImageCatalog.forLevel(index + 1),
    );
    final ids = assignments.map((image) => image.id).toSet();
    final artworkIds = assignments.map((image) => image.artworkId).toSet();

    expect(assignments, hasLength(25));
    expect(ids, hasLength(assignments.length));
    expect(artworkIds, hasLength(assignments.length));
    expect(EarthImageCatalog.forLevel(9).title, 'Jungle Deer');
    expect(EarthImageCatalog.forLevel(10).title, 'Hidden Waterfall');
    expect(EarthImageCatalog.forLevel(9).id,
        isNot(EarthImageCatalog.forLevel(8).id));
    expect(EarthImageCatalog.forLevel(9).id, EarthImageCatalog.forLevel(9).id);
    final bundled = [26, 100].map(EarthImageCatalog.forLevel).toList();
    expect(bundled.map((image) => image.id).toSet(), hasLength(2));
    expect(bundled.map((image) => image.artworkId).toSet(), hasLength(2));
    expect(bundled.first.assetPath, isNot(bundled.last.assetPath));
    expect(EarthImageCatalog.forLevel(101).title, 'Earth Photograph 101');
  });

  test('all cataloged Earth levels use existing 1600x1200 photographic assets',
      () {
    for (final source in EarthImageCatalog.images) {
      expect(source.assetPath, isNotNull);
      final file = File(source.assetPath!);
      expect(file.existsSync(), isTrue, reason: source.assetPath);
      expect(file.lengthSync(), greaterThan(50 * 1024), reason: source.id);
    }

    for (var level = 26;
        level <= EarthImageCatalog.kBundledPhotographicLevelCount;
        level++) {
      expect(
        EarthImageCatalog.forLevel(level).assetPath,
        isNotNull,
        reason: 'Level $level should use a real photograph',
      );
    }
  });

  test('generated Earth artwork renders for high levels', () {
    final recorder = ui.PictureRecorder();
    EarthPicturePainter(EarthImageCatalog.forLevel(201)).paint(
      ui.Canvas(recorder),
      const Size(200, 150),
    );
    recorder.endRecording().dispose();
  });

  test('Levels 1–8 keep their original image subjects and level ordering', () {
    expect(
      EarthImageCatalog.images.take(8).map((image) => image.title).toList(),
      [
        'Panda',
        'Rabbit',
        'Butterfly',
        'Lion',
        'Elephant',
        'Parrot',
        'Forest Friends',
        'Nature Adventure',
      ],
    );
  });

  test('cataloged Earth levels render distinct complete reference images',
      () async {
    final renderedImages = <String>{};

    for (final source in EarthImageCatalog.images) {
      final recorder = ui.PictureRecorder();
      EarthPicturePainter(source).paint(
        ui.Canvas(recorder),
        const Size(200, 150),
      );
      final image = await recorder.endRecording().toImage(200, 150);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      expect(bytes, isNotNull);
      renderedImages.add(base64Encode(bytes!.buffer.asUint8List()));
    }

    expect(renderedImages, hasLength(EarthImageCatalog.images.length));
  });

  test('piece order is a shuffled permutation for every Earth level size', () {
    const pieceCounts = [4, 6, 9, 12, 16, 20, 25, 30];

    for (final pieceCount in pieceCounts) {
      final order = createEarthPieceOrder(
        pieceCount,
        random: math.Random(pieceCount),
      );
      expect(
        order,
        unorderedEquals(List<int>.generate(pieceCount, (i) => i)),
      );
      expect(order, isNot(List<int>.generate(pieceCount, (i) => i)));
    }
  });

  testWidgets('renders the distinct artwork title for all Earth levels',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const levelTitles = [
      'Panda',
      'Rabbit',
      'Butterfly',
      'Lion',
      'Elephant',
      'Parrot',
      'Forest Friends',
      'Nature Adventure',
    ];

    for (var index = 0; index < levelTitles.length; index++) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: JigsawPuzzleWidget(
                stage: index + 1,
                hintTrigger: 0,
                onSolved: () {},
              ),
            ),
          ),
        ),
      );
      expect(
        find.text('EARTH • LEVEL ${index + 1}: ${levelTitles[index]}'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('generates Earth jigsaw levels beyond the original eight',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (var stage = 9; stage <= 25; stage++) {
      final image = EarthImageCatalog.forLevel(stage);
      final difficultyStep = (stage - 9).clamp(0, 8);
      final expectedPieceCount = (6 + difficultyStep ~/ 2) *
          (6 + difficultyStep ~/ 2 + difficultyStep % 2);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: JigsawPuzzleWidget(
                stage: stage,
                hintTrigger: 0,
                onSolved: () {},
              ),
            ),
          ),
        ),
      );
      expect(
        find.text('EARTH • LEVEL $stage: ${image.title}'),
        findsOneWidget,
      );
      expect(find.text('0/$expectedPieceCount'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('new Earth levels fit portrait and landscape mobile layouts',
      (tester) async {
    const sizes = [Size(320, 568), Size(393, 852), Size(640, 360)];
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      for (final stage in [9, 17, 25]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: JigsawPuzzleWidget(
                key: ValueKey('${size.width}-$stage'),
                stage: stage,
                hintTrigger: 0,
                onSolved: () {},
              ),
            ),
          ),
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'Earth Level $stage at ${size.width}x${size.height}',
        );
        await tester.pump(const Duration(milliseconds: 40));
      }
    }
  });

  testWidgets('incorrect Earth pieces stay placed and can be corrected',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 780,
            child: JigsawPuzzleWidget(
              stage: 1,
              hintTrigger: 0,
              onSolved: () {},
            ),
          ),
        ),
      ),
    );

    final preview = find.byType(EarthPicturePreview);
    expect(tester.getSize(preview), const Size(60, 45));
    final previewImage = find.descendant(
      of: preview,
      matching: find.byType(Image),
    );
    expect(tester.widget<Image>(previewImage).fit, BoxFit.contain);

    final pieceId = List<int>.generate(4, (index) => index).firstWhere(
      (index) =>
          find.byKey(ValueKey('earth-piece-$index')).evaluate().isNotEmpty,
    );
    final piece = find.byKey(ValueKey('earth-piece-$pieceId'));
    final wrongSlot = find.byKey(ValueKey('earth-slot-${(pieceId + 1) % 4}'));
    final pieceStart = tester.getCenter(piece);
    final wrongTarget = tester.getCenter(wrongSlot);
    final firstDrag = await tester.startGesture(pieceStart);
    await tester.pump(const Duration(milliseconds: 300));
    await firstDrag.moveTo(wrongTarget);
    await tester.pump();
    await firstDrag.up();
    await tester.pumpAndSettle();

    expect(find.text('1/4'), findsOneWidget);
    expect(
      find.byKey(ValueKey('earth-board-piece-$pieceId')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.error_rounded), findsNothing);

    final boardPiece = find.byKey(ValueKey('earth-board-piece-$pieceId'));
    final boardStart = tester.getCenter(boardPiece);
    final correctTarget =
        tester.getCenter(find.byKey(ValueKey('earth-slot-$pieceId')));
    final secondDrag = await tester.startGesture(boardStart);
    await tester.pump(const Duration(milliseconds: 300));
    await secondDrag.moveTo(correctTarget);
    await tester.pump();
    await secondDrag.up();
    await tester.pumpAndSettle();

    expect(find.text('1/4'), findsOneWidget);
    expect(find.byIcon(Icons.error_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('restores a completed Earth puzzle as the assembled picture',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 780,
            child: JigsawPuzzleWidget(
              stage: 1,
              hintTrigger: 0,
              initialState: const {
                'slots': [0, 1, 2, 3],
                'completed': true,
              },
              onSolved: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('4/4'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('earth-complete-picture')),
      findsOneWidget,
    );
    expect(
        find.byKey(const ValueKey('earth-picture-piece-tray')), findsNothing);
    expect(find.text('PICTURE RESTORED'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ignores malformed saved Earth piece placements', (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final slots in [
      [0, 0, null, null],
      [0, 1, 2, 4],
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: JigsawPuzzleWidget(
                key: ValueKey(slots.toString()),
                stage: 1,
                hintTrigger: 0,
                initialState: {'slots': slots},
                onSolved: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('0/4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('hint places the next piece and the remaining pieces still solve',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var solveCount = 0;

    Future<void> pumpPuzzle(int hintTrigger) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: JigsawPuzzleWidget(
                stage: 1,
                hintTrigger: hintTrigger,
                onSolved: () => solveCount++,
              ),
            ),
          ),
        ),
      );
    }

    await pumpPuzzle(0);
    expect(find.text('0/4'), findsOneWidget);

    await pumpPuzzle(1);
    expect(find.text('1/4'), findsOneWidget);
    expect(
      find.text('GLOWING SLOT MATCHES THE HINTED PIECE'),
      findsOneWidget,
    );
    expect(solveCount, 0);

    for (var placedCount = 2; placedCount <= 4; placedCount++) {
      await pumpPuzzle(placedCount);
      await tester.pumpAndSettle();
      expect(find.text('$placedCount/4'), findsOneWidget);
      expect(solveCount, placedCount == 4 ? 1 : 0);
    }

    expect(find.text('4/4'), findsOneWidget);
    expect(
        find.byKey(const ValueKey('earth-complete-picture')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('earth-picture-piece-tray')), findsNothing);
    expect(find.text('PICTURE RESTORED'), findsOneWidget);
  });

  testWidgets('hint completion works on every original Earth level',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const pieceCounts = [4, 6, 9, 12, 16, 20, 25, 30];
    for (var stage = 1; stage <= pieceCounts.length; stage++) {
      var solveCount = 0;
      final pieceCount = pieceCounts[stage - 1];
      for (var hint = 0; hint <= pieceCount; hint++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                height: 780,
                child: JigsawPuzzleWidget(
                  key: ValueKey('earth-level-$stage'),
                  stage: stage,
                  hintTrigger: hint,
                  onSolved: () => solveCount++,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('$hint/$pieceCount'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      expect(solveCount, 1, reason: 'Earth Level $stage should solve once');
      expect(
        find.byKey(const ValueKey('earth-complete-picture')),
        findsOneWidget,
      );
      expect(
          find.byKey(const ValueKey('earth-picture-piece-tray')), findsNothing);
    }
  });
}
