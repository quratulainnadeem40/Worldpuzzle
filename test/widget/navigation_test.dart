import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/app/router.dart';

void main() {
  testWidgets('AppRoutes constants and router configuration load cleanly', (tester) async {
    expect(AppRoutes.splash, '/');
    expect(AppRoutes.home, '/home');
    expect(AppRoutes.achievements, '/achievements');
    expect(AppRoutes.inventory, '/inventory');

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: appRouter,
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}