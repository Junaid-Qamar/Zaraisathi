import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_radius.dart';
import 'app_typography.dart';

/// Warm agricultural neutrals, with a rich forest-green primary and jade accent.
abstract final class AppTheme {
  static const deepGreen = AppColors.forest;
  static const leafGreen = Color(0xFFC2E4B0);
  static const waterBlue = AppColors.waterInk;
  static const harvestGold = AppColors.amberInk;
  static const jade = AppColors.emerald;

  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final light = brightness == Brightness.light;
    final bg = light ? AppColors.ivory : AppColors.darkBackground;
    final surface = light ? Colors.white : AppColors.darkSurface;
    final border = light ? const Color(0xFFE3E8DF) : const Color(0xFF34453B);
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.emerald, brightness: brightness).copyWith(
      primary: light ? AppColors.emerald : leafGreen,
      onPrimary: light ? Colors.white : const Color(0xFF123A29),
      primaryContainer: light ? AppColors.mint : const Color(0xFF294E39),
      onPrimaryContainer: light ? const Color(0xFF174933) : const Color(0xFFD1ECCD),
      surfaceContainerLow: light ? const Color(0xFFF3F7F2) : const Color(0xFF223029),
      surfaceContainerHighest: light ? const Color(0xFFE6EEE5) : const Color(0xFF34453B),
      secondary: light ? jade : const Color(0xFF8CD8C5),
      tertiary: light ? harvestGold : const Color(0xFFF1C27A),
      surface: surface,
      onSurface: light ? AppColors.charcoal : const Color(0xFFE9F2EA),
      onSurfaceVariant: light ? AppColors.muted : const Color(0xFFB9C9BD),
      outlineVariant: border,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.control));
    OutlineInputBorder inputBorder(Color color, {double width = 1}) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.control), borderSide: BorderSide(color: color, width: width));
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      textTheme: AppTypography.apply(base.textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: scheme.onSurface,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(color: scheme.onSurface, fontSize: 18, fontWeight: FontWeight.w700),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 64,
        backgroundColor: surface,
        indicatorColor: scheme.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(size: 22,
          color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant)),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(fontSize: 10.5,
          color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.control)),
        selectedColor: scheme.primary,
        selectedTileColor: scheme.primaryContainer,
        iconColor: scheme.onSurfaceVariant,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: light ? 1 : 0,
        shadowColor: const Color(0x18103D2B),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card), side: BorderSide(color: border)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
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
      dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)), backgroundColor: surface),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
      chipTheme: base.chipTheme.copyWith(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        selectedColor: scheme.primaryContainer, side: BorderSide(color: border), labelStyle: TextStyle(color: scheme.onSurface)),
      dividerTheme: DividerThemeData(color: border, thickness: 1),
    );
  }
}
