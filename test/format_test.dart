import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackflow/screens.dart';
import 'package:trackflow/widgets.dart';

void main() {
  test('money formatter uses integer cents and grouping', () {
    expect(formatMoney(125050), '\$1,250.50');
    expect(formatMoney(-2300), '-\$23.00');
    expect(formatMoney(0), '\$0.00');
  });

  test('date formatter renders stored ISO dates', () {
    expect(formatDate('2026-11-03'), 'Nov 3, 2026');
    expect(formatDate('invalid'), 'invalid');
  });

  testWidgets('onboarding advances through its three introduction screens',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var completed = false;
    await tester.pumpWidget(MaterialApp(
      home: OnboardingScreen(onDone: () async {
        completed = true;
      }),
    ));

    expect(find.text('Every little expense, accounted for.'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Your whole financial life, in one place.'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Feel good about what comes next.'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
  });
}
