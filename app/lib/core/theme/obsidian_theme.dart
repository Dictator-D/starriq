import 'package:flutter/material.dart';

/// Obsidian & Matte Gold Design System (v1.1.0).
/// Matte, refined esports surface hierarchy with crisp 1px borders and zero neon clutter.
class ObsidianColors {
  ObsidianColors._();

  // Core matte surfaces
  static const Color canvasPrimary = Color(0xFF0B0E14); // Scaffold Background
  static const Color surfaceLevel1 = Color(0xFF141923); // Card Surface
  static const Color surfaceLevel2 = Color(0xFF1B2230); // Elevated Inner Surface / Inputs
  static const Color borderSubtle = Color(0xFF232A38); // Crisp 1px solid border
  static const Color borderHighlight = Color(0xFF2E3749);

  // Kept as aliases for compatibility with motion/primitives
  static const Color glassFill = surfaceLevel1;
  static const Color dockGlassFill = Color(0xF5141923);
  static const Color aiBubbleFill = surfaceLevel1;
  static const Color inputGlassFill = surfaceLevel2;
  static const Color borderHighlightTopLeft = borderSubtle;
  static const Color borderHighlightBottomRight = borderSubtle;

  // Refined matte accents
  static const Color matteGold = Color(0xFFF5B942); // Primary Accent
  static const Color matteCyan = Color(0xFF38BDF8); // Secondary Accent (CTAs & live badges)
  static const Color matteGreen = Color(0xFF22C55E); // Wins / live connected
  static const Color softRed = Color(0xFFEF4444); // Losses / errors

  // Compatibility aliases mapped strictly to the matte palette
  static const Color solarGold = matteGold;
  static const Color solarOrange = Color(0xFFD99B26);
  static const Color starrCyan = matteCyan;
  static const Color starrCyanDeep = Color(0xFF0EA5E9);
  static const Color gemGreen = matteGreen;
  static const Color dangerRed = softRed;
  static const Color hyperPurple = matteGold;
  static const Color hyperPink = matteGold;
  static const Color powerPointPink = Color(0xFFE879F9);
  static const Color blingCyan = matteCyan;

  // Typography
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // Shimmer
  static const Color shimmerBase = Color(0xFF141923);
  static const Color shimmerHighlight = Color(0xFF1F2737);

  // Subtle flat/matte gradients (no rainbow neon)
  static const LinearGradient solarGoldGradient = LinearGradient(
    colors: [Color(0xFFF5B942), Color(0xFFE2A733)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cyanActionGradient = LinearGradient(
    colors: [Color(0xFF38BDF8), Color(0xFF23A8E8)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient hyperGradient = solarGoldGradient;

  static const LinearGradient userBubbleGradient = LinearGradient(
    colors: [Color(0xFF1D4E78), Color(0xFF173D5E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// True in-game Brawl Stars rarity colors (slightly softened for dark matte harmony).
  static Color rarityColor(String rarityName) {
    switch (rarityName.toLowerCase().trim()) {
      case 'starting':
      case 'common':
        return const Color(0xFF93C5FD);
      case 'rare':
        return const Color(0xFF4ADE80);
      case 'super rare':
        return const Color(0xFF38BDF8);
      case 'epic':
        return const Color(0xFFC084FC);
      case 'mythic':
        return const Color(0xFFFB7185);
      case 'legendary':
        return const Color(0xFFFACC15);
      case 'ultra legendary':
      case 'hyper':
        return const Color(0xFFF43F5E);
      default:
        return matteGold;
    }
  }
}

class ObsidianRadii {
  ObsidianRadii._();

  static const double majorCard = 20;
  static const double card = 16;
  static const double trophyCard = 18;
  static const double control = 14;
  static const double chip = 10;
  static const double dock = 22;
  static const double pill = 999;
}

class ObsidianSpacing {
  ObsidianSpacing._();

  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
}

class ObsidianTypography {
  ObsidianTypography._();

  static String fontForLocale(Locale locale) =>
      locale.languageCode == 'fa' ? 'Vazirmatn' : 'PlusJakartaSans';

  static TextStyle displayHero(Locale locale, {Color color = ObsidianColors.textPrimary}) =>
      TextStyle(
        fontFamily: fontForLocale(locale),
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: color,
      );

  static TextStyle titleLarge(Locale locale, {Color color = ObsidianColors.textPrimary}) =>
      TextStyle(
        fontFamily: fontForLocale(locale),
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w800,
        color: color,
      );

  static TextStyle titleMedium(Locale locale, {Color color = ObsidianColors.textPrimary}) =>
      TextStyle(
        fontFamily: fontForLocale(locale),
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle bodyMedium(Locale locale, {Color color = ObsidianColors.textPrimary}) =>
      TextStyle(
        fontFamily: fontForLocale(locale),
        fontSize: 13.5,
        height: 21 / 13.5,
        fontWeight: FontWeight.w500,
        color: color,
      );

  static TextStyle labelSmall(Locale locale, {Color color = ObsidianColors.textSecondary}) =>
      TextStyle(
        fontFamily: fontForLocale(locale),
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle microBadge(Locale locale, {Color color = ObsidianColors.textPrimary}) =>
      TextStyle(
        fontFamily: fontForLocale(locale),
        fontSize: 10.5,
        height: 13 / 10.5,
        fontWeight: FontWeight.w700,
        color: color,
      );

  /// Fixed-width tabular figures for counters, trophies, timers, and tags.
  static TextStyle mono({
    required double fontSize,
    double? lineHeight,
    FontWeight fontWeight = FontWeight.w700,
    Color color = ObsidianColors.textPrimary,
    double letterSpacing = 0,
  }) =>
      TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: fontSize,
        height: lineHeight != null ? lineHeight / fontSize : 1.15,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

ThemeData buildObsidianTheme(Locale locale) {
  final fontFamily = ObsidianTypography.fontForLocale(locale);
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: ObsidianColors.canvasPrimary,
    fontFamily: fontFamily,
    colorScheme: const ColorScheme.dark(
      primary: ObsidianColors.matteGold,
      secondary: ObsidianColors.matteCyan,
      surface: ObsidianColors.surfaceLevel1,
      error: ObsidianColors.softRed,
      onPrimary: ObsidianColors.canvasPrimary,
      onSecondary: ObsidianColors.canvasPrimary,
      onSurface: ObsidianColors.textPrimary,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: TextTheme(
      displayLarge: ObsidianTypography.displayHero(locale),
      titleLarge: ObsidianTypography.titleLarge(locale),
      titleMedium: ObsidianTypography.titleMedium(locale),
      bodyMedium: ObsidianTypography.bodyMedium(locale),
      labelSmall: ObsidianTypography.labelSmall(locale),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      modalBackgroundColor: Colors.transparent,
    ),
  );
}
