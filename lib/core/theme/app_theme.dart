import 'package:flutter/material.dart';

/// Design tokens for FundForMe, matching the crisp light minimalist aesthetic.
abstract final class AppColors {
  static const Color canvas = Color(0xFFF5F6F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFEAECF0);
  static const Color subtleFill = Color(0xFFF2F3F5);
  static const Color ink = Color(0xFF141416);
  static const Color inkSecondary = Color(0xFF4B4F58);
  static const Color muted = Color(0xFF8E929B);
  static const Color barInactive = Color(0xFFE6E8EE);

  static const Color accent = Color(0xFF7B5CFF);
  static const Color accentLight = Color(0xFFA994FF);
  static const Color accentSoft = Color(0xFFF2EEFF);

  /// Chinese fund convention: red = up (gain), green = down (loss).
  static const Color up = Color(0xFFE5484D);
  static const Color upSoft = Color(0xFFFFF0F0);
  static const Color down = Color(0xFF12B76A);
  static const Color downSoft = Color(0xFFECFDF3);
}

abstract final class AppRadii {
  static const double card = 18;
  static const double control = 12;
  static const double pill = 999;

  static final BorderRadius cardRadius = BorderRadius.circular(card);
  static final BorderRadius controlRadius = BorderRadius.circular(control);
  static final BorderRadius pillRadius = BorderRadius.circular(pill);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
}

abstract final class AppTypography {
  /// Cross-platform CJK fallback chain so Linux/Kylin, macOS, and Windows
  /// render Chinese text cleanly without tofu boxes.
  static const List<String> fontFamilyFallback = <String>[
    'Noto Sans CJK SC',
    'PingFang SC',
    'Microsoft YaHei',
    'HarmonyOS Sans SC',
    'MiSans',
    'Source Han Sans SC',
    'Droid Sans Fallback',
    'sans-serif',
  ];
}

abstract final class AppTextStyles {
  /// Returns a [TextStyle] configured with tabular lining figures so numeric
  /// columns and KPI values align cleanly without jitter.
  static TextStyle tabular({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.ink,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle kpiValue({Color color = AppColors.ink}) => tabular(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.2,
        letterSpacing: -0.5,
      );

  static TextStyle sectionTitle({Color color = AppColors.ink}) => TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.3,
        letterSpacing: -0.2,
        fontFamilyFallback: AppTypography.fontFamilyFallback,
      );

  static TextStyle labelMuted({double fontSize = 12}) => TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w500,
        color: AppColors.muted,
        height: 1.3,
        fontFamilyFallback: AppTypography.fontFamilyFallback,
      );
}

abstract final class AppTheme {
  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.light,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      primary: AppColors.accent,
      onPrimary: Colors.white,
      secondary: AppColors.ink,
      onSecondary: Colors.white,
      outline: AppColors.border,
      error: AppColors.up,
    );

    const baseTextTheme = TextTheme(
      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
        letterSpacing: -0.4,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
        letterSpacing: -0.2,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.ink,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.muted,
      ),
      labelLarge: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.muted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      scaffoldBackgroundColor: AppColors.canvas,
      canvasColor: AppColors.canvas,
      dividerColor: AppColors.border,
      textTheme: baseTextTheme.apply(
        fontFamilyFallback: AppTypography.fontFamilyFallback,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.cardRadius,
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.subtleFill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: AppRadii.controlRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.controlRadius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.controlRadius,
          borderSide: const BorderSide(color: AppColors.accent, width: 1.2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.ink,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.pillRadius),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: const BorderSide(color: AppColors.border, width: 1),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.pillRadius),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.cardRadius,
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.controlRadius),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.subtleFill,
        selectedColor: AppColors.ink,
        side: const BorderSide(color: AppColors.border, width: 1),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.pillRadius),
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
    );
  }
}
