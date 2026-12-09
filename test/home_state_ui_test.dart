import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/screens/home_screen.dart';
import 'package:world_puzzle/screens/rewards_and_more_screen.dart';
import 'package:world_puzzle/service/storage_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'coins': 4321,
      'gems': 89,
      'levelProgress': 0.42,
      'equippedSuitIndex': 2,
      'ownedSuits': ['0', '2'],
    });
    await GameState.instance.init();
  });

  testWidgets('home HUD displays the saved currency and level progress',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: MainHubScreen()),
    );

    expect(find.text('4321'), findsOneWidget);
    expect(find.text('89'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is LinearProgressIndicator && widget.value == 0.42,
      ),
      findsOneWidget,
    );
    final avatar = tester.widget<Container>(
      find.byKey(const ValueKey('equipped-suit-avatar')),
    );
    final decoration = avatar.decoration! as BoxDecoration;
    expect(
      (decoration.gradient! as LinearGradient).colors,
      const [Color(0xFF22D3EE), Color(0xFFA855F7)],
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Rewards screen displays both saved currencies', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RewardsAndMoreScreen()),
    );

    expect(find.text('4321'), findsOneWidget);
    expect(find.text('89'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
