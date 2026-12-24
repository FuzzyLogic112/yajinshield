import 'package:flutter/material.dart';

/// Rose Mist × Arctic Graphite (玫瑰冰雾 × 深海石墨) Liquid Glass design tokens.
/// Ambient mist canvas, translucent frosted cards, graphite depth, rose-quartz accent.
abstract final class AppColors {
  // Ambient Mist Canvas
  static const Color mistTop = Color(0xFFF5EDF1);
  static const Color mistMid = Color(0xFFFBF6F8);
  static const Color mistBottom = Color(0xFFE6DCE2);

  // Core Surfaces & Glass Rims
  static const Color canvas = Color(0xE8FFFFFF);
  static const Color surface = Color(0xFFF5EDF1);
  static const Color glassFill = Color(0xB8FFFFFF);
  static const Color glassFillStrong = Color(0xD8FFFFFF);
  static const Color glassRim = Color(0xCCFFFFFF);

  // Arctic Graphite Ink Hierarchy
  static const Color ink = Color(0xFF171C24);
  static const Color graphiteLight = Color(0xFF2D3644);
  static const Color muted = Color(0xFF5A606D);
  static const Color subtle = Color(0xFF838996);
  static const Color hairline = Color(0xFFDCD3D8);

  // Rose-Quartz Accent
  static const Color accent = Color(0xFFB85D78);
  static const Color roseQuartz = Color(0xFFB85D78);
  static const Color accentSoft = Color(0xFFF6E6EC);

  // Graphite Gradient for primary buttons & emblem
  static const LinearGradient graphiteGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [graphiteLight, ink],
  );

  // Frosted Semantic Status Pills (Jade Mist / Warm Sand / Muted Rose)
  static const Color good = Color(0xFF2A6F57);
  static const Color goodSoft = Color(0xFFE5F2EC);
  static const Color worn = Color(0xFF9A6522);
  static const Color wornSoft = Color(0xFFF8EFE0);
  static const Color damaged = Color(0xFFA83A52);
  static const Color damagedSoft = Color(0xFFF9E6EA);
  static const Color na = Color(0xFF5A606D);
  static const Color naSoft = Color(0xFFEDE8EB);
}

abstract final class AppTheme {
  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.ink,
      onPrimary: Colors.white,
      secondary: AppColors.accent,
      onSecondary: Colors.white,
      error: AppColors.damaged,
      onError: Colors.white,
      surface: AppColors.mistMid,
      onSurface: AppColors.ink,
      outline: AppColors.hairline,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Colors.transparent,
      dividerColor: AppColors.hairline.withAlpha(190),
      fontFamily: 'NotoSansSC',
      fontFamilyFallback: const [
        'NotoSansSC',
        'PingFang SC',
        'Hiragino Sans GB',
        'Microsoft YaHei',
        'Noto Sans SC',
        'sans-serif',
      ],
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xB8FBF6F8),
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'NotoSansSC',
          color: AppColors.ink,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.25,
        ),
        shape: Border(
          bottom: BorderSide(color: Color(0x80FFFFFF), width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.hairline.withAlpha(180),
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xB8FFFFFF),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        labelStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
        hintStyle: const TextStyle(color: AppColors.subtle, fontSize: 13),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.hairline.withAlpha(220), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.hairline.withAlpha(130), width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.ink,
          foregroundColor: Colors.white,
          iconColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: 'NotoSansSC',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: const Color(0xCCFFFFFF),
          side: BorderSide(color: AppColors.hairline.withAlpha(220), width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: 'NotoSansSC',
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          textStyle: const TextStyle(
            fontFamily: 'NotoSansSC',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xF5FBF6F8),
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.glassRim, width: 1),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.accentSoft,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(
          fontFamily: 'NotoSansSC',
          color: Colors.white,
          fontSize: 13,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
