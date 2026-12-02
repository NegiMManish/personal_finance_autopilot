import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_autopilot/core/dependency_injection/injection.dart';
import 'package:personal_finance_autopilot/presentation/screens/transactions/email_import_screen.dart';
import 'package:personal_finance_autopilot/presentation/screens/transactions/sms_import_screen.dart';

void main() {
  setUpAll(() async {
    await configureDependencies();
  });

  testWidgets('SmsImportScreen mounts and displays action buttons', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SmsImportScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('SMS Import'), findsOneWidget);
    expect(find.text('Paste SMS'), findsOneWidget);
    expect(find.text('Load Samples'), findsOneWidget);
  });

  testWidgets('EmailImportScreen mounts and displays providers', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: EmailImportScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Email Import'), findsOneWidget);
    expect(find.text('Paste Email'), findsOneWidget);
    expect(find.text('Try Demo Emails'), findsOneWidget);
    expect(find.text('Gmail'), findsOneWidget);
    expect(find.text('Outlook / Office 365'), findsOneWidget);
  });
}
