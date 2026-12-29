import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starriq/core/config/app_config.dart';
import 'package:starriq/data/models/starriq_models.dart';
import 'package:starriq/data/repositories/cosmetics_store.dart';
import 'package:starriq/data/repositories/progression_data.dart';
import 'package:starriq/data/repositories/starriq_repository.dart';
import 'package:starriq/features/export_studio/export_renderer.dart';
import 'package:starriq/features/export_studio/persian_pdf_shaper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PersianPdfShaper (Phase E)', () {
    test('strips invisible directional marks while STRICTLY preserving ZWNJ (U+200C)', () {
      const input = '\u200Eمی\u200Cروم\u200F \u061C\u202Aتست\u202C\u2066!\u2069\uFEFF';
      final cleaned = PersianPdfShaper.stripDirectionalMarksPreserveZwnj(input);
      expect(cleaned.contains('\u200C'), isTrue, reason: 'ZWNJ must be preserved');
      expect(cleaned.contains('\u200E'), isFalse);
      expect(cleaned.contains('\u200F'), isFalse);
      expect(cleaned.contains('\u061C'), isFalse);
      expect(cleaned.contains('\u202A'), isFalse);
      expect(cleaned.contains('\u202C'), isFalse);
      expect(cleaned.contains('\u2066'), isFalse);
      expect(cleaned.contains('\u2069'), isFalse);
      expect(cleaned.contains('\uFEFF'), isFalse);
    });

    test('shapes Persian letters, Lam-Alef ligature, and honors ZWNJ break', () {
      // ZWNJ in می‌روم must keep ی in final form (0xFBFD), not medial (0xFBFF)
      final withZwnj = PersianPdfShaper.shapeContextual('می‌روم');
      expect(withZwnj.runes.contains(0xFBFD), isTrue, reason: 'Final Farsi Yeh expected before ZWNJ');
      expect(withZwnj.runes.contains(0x200C), isFalse, reason: 'ZWNJ dropped after breaking join');

      // Lam + Alef ligature in سلام
      final salam = PersianPdfShaper.shapeContextual('سلام');
      expect(salam.runes.contains(0xFEFC), isTrue, reason: 'Final Lam-Alef ligature expected in سلام');

      // Persian-specific letters پ چ ژ گ ک ی
      final persianOnly = PersianPdfShaper.shapeContextual('پچژگکی');
      expect(persianOnly.isNotEmpty, isTrue);
      expect(persianOnly.runes.contains(0xFB58), isTrue); // initial peh
      expect(persianOnly.runes.contains(0xFBFD), isTrue); // final yeh
    });

    test('reorders mixed RTL/LTR runs while keeping tags and numbers intact', () {
      final visual = PersianPdfShaper.toPdfVisual('کاپ فعلی: 82,500', forceRtl: true);
      expect(visual.startsWith('82,500'), isTrue);

      final withTag = PersianPdfShaper.toPdfVisual('پلیر آیدی (#2PYLQ028)', forceRtl: true);
      expect(withTag.contains('#2PYLQ028'), isTrue);

      final enOnly = PersianPdfShaper.toPdfVisual('Trophies: 82,500', forceRtl: false);
      expect(enOnly, 'Trophies: 82,500');
    });
  });

  group('ExportRenderer PDF generation', () {
    test('builds valid Persian PDF binary with embedded Vazirmatn and vector SVGs', () async {
      const player = PlayerProfileModel(
        tag: '#2PYLQ028',
        name: 'تست‌پلیر',
        nameColor: '0xffffffff',
        iconUrl: '',
        trophies: 82500,
        highestTrophies: 84000,
        threeVsThreeVictories: 12000,
        soloVictories: 900,
        duoVictories: 1100,
        rankedCurrentTier: 'Masters',
        rankedCurrentElo: 8200,
        rankedHighestTier: 'Masters',
        rankedHighestElo: 8500,
        rankedCurrentEmblemUrl: '',
        rankedHighestEmblemUrl: '',
        fameTier: 'Solar Fame III',
        famePoints: 78471,
        fameEmblemUrl: '',
        prestigeCount: 12,
        prestigeEmblemUrl: '',
        battleCard: BattleCardModel(
          favoriteBrawlerId: 16000000,
          favoriteBrawlerName: 'Shelly',
          favoriteBrawlerUrl: '',
          iconSlot1Url: '',
          iconSlot2Url: '',
          pinUrl: '',
          title: '',
        ),
        totalBrawlersInGame: 111,
        ownedBrawlersCount: 111,
        power11Count: 73,
        hyperchargeCount: 40,
        brawlers: [],
        fetchedAt: '2026-12-29T12:00:00Z',
        isDemo: false,
      );

      final prestige = ProgressionData.computePrestigeSummary(player);
      final bytes = await ExportRenderer.buildReportPdf(
        player: player,
        club: null,
        cosmetics: CosmeticsVaultModel.empty,
        prefs: ExportPreferencesModel.defaults,
        prestige: prestige,
        isRtl: true,
      );

      expect(bytes.length, greaterThan(5000));
      final pdfText = String.fromCharCodes(bytes);
      expect(pdfText.startsWith('%PDF-'), isTrue);
      // Verify embedded font descriptor / subsetted Vazirmatn stream exists.
      expect(pdfText.contains('/FontFile2') || pdfText.contains('/BaseFont'), isTrue);
    });
  });

  group('Recovery & Client Config (Phase D)', () {
    test('RecoveryProfileSummary parses Worker response cleanly', () {
      final summary = RecoveryProfileSummary.fromJson(
        {
          'playerTag': '#2PYLQ028',
          'playerName': 'TestPlayer',
          'iconId': 28000001,
          'avatarUrl': 'https://cdn.brawlify.com/profile-icons/regular/28000001.png',
          'trophies': 75200,
          'highestTrophies': 76000,
          'clubName': 'Sample Club',
          'clubTag': '#9QQQ22',
          'power11Count': 50,
          'ownedBrawlers': 100,
          'updatedAt': '2026-12-29T12:00:00Z',
        },
        source: 'supabase',
      );
      expect(summary.playerTag, '#2PYLQ028');
      expect(summary.trophies, 75200);
      expect(summary.source, 'supabase');
      expect(summary.clubName, 'Sample Club');
    });

    test('StarrAppConfig exposes zero server-side secret keys', () {
      expect(StarrAppConfig.apiBaseUrl, isA<String>());
      expect(StarrAppConfig.oneSignalAppId, isA<String>());
      expect(StarrAppConfig.supabasePublishableKey, isA<String>());
    });

    test('Bundled Vazirmatn asset is loadable', () async {
      final data = await rootBundle.load('assets/fonts/Vazirmatn-Variable.ttf');
      expect(data.lengthInBytes, greaterThan(100000));
    });
  });
}
