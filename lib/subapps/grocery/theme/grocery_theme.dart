import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Grocery Tracker's own visual identity — a produce-green accent, distinct
/// from the shell's teal (`lib/core/theme/app_theme.dart`) and scoped only to
/// `/apps/grocery/**` via `GroceryNavShell` (CLAUDE.md's theming section
/// covers the shared Liquid Glass wrapper this sits alongside).
abstract final class GroceryTheme {
  static const seed = Color(0xFF2E7D32);

  /// Matches `CupertinoColors.systemGroupedBackground`'s resolved value in
  /// each brightness, so a Material `Scaffold`'s backdrop reads as the same
  /// surface as the Cupertino grouped-list background sitting on top of it
  /// — otherwise the two disagree and any empty space around short list
  /// content reads as a mismatched void rather than one continuous surface.
  static Color _scaffoldBackground(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF000000)
          : const Color(0xFFF2F2F7);

  static ThemeData material(Brightness brightness) => ThemeData(
        useMaterial3: true,
        brightness: brightness,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: brightness,
        ),
        scaffoldBackgroundColor: _scaffoldBackground(brightness),
      );

  static CupertinoThemeData cupertino(Brightness brightness) =>
      CupertinoThemeData(
        brightness: brightness,
        primaryColor: seed,
        barBackgroundColor: const Color(0x00000000),
        scaffoldBackgroundColor: _scaffoldBackground(brightness),
      );
}
