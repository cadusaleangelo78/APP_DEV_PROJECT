import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trackflow/api.dart';
import 'package:trackflow/models.dart';
import 'package:trackflow/settings_screen.dart';
import 'package:trackflow/widgets.dart';

void main() {
  testWidgets('settings loads preferences and opens the FAQ', (tester) async {
    final settings = <String, dynamic>{
      'transactionNotifications': true,
      'incomeNotifications': true,
      'expenseNotifications': true,
      'budgetReminders': true,
      'monthlySummaries': true,
      'securityNotifications': true,
      'theme': 'system',
    };
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/settings') && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'user': {
              'id': 1,
              'fullName': 'Test User',
              'username': 'test_user',
              'email': 'test@example.test',
              'phone': '1234567890',
            },
            'settings': settings,
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/settings') && request.method == 'PATCH') {
        settings.addAll(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(jsonEncode({'settings': settings}), 200);
      }
      return http.Response('{"error":"Unexpected test request."}', 404);
    });
    final api = TrackFlowApi(
      client: client,
      storage: FlutterTrackFlowStorage(const FlutterSecureStorage()),
      baseUrl: 'https://test.example/api',
    );
    ThemeMode? selectedTheme;

    await tester.pumpWidget(MaterialApp(
      home: SettingsScreen(
        api: api,
        user: const TrackFlowUser(
          id: 1,
          fullName: 'Test User',
          username: 'test_user',
          email: 'test@example.test',
          phone: '1234567890',
        ),
        onSignOut: () async {},
        onProfileUpdated: (_) {},
        onThemeChanged: (mode) => selectedTheme = mode,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Profile & settings'), findsOneWidget);
    expect(find.text('Transaction notifications'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.dragUntilVisible(
      find.text('Frequently asked questions'),
      find.byType(ListView),
      const Offset(0, -350),
    );
    await tester.tap(find.text('Frequently asked questions'));
    await tester.pumpAndSettle();
    expect(find.text('What is TrackFlow?'), findsOneWidget);
    await tester.tap(find.text('What is TrackFlow?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('manually track'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Dark'),
      find.byType(ListView),
      const Offset(0, -250),
    );
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(settings['theme'], 'dark');
    expect(selectedTheme, ThemeMode.dark);

    await api.dispose();
  });

  testWidgets('expense donut chart shows the actual total', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: ExpenseDonutChart(
          slices: [
            DonutSlice(label: 'Food', amount: 12500, color: Colors.green),
            DonutSlice(label: 'Bills', amount: 7500, color: Colors.blue),
          ],
        ),
      ),
    ));

    expect(find.text('\$200.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
