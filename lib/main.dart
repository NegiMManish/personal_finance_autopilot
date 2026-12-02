/// Personal Finance Autopilot — entry point.
///
/// Initialises dependency injection, then launches the Flutter app.
library main;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_finance_autopilot/core/dependency_injection/injection.dart';
import 'package:personal_finance_autopilot/presentation/navigation/app_router.dart';
import 'package:personal_finance_autopilot/presentation/theme/pfa_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise DI container before any widget is mounted.
  await configureDependencies();

  runApp(
    // ProviderScope is the root of the Riverpod widget tree.
    const ProviderScope(
      child: PfaApp(),
    ),
  );
}

class PfaApp extends StatelessWidget {
  const PfaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Autopilot',
      debugShowCheckedModeBanner: false,

      // ── Material 3 themes ───────────────────────────────────────────────
      theme: PfaTheme.light,
      darkTheme: PfaTheme.dark,
      themeMode: ThemeMode.system,

      // ── GoRouter ─────────────────────────────────────────────────────────
      routerConfig: appRouter,
    );
  }
}
