import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_autopilot/core/dependency_injection/injection.dart';
import 'package:personal_finance_autopilot/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:personal_finance_autopilot/presentation/theme/pfa_theme.dart';

void main() {
  setUp(() async {
    await configureDependencies();
  });

  tearDown(() async {
    await getIt.reset();
  });

  group('Dashboard UI Components', () {
    testWidgets('Dashboard renders segmented period tabs with high readability', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: PfaTheme.light,
            home: const Scaffold(
              body: DashboardScreen(),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify that all 4 period tabs are rendered
      expect(find.text('Week'), findsOneWidget);
      expect(find.text('Month'), findsOneWidget);
      expect(find.text('Year'), findsOneWidget);
      expect(find.text('Custom'), findsOneWidget);

      // Tap 'Year' tab
      await tester.tap(find.text('Year'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    });
  });
}
