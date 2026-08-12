import 'package:flutter/material.dart';

/// Seed colour for the app's Material 3 scheme, sampled from the assignment
/// designs (the accent used by the primary buttons and pills).
const _seedColor = Color(0xFF2E7DF7);

/// The single light theme used by the app.
ThemeData buildAppTheme() {
  final colorScheme = ColorScheme.fromSeed(seedColor: _seedColor);
  return ThemeData(
    colorScheme: colorScheme,
    scaffoldBackgroundColor: colorScheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      elevation: 0,
      centerTitle: false,
    ),
  );
}
