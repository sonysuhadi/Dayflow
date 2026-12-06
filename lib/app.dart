import 'package:flutter/material.dart';

import 'core/auth/auth_gate.dart';
import 'core/theme/app_theme.dart';

class DayFlowApp extends StatelessWidget {
  const DayFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DayFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // DayFlow selalu memakai tema terang sesuai permintaan.
      themeMode: ThemeMode.light,
      home: const AuthGate(),
    );
  }
}
