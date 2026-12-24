import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/games/block_blast/block_blast_entry.dart';
import 'package:world_puzzle/games/color_block_jam/color_block_jam_entry.dart';
import 'package:world_puzzle/games/game_2048/game_2048_entry.dart';
import 'package:world_puzzle/games/teatilt/core/storage/save_store.dart';
import 'package:world_puzzle/games/teatilt/data/cities.dart';
import 'package:world_puzzle/games/teatilt/state/profile.dart';
import 'package:world_puzzle/games/teatilt/teatilt_entry.dart';
import 'package:world_puzzle/games/teatilt/ui/screens/ride_screen.dart';
import 'package:world_puzzle/games/water_sort/water_sort_entry.dart';
import 'package:world_puzzle/games/word_search/word_search_entry.dart';
import 'package:world_puzzle/screens/eight_planet_screen.dart';
import 'package:world_puzzle/screens/home_screen.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/mascot_avatar.dart';

void main() {
  testWidgets(
      'MainHubScreen and EightPlanetsScreen fit representative viewports',
      (tester) async {
    SharedPreferences.setMockInitialValues({'playerName': 'Player_Abdullah'});
    final state = GameState.instance;
    await state.init();
    expect(state.playerName, 'Player');
    await state.resetAllProgress();
    expect(state.playerName, 'Player');

    const sizes = [
      Size(320, 568),
      Size(393, 852),
      Size(430, 932),
      Size(640, 360),
    ];
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey('hub_$size'),
          home: const MainHubScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull, reason: 'MainHub at $size');
      expect(find.text('Daily Challenge'), findsOneWidget);
      expect(find.textContaining('Hi Player'), findsOneWidget);
      expect(find.textContaining('Abdullah'), findsNothing);
      expect(find.text('Play Now'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byType(AstronautAndRobotMascot), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey('games_$size'),
          home: const EightPlanetsScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull, reason: 'EightPlanets at $size');
      expect(find.text('All Games'), findsOneWidget);
    }
  });

  testWidgets('tapping currency pill on MainHubScreen opens Cosmic Shop',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({'coins': 500, 'gems': 25});
    await GameState.instance.init();

    await tester.pumpWidget(const MaterialApp(home: MainHubScreen()));
    await tester.pump(const Duration(milliseconds: 250));

    await tester.tap(find.text('500'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Cosmic Shop'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Games & Worlds launches Block Blast, TeaTilt, Color Block Jam, Water Sort and Word Search cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await GameState.instance.init();
    await GameState.instance.resetAllProgress();

    await tester.pumpWidget(const MaterialApp(home: EightPlanetsScreen()));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('1. Block Blast'), findsOneWidget);
    expect(find.text('2. TeaTilt'), findsOneWidget);
    expect(find.text('3. Color Block Jam'), findsOneWidget);
    expect(find.text('4. Water Sort'), findsOneWidget);

    await tester.tap(find.text('1. Block Blast'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(BlockBlastEntryScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    Navigator.of(tester.element(find.byType(BlockBlastEntryScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('2. TeaTilt'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('2. TeaTilt'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(TeaTiltEntryScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    Navigator.of(tester.element(find.byType(TeaTiltEntryScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('3. Color Block Jam'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('3. Color Block Jam'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(ColorBlockJamEntryScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    Navigator.of(tester.element(find.byType(ColorBlockJamEntryScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('4. Water Sort'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('4. Water Sort'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(WaterSortEntryScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    Navigator.of(tester.element(find.byType(WaterSortEntryScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.scrollUntilVisible(
      find.text('5. Word Search'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('5. Word Search'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    Navigator.of(tester.element(find.byType(WordSearchEntryScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.scrollUntilVisible(
      find.text('6. 2048'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('6. 2048'));
    await tester.pump();
    await tester.tap(find.text('6. 2048'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(Game2048EntryScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'TeaTilt launches RideScreen directly and exits cleanly to Hub',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    final profile = Profile(store);
    await profile.load();

    // Verify endless progressive TeaTilt levels 85+ scale up in difficulty.
    final lvl84 = Cities.levelForGlobal(84);
    final lvl85 = Cities.levelForGlobal(85);
    final lvl105 = Cities.levelForGlobal(105);
    expect(lvl85.endless, isTrue);
    expect(lvl85.traffic, greaterThan(lvl84.traffic));
    expect(lvl105.length, greaterThan(lvl85.length));
    expect(lvl105.traffic, greaterThan(lvl85.traffic));
    expect(lvl105.breakers, greaterThan(lvl85.breakers));

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TeaTiltEntryScreen(
                      initialProfile: profile,
                    ),
                  ),
                ),
                child: const Text('Open TeaTilt'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Open TeaTilt'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(RideScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Paused'), findsOneWidget);
    expect(find.text('Levels'), findsOneWidget);
    expect(find.text('Back to Hub'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Back to Hub'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump();
    await tester.tap(find.text('Back to Hub'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Open TeaTilt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
