import 'package:flutter/material.dart';

/// Warm agricultural neutrals, with a rich forest-green primary and jade accent.
abstract final class AppTheme {
  static const deepGreen = Color(0xFF245B45);
  static const leafGreen = Color(0xFFC0DBAB);
  static const waterBlue = Color(0xFF397E9C);
  static const harvestGold = Color(0xFF98641B);
  static const jade = Color(0xFF33796B);

  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final light = brightness == Brightness.light;
    final bg = light ? const Color(0xFFF6F5EF) : const Color(0xFF151D19);
    final surface = light ? Colors.white : const Color(0xFF1C2A24);
    final border = light ? const Color(0xFFE4E4D9) : const Color(0xFF34453B);
    final scheme = ColorScheme.fromSeed(seedColor: deepGreen, brightness: brightness).copyWith(
      primary: light ? deepGreen : leafGreen,
      onPrimary: light ? Colors.white : const Color(0xFF123A29),
      primaryContainer: light ? const Color(0xFFE3EDD8) : const Color(0xFF294E39),
      onPrimaryContainer: light ? const Color(0xFF174933) : const Color(0xFFD1ECCD),
      surfaceContainerLow: light ? const Color(0xFFF0F2EA) : const Color(0xFF223029),
      surfaceContainerHighest: light ? const Color(0xFFE7EBE1) : const Color(0xFF34453B),
      secondary: light ? jade : const Color(0xFF8CD8C5),
      tertiary: light ? harvestGold : const Color(0xFFF1C27A),
      surface: surface,
      onSurface: light ? const Color(0xFF242D25) : const Color(0xFFE9F2EA),
      onSurfaceVariant: light ? const Color(0xFF5D6A60) : const Color(0xFFB9C9BD),
      outlineVariant: border,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(13));
    OutlineInputBorder inputBorder(Color color, {double width = 1}) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: color, width: width));
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      textTheme: base.textTheme.copyWith(
        headlineLarge: base.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.7),
        headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.5),
        titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.4),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: scheme.onSurface,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(color: scheme.onSurface, fontSize: 20, fontWeight: FontWeight.w600),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 66,
        backgroundColor: surface,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        selectedColor: scheme.primary,
        selectedTileColor: scheme.primaryContainer,
        iconColor: scheme.onSurfaceVariant,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: border)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        border: inputBorder(border),
        enabledBorder: inputBorder(border),
        focusedBorder: inputBorder(scheme.primary, width: 1.6),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(scheme.error, width: 1.6),
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
      ),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48), shape: shape,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      )),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46), shape: shape, side: BorderSide(color: border),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      )),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary, foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1),
    );
  }
}
