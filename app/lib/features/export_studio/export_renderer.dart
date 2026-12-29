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
import '../../data/models/starriq_models.dart';
import '../../data/repositories/cosmetics_store.dart';

class ExportRenderer {
  ExportRenderer._();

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

  /// Generates a clean PDF report embedding the bundled Vazirmatn font for crisp Persian/English text.
  static Future<Uint8List> buildReportPdf({
    required PlayerProfileModel player,
    required ClubDetailsModel? club,
    required CosmeticsVaultModel cosmetics,
    required ExportPreferencesModel prefs,
    required PrestigeSummaryModel prestige,
    required bool isRtl,
  }) async {
    final fontData = await rootBundle.load('assets/fonts/Vazirmatn-Variable.ttf');
    final ttf = pw.Font.ttf(fontData);
    final doc = pw.Document();

    final gold = PdfColor.fromHex('#EAB949');
    final bg = PdfColor.fromHex('#070A10');
    final card = PdfColor.fromHex('#101622');
    final border = PdfColor.fromHex('#2B3850');
    final white = PdfColor.fromHex('#F8FAFC');
    final muted = PdfColor.fromHex('#9AA8C0');

    String fmt(int n) => n.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );

    pw.Widget statBox(String label, String value) => pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: card,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: border),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(label, style: pw.TextStyle(font: ttf, fontSize: 9, color: muted)),
                pw.SizedBox(height: 4),
                pw.Text(value, style: pw.TextStyle(font: ttf, fontSize: 13, color: gold)),
              ],
            ),
          ),
        );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: ttf, bold: ttf),
        build: (_) => pw.Container(
          color: bg,
          padding: const pw.EdgeInsets.all(28),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(player.name, style: pw.TextStyle(font: ttf, fontSize: 22, color: white)),
                      pw.Text(player.tag, style: pw.TextStyle(font: ttf, fontSize: 11, color: muted)),
                      if (prefs.showCreationYear && cosmetics.accountCreationYear != null)
                        pw.Text(
                          'Since ${cosmetics.accountCreationYear}',
                          style: pw.TextStyle(font: ttf, fontSize: 10, color: gold),
                        ),
                    ],
                  ),
                  pw.Text('StarrIQ', style: pw.TextStyle(font: ttf, fontSize: 16, color: gold)),
                ],
              ),
              pw.SizedBox(height: 18),
              if (prefs.showTrophyStats)
                pw.Row(
                  children: [
                    statBox('Trophies', fmt(player.trophies)),
                    pw.SizedBox(width: 8),
                    statBox('Peak', fmt(player.highestTrophies)),
                    pw.SizedBox(width: 8),
                    statBox('3v3 Wins', fmt(player.threeVsThreeVictories)),
                  ],
                ),
              pw.SizedBox(height: 12),
              pw.Row(
                children: [
                  if (prefs.showClub && (club != null || player.club != null))
                    statBox('Club', club?.name ?? player.club?.name ?? '-'),
                  if (prefs.showClub && (prefs.showFame || prefs.showRanked)) pw.SizedBox(width: 8),
                  if (prefs.showFame && player.fameTier.isNotEmpty)
                    statBox('Fame', '${player.fameTier} (${fmt(player.famePoints)})'),
                  if (prefs.showRanked && player.rankedCurrentTier.isNotEmpty) ...[
                    pw.SizedBox(width: 8),
                    statBox('Ranked', '${player.rankedCurrentTier} (${player.rankedCurrentElo})'),
                  ],
                ],
              ),
              if (prefs.showPrestige) ...[
                pw.SizedBox(height: 12),
                pw.Row(
                  children: [
                    statBox('Prestige Total', '${prestige.totalPrestigeCount}'),
                    pw.SizedBox(width: 8),
                    statBox('P1', '${prestige.tier1Count}'),
                    pw.SizedBox(width: 8),
                    statBox('P2', '${prestige.tier2Count}'),
                    pw.SizedBox(width: 8),
                    statBox('P3+', '${prestige.tier3PlusCount}'),
                  ],
                ),
              ],
              if (prefs.showSkins) ...[
                pw.SizedBox(height: 12),
                statBox('Skins Vault (User-Synced)', '${cosmetics.totalSkins} Skins'),
              ],
              if (prefs.showCosmetics) ...[
                pw.SizedBox(height: 10),
                statBox('Cosmetics (User-Synced)', 'Pins: ${cosmetics.pins} • Sprays: ${cosmetics.sprays} • Icons: ${cosmetics.profileIcons}'),
              ],
              pw.Spacer(),
              pw.Text(
                'Generated locally by StarrIQ Tactical Core • v1.3.0',
                style: pw.TextStyle(font: ttf, fontSize: 9, color: muted),
              ),
            ],
          ),
        ),
      ),
    );

    return doc.save();
  }
}
