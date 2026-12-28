import 'package:flutter/material.dart';

/// Uses the platform's readable sans serif and falls back to its Urdu font.
abstract final class AppTypography {
  static TextTheme apply(TextTheme base) => base.copyWith(
    headlineLarge: base.headlineLarge?.copyWith(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1.0, height: 1.13),
    headlineMedium: base.headlineMedium?.copyWith(fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -.6, height: 1.16),
    headlineSmall: base.headlineSmall?.copyWith(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.35),
    titleLarge: base.titleLarge?.copyWith(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -.25),
    titleMedium: base.titleMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w700, height: 1.25),
    bodyMedium: base.bodyMedium?.copyWith(fontSize: 14, height: 1.4),
    bodySmall: base.bodySmall?.copyWith(height: 1.35),
    labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w700),
  );
}
