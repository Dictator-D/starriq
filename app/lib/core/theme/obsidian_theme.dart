import 'package:flutter/material.dart';

/// Composite Luxury Tactical Design System (v1.3.0):
/// "Obsidian, Sapphire & Champagne Gold" (Dark Default) + "Porcelain Tactical" (Light).
class ObsidianColors {
  ObsidianColors._();

  // Dark Tactical Theme Layers (4 Distinct Elevation Surfaces)
  static const Color canvasDeep = Color(0xFF070A10);
  static const Color canvasPrimary = canvasDeep;
  static const Color surfacePrimary = Color(0xFF101622);
  static const Color surfaceLevel1 = surfacePrimary;
  static const Color surfaceElevated = Color(0xFF161F30);
  static const Color surfaceLevel2 = surfaceElevated;
  static const Color surfaceInset = Color(0xFF0B1019);

  // Hairline Borders
  static const Color borderTop = Color(0xFF2B3850);
  static const Color borderBottom = Color(0xFF182132);
  static const Color borderElevated = Color(0xFF32415C);
  static const Color borderInset = Color(0xFF1E293D);
  static const Color borderSubtle = Color(0xFF222E43);
  static const Color borderHighlight = borderElevated;

  // Composite Multi-Accent Semantic Palette
  static const Color champagneGold = Color(0xFFEAB949);
  static const Color champagneHighlight = Color(0xFFF7D77E);
  static const Color champagneDeep = Color(0xFFB88824);

  static const Color tacticalTeal = Color(0xFF2DD4BF);
  static const Color tacticalTealSoft = Color(0xFF5EEAD4);
  static const Color tacticalTealDeep = Color(0xFF0F766E);

  static const Color royalSapphire = Color(0xFF3B82F6);
  static const Color royalSapphireSoft = Color(0xFF60A5FA);
  static const Color royalSapphireDeep = Color(0xFF1D4ED8);

  static const Color emeraldMint = Color(0xFF10B981);
  static const Color emeraldSoft = Color(0xFF34D399);
  static const Color emeraldDeep = Color(0xFF047857);

  static const Color solarAmber = Color(0xFFF59E0B);
  static const Color solarAmberSoft = Color(0xFFFBBF24);
  static const Color solarAmberDeep = Color(0xFFB45309);

  static const Color imperialCrimson = Color(0xFFF43F5E);
  static const Color crimsonSoft = Color(0xFFFB7185);
  static const Color crimsonDeep = Color(0xFFBE123C);

  // Strictly scoped semantic badge ONLY (Hypercharge, Mythic, Starr Force Fame)
  static const Color starrViolet = Color(0xFFA855F7);
  static const Color starrVioletSoft = Color(0xFFC084FC);

  // Compatibility aliases mapped to the v1.3.0 composite palette
  static const Color matteGold = champagneGold;
  static const Color matteCyan = tacticalTeal;
  static const Color matteGreen = emeraldMint;
  static const Color softRed = imperialCrimson;
  static const Color solarGold = champagneGold;
  static const Color solarOrange = solarAmberDeep;
  static const Color starrCyan = tacticalTeal;
  static const Color starrCyanDeep = tacticalTealDeep;
  static const Color gemGreen = emeraldMint;
  static const Color dangerRed = imperialCrimson;
  static const Color hyperPurple = starrViolet;
  static const Color hyperPink = starrVioletSoft;
  static const Color powerPointPink = starrVioletSoft;
  static const Color blingCyan = tacticalTealSoft;
  static const Color glassFill = surfacePrimary;
  static const Color dockGlassFill = Color(0xF5161F30);
  static const Color aiBubbleFill = surfacePrimary;
  static const Color inputGlassFill = surfaceInset;
  static const Color borderHighlightTopLeft = borderTop;
  static const Color borderHighlightBottomRight = borderBottom;

  // Dark Typography Ink Scale
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF9AA8C0);
  static const Color textMuted = Color(0xFF64748B);
  static const Color inkOnGold = Color(0xFF0B0E14);

  // Light "Porcelain Tactical" Tokens
  static const Color lightCanvasDeep = Color(0xFFF3F5F9);
  static const Color lightSurfacePrimary = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF8FAFD);
  static const Color lightSurfaceInset = Color(0xFFEAEFF7);
  static const Color lightBorder = Color(0xFFDCE3EE);
  static const Color lightInkPrimary = Color(0xFF0F172A);
  static const Color lightInkSecondary = Color(0xFF475569);
  static const Color lightGold = Color(0xFFB8860B);
  static const Color lightTeal = Color(0xFF0D9488);
  static const Color lightSapphire = Color(0xFF2563EB);
  static const Color lightEmerald = Color(0xFF059669);
  static const Color lightCrimson = Color(0xFFE11D48);
  static const Color lightAmber = Color(0xFFD97706);
  static const Color lightViolet = Color(0xFF7C3AED);

  // Shimmer
  static const Color shimmerBase = Color(0xFF101622);
  static const Color shimmerHighlight = Color(0xFF1D283D);

  static const LinearGradient solarGoldGradient = LinearGradient(
    colors: [champagneHighlight, champagneGold, champagneDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cyanActionGradient = LinearGradient(
    colors: [tacticalTealSoft, tacticalTeal],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient hyperGradient = LinearGradient(
    colors: [starrVioletSoft, starrViolet],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardBorderGradient = LinearGradient(
    colors: [borderTop, borderBottom],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// True in-game Brawl Stars rarity colors harmonized with the composite system.
  static Color rarityColor(String rarityName) {
    switch (rarityName.toLowerCase().trim()) {
      case 'starting':
      case 'common':
        return const Color(0xFF93C5FD);
      case 'rare':
        return emeraldMint;
      case 'super rare':
        return royalSapphireSoft;
      case 'epic':
        return starrVioletSoft;
      case 'mythic':
        return crimsonSoft;
      case 'legendary':
        return champagneHighlight;
      case 'ultra':
      case 'ultra legendary':
      case 'hyper':
        return imperialCrimson;
      default:
        return champagneGold;
    }
  }
}

class ObsidianRadii {
  ObsidianRadii._();

  static const double majorCard = 24;
  static const double card = 20;
  static const double trophyCard = 20;
  static const double control = 14;
  static const double chip = 10;
  static const double dock = 999;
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
        height: 13.5 / 10.5,
        fontWeight: FontWeight.w700,
        color: color,
      );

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

ThemeData buildObsidianTheme(Locale locale, {bool isLight = false}) {
  final fontFamily = ObsidianTypography.fontForLocale(locale);
  if (isLight) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: ObsidianColors.lightCanvasDeep,
      fontFamily: fontFamily,
      colorScheme: const ColorScheme.light(
        primary: ObsidianColors.lightGold,
        secondary: ObsidianColors.lightTeal,
        tertiary: ObsidianColors.lightSapphire,
        surface: ObsidianColors.lightSurfacePrimary,
        error: ObsidianColors.lightCrimson,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: ObsidianColors.lightInkPrimary,
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      textTheme: TextTheme(
        displayLarge: ObsidianTypography.displayHero(locale, color: ObsidianColors.lightInkPrimary),
        titleLarge: ObsidianTypography.titleLarge(locale, color: ObsidianColors.lightInkPrimary),
        titleMedium: ObsidianTypography.titleMedium(locale, color: ObsidianColors.lightInkPrimary),
        bodyMedium: ObsidianTypography.bodyMedium(locale, color: ObsidianColors.lightInkPrimary),
        labelSmall: ObsidianTypography.labelSmall(locale, color: ObsidianColors.lightInkSecondary),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        modalBackgroundColor: Colors.transparent,
      ),
    );
  }

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: ObsidianColors.canvasDeep,
    fontFamily: fontFamily,
    colorScheme: const ColorScheme.dark(
      primary: ObsidianColors.champagneGold,
      secondary: ObsidianColors.tacticalTeal,
      tertiary: ObsidianColors.royalSapphire,
      surface: ObsidianColors.surfacePrimary,
      error: ObsidianColors.imperialCrimson,
      onPrimary: ObsidianColors.inkOnGold,
      onSecondary: ObsidianColors.inkOnGold,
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
