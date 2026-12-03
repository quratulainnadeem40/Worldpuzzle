import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/main.dart';

void main() {
  testWidgets('WorldPuzzle app widget renders', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: WorldPuzzleApp()),
    );
    expect(find.byType(WorldPuzzleApp), findsOneWidget);
  });
}