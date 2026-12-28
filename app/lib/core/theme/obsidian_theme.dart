import 'package:flutter/material.dart';

/// Obsidian Solar Design System Tokens.
/// Material 3 is used strictly underneath for routing, RTL plumbing, and a11y;
/// 100% of visual styling is overridden here.
class ObsidianColors {
  ObsidianColors._();

  static const Color canvasPrimary = Color(0xFF06080F);
  static const Color surfaceLevel1 = Color(0xFF0D1220);
  static const Color surfaceLevel2 = Color(0xFF141C30);
  static const Color glassFill = Color(0xAD12192B); // rgba(18, 25, 43, 0.68)
  static const Color dockGlassFill = Color(0xD90D1220); // rgba(13, 18, 32, 0.85)
  static const Color aiBubbleFill = Color(0xFF11182B);
  static const Color inputGlassFill = Color(0xFF0E1526);

  static const Color borderHighlightTopLeft = Color(0x29FFFFFF); // 16%
  static const Color borderHighlightBottomRight = Color(0x08FFFFFF); // 3%

  static const Color starrCyan = Color(0xFF00E5FF);
  static const Color starrCyanDeep = Color(0xFF0099FF);
  static const Color solarGold = Color(0xFFFFB800);
  static const Color solarOrange = Color(0xFFFF7A00);
  static const Color hyperPurple = Color(0xFF9D4EDD);
  static const Color hyperPink = Color(0xFFFF2A85);
  static const Color gemGreen = Color(0xFF22E58B);
  static const Color powerPointPink = Color(0xFFFF4FD8);
  static const Color blingCyan = Color(0xFF7CF5FF);
  static const Color dangerRed = Color(0xFFFF4757);

  static const Color textPrimary = Color(0xFFF4F7FF);
  static const Color textSecondary = Color(0xFF94A3C8);
  static const Color textMuted = Color(0xFF5C6B8E);

  static const Color shimmerBase = Color(0xFF141C30);
  static const Color shimmerHighlight = Color(0xFF233052);

  static const LinearGradient solarGoldGradient = LinearGradient(
    colors: [solarGold, solarOrange],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cyanActionGradient = LinearGradient(
    colors: [starrCyan, starrCyanDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient hyperGradient = LinearGradient(
    colors: [hyperPurple, hyperPink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient userBubbleGradient = LinearGradient(
    colors: [Color(0xFF0099FF), Color(0xFF0066CC)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static Color rarityColor(String rarityName) {
    switch (rarityName.toLowerCase().trim()) {
      case 'starting':
      case 'common':
        return const Color(0xFFB9E9FF);
      case 'rare':
        return const Color(0xFF68FD58);
      case 'super rare':
        return const Color(0xFF5AB3FF);
      case 'epic':
        return const Color(0xFFD850FF);
      case 'mythic':
        return const Color(0xFFFE5E72);
      case 'legendary':
        return const Color(0xFFFFF11E);
      case 'ultra legendary':
      case 'hyper':
        return const Color(0xFFFF2A85);
      default:
        return starrCyan;
    }
  }
}

class ObsidianRadii {
  ObsidianRadii._();

  static const double majorCard = 24;
  static const double card = 18;
  static const double trophyCard = 20;
  static const double control = 16;
  static const double chip = 12;
  static const double dock = 26;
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
        fontSize: 30,
        height: 36 / 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: color,
      );

  static TextStyle titleLarge(Locale locale, {Color color = ObsidianColors.textPrimary}) =>
      TextStyle(
        fontFamily: fontForLocale(locale),
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w800,
        color: color,
      );

  static TextStyle titleMedium(Locale locale, {Color color = ObsidianColors.textPrimary}) =>
      TextStyle(
        fontFamily: fontForLocale(locale),
        fontSize: 17,
        height: 24 / 17,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle bodyMedium(Locale locale, {Color color = ObsidianColors.textPrimary}) =>
      TextStyle(
        fontFamily: fontForLocale(locale),
        fontSize: 14,
        height: 22 / 14,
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
        fontSize: 10,
        height: 12 / 10,
        fontWeight: FontWeight.w800,
        color: color,
      );

  /// Fixed-width tabular figures for live counters, trophies, timers, and tags.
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
      primary: ObsidianColors.starrCyan,
      secondary: ObsidianColors.solarGold,
      surface: ObsidianColors.surfaceLevel1,
      error: ObsidianColors.dangerRed,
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
