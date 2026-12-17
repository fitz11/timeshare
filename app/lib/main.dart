// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_gate.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_ui/ts_ui.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the app logger
  await AppLogger().initialize();

  // Load the IANA time-zone database before any provider or widget reads a
  // zone; every event time is interpreted through it.
  TimeZones.initialize();

  runApp(const ProviderScope(child: Timeshare()));
}

class Timeshare extends ConsumerWidget {
  const Timeshare({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'TimeShare',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(lightColorScheme, Brightness.light),
      darkTheme: buildTheme(darkColorScheme, Brightness.dark),
      themeMode: ThemeMode.system,
      routes: {
        '/home': (context) => const HomeScaffold(),
        '/login': (context) => const AuthScreen(),
      },
      home: const AuthGate(),
    );
  }
}
