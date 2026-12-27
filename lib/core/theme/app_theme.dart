import 'package:flutter/material.dart';

/// Central theme: change colors and shapes here, not inside screens.
abstract final class AppTheme {
  static const deepGreen = Color(0xFF1B5E20);
  static const leafGreen = Color(0xFF66BB6A);

  static final ThemeData light = _build(
    Brightness.light,
    background: const Color(0xFFF7F8F6),
  );

  static final ThemeData dark = _build(
    Brightness.dark,
    background: const Color(0xFF121512),
  );

  static ThemeData _build(Brightness brightness, {required Color background}) {
    final isLight = brightness == Brightness.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: deepGreen,
      brightness: brightness,
    ).copyWith(
      primary: isLight ? deepGreen : leafGreen,
      onPrimary: isLight ? Colors.white : const Color(0xFF00390A),
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isLight ? Colors.white : const Color(0xFF1C211C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight ? Colors.white : const Color(0xFF1C211C),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      // Tall buttons are easier to tap.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: buttonShape,
        ),
      ),
    );
  }
}
