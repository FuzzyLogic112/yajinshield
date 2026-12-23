import 'package:flutter/material.dart';

/// DESIGN.md / Apple-Linear inspired 90/10 monochrome design tokens.
/// Pure surfaces, hairline dividers, crisp ink hierarchy, single #0066CC accent.
abstract final class AppColors {
  static const Color canvas = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFF7F7F8);
  static const Color ink = Color(0xFF181818);
  static const Color muted = Color(0xFF6A6A6A);
  static const Color subtle = Color(0xFF8E8E93);
  static const Color hairline = Color(0xFFE5E5E7);
  static const Color accent = Color(0xFF0066CC);
  static const Color accentSoft = Color(0xFFEBF3FC);

  // Restrained semantic states strictly for inspection ratings & dispute alerts
  static const Color good = Color(0xFF1F7A4C);
  static const Color goodSoft = Color(0xFFEEF7F2);
  static const Color worn = Color(0xFF9A6700);
  static const Color wornSoft = Color(0xFFFDF5E6);
  static const Color damaged = Color(0xFFC9342B);
  static const Color damagedSoft = Color(0xFFFDEEEE);
  static const Color na = Color(0xFF6A6A6A);
  static const Color naSoft = Color(0xFFF2F2F4);
}

abstract final class AppTheme {
  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.accent,
      onPrimary: Colors.white,
      secondary: AppColors.ink,
      onSecondary: Colors.white,
      error: AppColors.damaged,
      onError: Colors.white,
      surface: AppColors.canvas,
      onSurface: AppColors.ink,
      outline: AppColors.hairline,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.surface,
      dividerColor: AppColors.hairline,
      fontFamilyFallback: const [
        'PingFang SC',
        'Hiragino Sans GB',
        'Microsoft YaHei',
        'Noto Sans SC',
        'sans-serif',
      ],
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        shape: Border(
          bottom: BorderSide(color: AppColors.hairline, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.canvas,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        labelStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
        hintStyle: const TextStyle(color: AppColors.subtle, fontSize: 13),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.hairline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.hairline, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.canvas,
          side: const BorderSide(color: AppColors.hairline, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.canvas,
        elevation: 0,
        indicatorColor: AppColors.accentSoft,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
