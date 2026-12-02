import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_autopilot/presentation/theme/pfa_theme.dart';
import 'package:personal_finance_autopilot/presentation/widgets/common/app_icon_badge.dart';

void main() {
  group('PfaTheme Palette & System', () {
    testWidgets('Light theme builds valid Material 3 ColorScheme matching icon', (tester) async {
      final lightTheme = PfaTheme.light;
      expect(lightTheme.useMaterial3, isTrue);

      final cs = lightTheme.colorScheme;
      // Primary should be deep oceanic emerald/teal
      expect(cs.primary, const Color(0xFF006A60));
      expect(cs.brightness, Brightness.light);

      // Contrast and token checks
      expect(PfaTheme.incomeColor, const Color(0xFF10B981));
      expect(PfaTheme.expenseColor, const Color(0xFFE11D48));
      expect(PfaTheme.savingsColor, const Color(0xFF0284C7));
      expect(PfaTheme.investmentColor, const Color(0xFFF59E0B));
    });

    testWidgets('Dark theme builds valid Material 3 ColorScheme matching icon', (tester) async {
      final darkTheme = PfaTheme.dark;
      expect(darkTheme.useMaterial3, isTrue);

      final cs = darkTheme.colorScheme;
      // Primary should be radiant mint jade
      expect(cs.primary, const Color(0xFF4EE2CD));
      expect(cs.brightness, Brightness.dark);

      // Dark background should be obsidian forest slate
      expect(cs.surface, const Color(0xFF0D1514));
    });

    test('Semantic ingestion sources match icon visual accents', () {
      expect(PfaTheme.sourceEmailColor, const Color(0xFF0284C7));
      expect(PfaTheme.sourceSmsColor, const Color(0xFF0D9488));
      expect(PfaTheme.sourceDocumentColor, const Color(0xFFF59E0B));
      expect(PfaTheme.sourceBankColor, const Color(0xFF006A60));
    });
  });

  group('AppIconBadge Widget', () {
    testWidgets('mounts properly with default parameters', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: PfaTheme.light,
          home: const Scaffold(
            body: Center(
              child: AppIconBadge(size: 48),
            ),
          ),
        ),
      );

      expect(find.byType(AppIconBadge), findsOneWidget);
      expect(find.byType(ClipRRect), findsOneWidget);
    });

    testWidgets('mounts with custom hero tag and elevation', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: PfaTheme.dark,
          home: const Scaffold(
            body: Center(
              child: AppIconBadge(
                size: 64,
                elevation: 4,
                heroTag: 'test-icon-hero',
              ),
            ),
          ),
        ),
      );

      expect(find.byType(Hero), findsOneWidget);
    });
  });
}
