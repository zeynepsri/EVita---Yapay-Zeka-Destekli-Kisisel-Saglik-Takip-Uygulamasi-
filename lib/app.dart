import 'package:flutter/material.dart';

import 'auth_gate.dart';
import 'theme/evita_theme.dart';

class EvitaApp extends StatelessWidget {
  const EvitaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: EvitaThemeController.mode,
      builder: (context, themeMode, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Evita',
          theme: evitaThemeData(Brightness.light),
          darkTheme: evitaThemeData(Brightness.dark),
          themeMode: themeMode,
          home: const AuthGate(),
        );
      },
    );
  }
}
