import 'package:flutter/material.dart';

/// Design tokens for FundForMe: light monochrome canvas with frosted glass
/// cards, pure white surfaces, near-black ink, and finance red/green accents.
abstract final class AppColors {
  // Canvas
  static const Color canvas = Color(0xFFF1F2F5);
  static const Color canvasTop = Color(0xFFF9F9FB);
  static const Color canvasBottom = Color(0xFFE7E9EF);

  // Surfaces
  static const Color surface = Color(0xFFFFFFFF);

  /// Frosted-glass fills: translucent white over the soft canvas blobs. Kept
  /// fairly opaque so regular cards stay crisp without expensive backdrop blur.
  static const Color glassFill = Color(0xE3FFFFFF);
  static const Color glassFillStrong = Color(0xF5FFFFFF);
  static const Color glassBorder = Color(0xEDFFFFFF);

  static const Color border = Color(0xFFE3E5EA);
  static const Color subtleFill = Color(0xFFF2F3F6);
  static const Color subtleFillStrong = Color(0xFFE8EAEF);

  // Ink
  static const Color ink = Color(0xFF0D0E11);
  static const Color inkSecondary = Color(0xFF4D5159);
  static const Color muted = Color(0xFF6E737C);
  static const Color mutedLight = Color(0xFF9CA1AA);
  static const Color barInactive = Color(0xFFDDE0E6);

  /// Monochrome accent: primary actions and selection are ink black.
  static const Color accent = ink;
  static const Color accentLight = Color(0xFF8A8F98);
  static const Color accentSoft = Color(0xFFEFF0F4);

  /// Chinese fund convention: red = up (gain), green = down (loss).
  static const Color up = Color(0xFFE5484D);
  static const Color upSoft = Color(0xFFFCECEC);
  static const Color down = Color(0xFF12B76A);
  static const Color downSoft = Color(0xFFE7F8F0);
}

abstract final class AppRadii {
  static const double card = 28;
  static const double control = 16;
  static const double pill = 999;
  static const double sheet = 32;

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

abstract final class AppShadows {
  /// Soft ambient shadow used by frosted cards.
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0D0B0D12), blurRadius: 18, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0A0B0D12), blurRadius: 6, offset: Offset(0, 2)),
  ];

  /// Slightly lifted shadow for floating navigation / call controls.
  static const List<BoxShadow> floating = [
    BoxShadow(color: Color(0x140B0D12), blurRadius: 32, offset: Offset(0, 14)),
    BoxShadow(color: Color(0x0A0B0D12), blurRadius: 6, offset: Offset(0, 2)),
  ];
}

abstract final class AppTypography {
  /// Cross-platform CJK fallback chain so Linux/Kylin, macOS, Windows and
  /// Android render Chinese text cleanly without tofu boxes.
  static const List<String> fontFamilyFallback = <String>[
    'Noto Sans CJK SC',
    'Noto Sans SC',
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

  static TextStyle heroValue({Color color = AppColors.ink}) => tabular(
    fontSize: 36,
    fontWeight: FontWeight.w800,
    color: color,
    height: 1.08,
    letterSpacing: -1.4,
  );

  static TextStyle kpiValue({Color color = AppColors.ink}) => tabular(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    color: color,
    height: 1.1,
    letterSpacing: -1.0,
  );

  static TextStyle sectionTitle({Color color = AppColors.ink}) => TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: color,
    height: 1.25,
    letterSpacing: -0.3,
    fontFamilyFallback: AppTypography.fontFamilyFallback,
  );

  static TextStyle pageTitle({Color color = AppColors.ink}) => TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: color,
    height: 1.15,
    letterSpacing: -0.6,
    fontFamilyFallback: AppTypography.fontFamilyFallback,
  );

  static TextStyle labelMuted({double fontSize = 12}) => TextStyle(
    fontSize: fontSize,
    fontWeight: FontWeight.w500,
    color: AppColors.muted,
    height: 1.35,
    fontFamilyFallback: AppTypography.fontFamilyFallback,
  );
}

abstract final class AppTheme {
  static ThemeData get lightTheme {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.ink,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.ink,
          onPrimary: Colors.white,
          primaryContainer: AppColors.subtleFill,
          onPrimaryContainer: AppColors.ink,
          secondary: AppColors.ink,
          onSecondary: Colors.white,
          surface: AppColors.surface,
          onSurface: AppColors.ink,
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: AppColors.surface,
          surfaceContainer: AppColors.subtleFill,
          surfaceContainerHigh: AppColors.subtleFill,
          surfaceContainerHighest: AppColors.subtleFill,
          surfaceTint: Colors.transparent,
          error: AppColors.up,
          onError: Colors.white,
          outline: AppColors.border,
          outlineVariant: AppColors.border,
        );

    const baseTextTheme = TextTheme(
      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
        letterSpacing: -0.6,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
        letterSpacing: -0.3,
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
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        color: AppColors.muted,
      ),
      labelLarge: TextStyle(
        fontSize: 13.5,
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
      splashFactory: InkSparkle.splashFactory,
      textTheme: baseTextTheme.apply(
        fontFamilyFallback: AppTypography.fontFamilyFallback,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.cardRadius,
          side: const BorderSide(color: AppColors.glassBorder, width: 1),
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: const TextStyle(color: AppColors.mutedLight, fontSize: 13.5),
        labelStyle: const TextStyle(color: AppColors.muted, fontSize: 13.5),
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
          borderSide: const BorderSide(color: AppColors.ink, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.ink,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.subtleFillStrong,
          disabledForegroundColor: AppColors.mutedLight,
          elevation: 0,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.pillRadius),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: Colors.white.withValues(alpha: 0.65),
          elevation: 0,
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          side: const BorderSide(color: AppColors.border, width: 1),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.pillRadius),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        headerBackgroundColor: AppColors.subtleFill,
        headerForegroundColor: AppColors.ink,
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          if (states.contains(WidgetState.disabled)) {
            return AppColors.mutedLight;
          }
          return AppColors.ink;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.ink;
          return Colors.transparent;
        }),
        todayBorder: const BorderSide(color: AppColors.ink, width: 1.2),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.7),
        selectedColor: AppColors.ink,
        side: const BorderSide(color: AppColors.border, width: 1),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.pillRadius),
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: const TextStyle(color: Colors.white, fontSize: 12),
        waitDuration: const Duration(milliseconds: 400),
      ),
    );
  }
}
