import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/cosmetics_store.dart';
import 'persian_pdf_shaper.dart';

class ExportRenderer {
  ExportRenderer._();

  // Crisp inline vector SVG icons embedded directly in PDFs (zero missing font glyphs or emojis).
  static const String _svgLogo = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="2" y="2" width="20" height="20" rx="6" stroke="#EAB949" stroke-width="1.8"/>
  <path d="M12 5.5L14.2 9.8L18.8 10.6L15.4 13.8L16.3 18.5L12 16.2L7.7 18.5L8.6 13.8L5.2 10.6L9.8 9.8L12 5.5Z" fill="#EAB949"/>
</svg>
''';

  static const String _svgTrophy = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M7 4H17V9C17 11.8 14.8 14 12 14C9.2 14 7 11.8 7 9V4Z" stroke="#EAB949" stroke-width="1.8" fill="#EAB949" fill-opacity="0.18"/>
  <path d="M7 6H4V8C4 9.7 5.3 11 7 11M17 6H20V8C20 9.7 18.7 11 17 11" stroke="#EAB949" stroke-width="1.8" stroke-linecap="round"/>
  <path d="M12 14V18M8 20H16" stroke="#EAB949" stroke-width="1.8" stroke-linecap="round"/>
</svg>
''';

  static const String _svgPeak = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M3 18L9.5 8L14 14L17 10L21 18H3Z" stroke="#2DD4BF" stroke-width="1.8" stroke-linejoin="round" fill="#2DD4BF" fill-opacity="0.16"/>
</svg>
''';

  static const String _svgSwords = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M5 19L19 5M14 5H19V10M19 19L5 5M5 10V5H10" stroke="#10B981" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  static const String _svgClub = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 3L5 6V11.5C5 16.2 8 20.1 12 21.5C16 20.1 19 16.2 19 11.5V6L12 3Z" stroke="#60A5FA" stroke-width="1.8" fill="#3B82F6" fill-opacity="0.18"/>
</svg>
''';

  static const String _svgPrestige = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <polygon points="12,3 20,8 20,16 12,21 4,16 4,8" stroke="#EAB949" stroke-width="1.8" fill="#EAB949" fill-opacity="0.16"/>
  <circle cx="12" cy="12" r="3" fill="#EAB949"/>
</svg>
''';

  static const String _svgRecords = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="4" y="3" width="16" height="18" rx="3" stroke="#60A5FA" stroke-width="1.8" fill="#3B82F6" fill-opacity="0.14"/>
  <path d="M8 8H16M8 12H16M8 16H12" stroke="#60A5FA" stroke-width="1.7" stroke-linecap="round"/>
</svg>
''';

  static const String _svgRank = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 3L19 10L12 21L5 10L12 3Z" stroke="#2DD4BF" stroke-width="1.8" fill="#2DD4BF" fill-opacity="0.16"/>
</svg>
''';

  static Future<Uint8List?> captureBoundaryPng(
    GlobalKey key, {
    double pixelRatio = 3.0,
  }) async {
    final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  static Future<bool> savePngToGallery(Uint8List bytes) async {
    await Gal.putImageBytes(bytes, album: 'StarrIQ');
    return true;
  }

  static Future<void> shareBytes({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
    String text = 'StarrIQ Report',
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType)],
        text: text,
      ),
    );
  }

  /// Generates a high-craft Persian/English PDF report (v1.4.0) embedding:
  /// - Vazirmatn TTF with explicit contextual shaping & BiDi ordering
  /// - Bundled official Jan-2026 Fame PNG emblem
  /// - Selectable clean matte theme palette (`obsidian_gold`, `royal_sapphire`, `porcelain_light`)
  /// - Split Records & Prestige cards + isolated Club banner text
  static Future<Uint8List> buildReportPdf({
    required PlayerProfileModel player,
    required ClubDetailsModel? club,
    required CosmeticsVaultModel cosmetics,
    required ExportPreferencesModel prefs,
    required PrestigeSummaryModel prestige,
    required bool isRtl,
    RecordsVaultModel records = RecordsVaultModel.empty,
    String? themeId,
  }) async {
    final fontData = await rootBundle.load('assets/fonts/Vazirmatn-Variable.ttf');
    final ttf = pw.Font.ttf(fontData);
    pw.MemoryImage? fameImage;
    if (prefs.showFame && player.fameTier.isNotEmpty) {
      try {
        final assetPath = AssetRegistry.fameAsset(player.fameTier);
        final rawImg = await rootBundle.load(assetPath);
        fameImage = pw.MemoryImage(rawImg.buffer.asUint8List());
      } catch (_) {
        fameImage = null;
      }
    }

    final activeTheme = themeId ?? prefs.themeId;
    final isLight = activeTheme == 'porcelain_light';
    final isSapphire = activeTheme == 'royal_sapphire';

    final bg = isLight
        ? PdfColor.fromHex('#F3F5F9')
        : (isSapphire ? PdfColor.fromHex('#070E1A') : PdfColor.fromHex('#070A10'));
    final card = isLight
        ? PdfColor.fromHex('#FFFFFF')
        : (isSapphire ? PdfColor.fromHex('#0E192D') : PdfColor.fromHex('#101622'));
    final border = isLight
        ? PdfColor.fromHex('#D1DAE8')
        : (isSapphire ? PdfColor.fromHex('#25416E') : PdfColor.fromHex('#2B3850'));
    final gold = isLight
        ? PdfColor.fromHex('#B48108')
        : (isSapphire ? PdfColor.fromHex('#60A5FA') : PdfColor.fromHex('#EAB949'));
    final teal = isLight ? PdfColor.fromHex('#0D9488') : PdfColor.fromHex('#2DD4BF');
    final sapphire = isLight ? PdfColor.fromHex('#2563EB') : PdfColor.fromHex('#60A5FA');
    final emerald = isLight ? PdfColor.fromHex('#059669') : PdfColor.fromHex('#10B981');
    final crimson = isLight ? PdfColor.fromHex('#E11D48') : PdfColor.fromHex('#F43F5E');
    final white = isLight ? PdfColor.fromHex('#0F172A') : PdfColor.fromHex('#F8FAFC');
    final muted = isLight ? PdfColor.fromHex('#475569') : PdfColor.fromHex('#9AA8C0');

    final doc = pw.Document();

    String fmt(int n) => StarrFormatters.formatInt(n, isFa: isRtl);

    // Pre-shape every string visually so package:pdf renders strictly LTR without double-reversing.
    String t(String input, {bool? rtl}) =>
        PersianPdfShaper.toPdfVisual(input, forceRtl: rtl ?? isRtl);

    pw.Text pdfText(
      String raw, {
      required double fontSize,
      required PdfColor color,
      bool? rtl,
      pw.TextAlign? textAlign,
    }) {
      return pw.Text(
        t(raw, rtl: rtl),
        textDirection: pw.TextDirection.ltr,
        textAlign: textAlign ?? ((rtl ?? isRtl) ? pw.TextAlign.right : pw.TextAlign.left),
        style: pw.TextStyle(font: ttf, fontSize: fontSize, color: color),
      );
    }

    pw.Widget statBox({
      required String label,
      required String value,
      required PdfColor accent,
      String? svgIcon,
      pw.ImageProvider? rasterIcon,
      bool valueForceLtr = true,
    }) {
      final iconWidget = rasterIcon != null
          ? pw.Image(rasterIcon, width: 15, height: 15)
          : (svgIcon != null ? pw.SvgImage(svg: svgIcon, width: 13, height: 13) : null);

      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(11),
          decoration: pw.BoxDecoration(
            color: card,
            borderRadius: pw.BorderRadius.circular(11),
            border: pw.Border.all(color: border, width: 0.9),
          ),
          child: pw.Column(
            crossAxisAlignment:
                isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment:
                    isRtl ? pw.MainAxisAlignment.end : pw.MainAxisAlignment.start,
                children: [
                  if (!isRtl && iconWidget != null) ...[
                    iconWidget,
                    pw.SizedBox(width: 5),
                  ],
                  pdfText(label, fontSize: 9.2, color: muted),
                  if (isRtl && iconWidget != null) ...[
                    pw.SizedBox(width: 5),
                    iconWidget,
                  ],
                ],
              ),
              pw.SizedBox(height: 5),
              pdfText(
                value,
                fontSize: 12.5,
                color: accent,
                rtl: valueForceLtr ? false : isRtl,
              ),
            ],
          ),
        ),
      );
    }

    final headerBrand = pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.SvgImage(svg: _svgLogo, width: 30, height: 30),
        pw.SizedBox(width: 9),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pdfText('StarrIQ', fontSize: 17, color: gold, rtl: false, textAlign: pw.TextAlign.left),
            pdfText(
              isRtl ? 'استودیو گزارش تاکتیکی' : 'Tactical Account Studio',
              fontSize: 9,
              color: muted,
            ),
          ],
        ),
      ],
    );

    final playerBlock = pw.Column(
      crossAxisAlignment:
          isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
      children: [
        pdfText(player.name, fontSize: 22, color: white, rtl: PersianPdfShaper.containsPersian(player.name)),
        pw.SizedBox(height: 2),
        pdfText(player.tag, fontSize: 11, color: muted, rtl: false),
        if (prefs.showCreationYear && cosmetics.accountCreationYear != null) ...[
          pw.SizedBox(height: 3),
          pdfText(
            isRtl
                ? 'شروع اکانت: ${StarrFormatters.toLocalizedDigits('${cosmetics.accountCreationYear}', isFa: true)}'
                : 'Since ${cosmetics.accountCreationYear}',
            fontSize: 9.5,
            color: gold,
          ),
        ],
      ],
    );

    final clubName = club?.name ?? player.club?.name ?? '';
    final clubBannerLabel = club != null
        ? '$clubName  •  ${club.memberCount}/30'
        : clubName;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: ttf, bold: ttf),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Container(
          width: double.infinity,
          height: double.infinity,
          color: bg,
          padding: const pw.EdgeInsets.all(28),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Accent top rail
              pw.Container(
                height: 3.5,
                decoration: pw.BoxDecoration(
                  color: gold,
                  borderRadius: pw.BorderRadius.circular(2),
                ),
              ),
              pw.SizedBox(height: 16),

              // Header
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: isRtl
                    ? [headerBrand, playerBlock]
                    : [playerBlock, headerBrand],
              ),
              pw.SizedBox(height: 14),
              pw.Divider(color: border, thickness: 1),
              pw.SizedBox(height: 14),

              if (prefs.showTrophyStats)
                pw.Row(
                  children: isRtl
                      ? [
                          statBox(
                            label: 'برد ۳v۳',
                            value: fmt(player.threeVsThreeVictories),
                            accent: emerald,
                            svgIcon: _svgSwords,
                            valueForceLtr: false,
                          ),
                          pw.SizedBox(width: 8),
                          statBox(
                            label: 'بیشترین کاپ',
                            value: fmt(player.highestTrophies),
                            accent: teal,
                            svgIcon: _svgPeak,
                            valueForceLtr: false,
                          ),
                          pw.SizedBox(width: 8),
                          statBox(
                            label: 'کاپ فعلی',
                            value: fmt(player.trophies),
                            accent: gold,
                            svgIcon: _svgTrophy,
                            valueForceLtr: false,
                          ),
                        ]
                      : [
                          statBox(
                            label: 'Trophies',
                            value: fmt(player.trophies),
                            accent: gold,
                            svgIcon: _svgTrophy,
                          ),
                          pw.SizedBox(width: 8),
                          statBox(
                            label: 'Peak',
                            value: fmt(player.highestTrophies),
                            accent: teal,
                            svgIcon: _svgPeak,
                          ),
                          pw.SizedBox(width: 8),
                          statBox(
                            label: '3v3 Wins',
                            value: fmt(player.threeVsThreeVictories),
                            accent: emerald,
                            svgIcon: _svgSwords,
                          ),
                        ],
                ),

              // Club, Fame & Ranked Row (with isolated Club name • memberCount/30!)
              if (prefs.showClub || prefs.showFame || prefs.showRanked) ...[
                pw.SizedBox(height: 12),
                pw.Row(
                  children: [
                    if (prefs.showClub && clubName.isNotEmpty)
                      statBox(
                        label: isRtl ? 'کلاب' : 'Club',
                        value: clubBannerLabel,
                        accent: sapphire,
                        svgIcon: _svgClub,
                        valueForceLtr: !PersianPdfShaper.containsPersian(clubName),
                      ),
                    if (prefs.showClub &&
                        clubName.isNotEmpty &&
                        ((prefs.showFame && player.fameTier.isNotEmpty) ||
                            (prefs.showRanked && player.rankedCurrentTier.isNotEmpty)))
                      pw.SizedBox(width: 8),
                    if (prefs.showFame && player.fameTier.isNotEmpty)
                      statBox(
                        label: isRtl ? 'فیم' : 'Fame',
                        value: '${player.fameTier} (${StarrFormatters.formatInt(player.famePoints, isFa: false)})',
                        accent: gold,
                        rasterIcon: fameImage,
                        svgIcon: fameImage == null ? _svgPrestige : null,
                      ),
                    if (prefs.showRanked && player.rankedCurrentTier.isNotEmpty) ...[
                      if (prefs.showFame && player.fameTier.isNotEmpty) pw.SizedBox(width: 8),
                      statBox(
                        label: isRtl ? 'رنکد' : 'Ranked',
                        value: '${player.rankedCurrentTier} (${player.rankedCurrentElo})',
                        accent: teal,
                        svgIcon: _svgRank,
                      ),
                    ],
                  ],
                ),
              ],

              // Separate Records Section
              if (prefs.showRecords) ...[
                pw.SizedBox(height: 12),
                pw.Row(
                  children: [
                    statBox(
                      label: isRtl ? 'رکوردها (بتل‌کارت)' : 'Records (Battle Card)',
                      value: isRtl
                          ? 'سطح ${StarrFormatters.toLocalizedDigits('${records.level}', isFa: true)}  •  ${StarrFormatters.formatInt(records.points, isFa: true)} امتیاز'
                          : 'Level ${records.level}  •  ${StarrFormatters.formatInt(records.points, isFa: false)} pts',
                      accent: sapphire,
                      svgIcon: _svgRecords,
                      valueForceLtr: !isRtl,
                    ),
                    pw.SizedBox(width: 8),
                    statBox(
                      label: isRtl ? 'بهترین استریک برد' : 'Max Win Streak',
                      value: fmt(player.maxWinStreak),
                      accent: emerald,
                      svgIcon: _svgSwords,
                      valueForceLtr: !isRtl,
                    ),
                  ],
                ),
              ],

              // Separate Prestige Section
              if (prefs.showPrestige) ...[
                pw.SizedBox(height: 12),
                pw.Row(
                  children: [
                    statBox(
                      label: isRtl ? 'مجموع پرستیژ' : 'Prestige Total',
                      value: fmt(prestige.totalPrestigeCount),
                      accent: gold,
                      svgIcon: _svgPrestige,
                      valueForceLtr: !isRtl,
                    ),
                    pw.SizedBox(width: 8),
                    statBox(
                      label: isRtl ? 'پرستیژ ۱' : 'P1',
                      value: fmt(prestige.tier1Count),
                      accent: sapphire,
                      valueForceLtr: !isRtl,
                    ),
                    pw.SizedBox(width: 8),
                    statBox(
                      label: isRtl ? 'پرستیژ ۲' : 'P2',
                      value: fmt(prestige.tier2Count),
                      accent: crimson,
                      valueForceLtr: !isRtl,
                    ),
                    pw.SizedBox(width: 8),
                    statBox(
                      label: isRtl ? 'پرستیژ ۳+' : 'P3+',
                      value: fmt(prestige.tier3PlusCount),
                      accent: gold,
                      valueForceLtr: !isRtl,
                    ),
                  ],
                ),
              ],

              if (prefs.showSkins) ...[
                pw.SizedBox(height: 12),
                pw.Row(
                  children: [
                    statBox(
                      label: isRtl ? 'اسکین‌های ثبت‌شده کاربر' : 'Skins Vault (User-Synced)',
                      value: isRtl
                          ? '${fmt(cosmetics.totalSkins)} اسکین'
                          : '${cosmetics.totalSkins} Skins',
                      accent: gold,
                      valueForceLtr: !isRtl,
                    ),
                  ],
                ),
              ],

              if (prefs.showCosmetics) ...[
                pw.SizedBox(height: 10),
                pw.Row(
                  children: [
                    statBox(
                      label: isRtl ? 'کازمتیک‌های ثبت‌شده کاربر' : 'Cosmetics (User-Synced)',
                      value: isRtl
                          ? 'پین: ${fmt(cosmetics.pins)} | اسپری: ${fmt(cosmetics.sprays)} | آیکون: ${fmt(cosmetics.profileIcons)}'
                          : 'Pins: ${cosmetics.pins} | Sprays: ${cosmetics.sprays} | Icons: ${cosmetics.profileIcons}',
                      accent: white,
                      valueForceLtr: !isRtl,
                    ),
                  ],
                ),
              ],

              pw.Spacer(),
              pw.Divider(color: border, thickness: 0.7),
              pw.SizedBox(height: 8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pdfText(
                    isRtl
                        ? 'براولرها: ${StarrFormatters.toLocalizedDigits('${player.ownedBrawlersCount}/${player.totalBrawlersInGame > 0 ? player.totalBrawlersInGame : player.brawlers.length}', isFa: true)} | مکس ${StarrFormatters.formatPowerLabel(11, isFa: true)}: ${fmt(player.power11Count)}'
                        : 'Brawlers: ${player.ownedBrawlersCount}/${player.totalBrawlersInGame > 0 ? player.totalBrawlersInGame : player.brawlers.length} | P11: ${player.power11Count}',
                    fontSize: 9,
                    color: gold,
                  ),
                  pdfText(
                    isRtl
                        ? 'تولید محلی توسط StarrIQ Tactical Core | نسخه 1.4.0'
                        : 'Generated locally by StarrIQ Tactical Core | v1.4.0',
                    fontSize: 9,
                    color: muted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return doc.save();
  }
}
