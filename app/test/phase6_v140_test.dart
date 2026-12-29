import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starriq/core/assets/asset_registry.dart';
import 'package:starriq/core/rust/starriq_engine_bridge.dart';
import 'package:starriq/core/utils/formatters.dart';
import 'package:starriq/data/models/starriq_models.dart';
import 'package:starriq/data/repositories/cosmetics_store.dart';
import 'package:starriq/data/repositories/progression_data.dart';
import 'package:starriq/features/export_studio/export_renderer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AssetRegistry v1.4.0 official 2026 assets', () {
    test('Prestige crests use regular/4..6 and exact badges use tiered/4..13', () {
      expect(AssetRegistry.prestigeTierBadge(1), contains('/prestiges/regular/4.png'));
      expect(AssetRegistry.prestigeTierBadge(2), contains('/prestiges/regular/5.png'));
      expect(AssetRegistry.prestigeTierBadge(3), contains('/prestiges/regular/6.png'));
      expect(AssetRegistry.prestigeTierBadge(5), contains('/prestiges/regular/6.png'));

      expect(AssetRegistry.prestigeExactBadge(1), contains('/prestiges/tiered/4.png'));
      expect(AssetRegistry.prestigeExactBadge(2), contains('/prestiges/tiered/5.png'));
      expect(AssetRegistry.prestigeExactBadge(3), contains('/prestiges/tiered/6.png'));
      expect(AssetRegistry.prestigeExactBadge(10), contains('/prestiges/tiered/13.png'));
    });

    test('2026 Ranked tiered emblems resolve 58000000..58000021', () {
      expect(AssetRegistry.inferRankedRankId('Bronze I'), 58000000);
      expect(AssetRegistry.inferRankedRankId('Masters III'), 58000020);
      expect(AssetRegistry.inferRankedRankId('Pro'), 58000021);
      expect(
        AssetRegistry.rankedTieredEmblem(58000018, 'Masters I'),
        contains('/ranked/tiered/58000018.png'),
      );
      expect(
        AssetRegistry.rankedTieredEmblem(18, 'Legendary III'),
        contains('/ranked/tiered/58000017.png'),
      );
      expect(
        AssetRegistry.rankedTieredEmblem(22, 'Pro'),
        contains('/ranked/tiered/58000021.png'),
      );
      expect(
        AssetRegistry.rankedTieredEmblem(null, 'Legendary II'),
        contains('/ranked/tiered/58000016.png'),
      );
    });

    test('All 8 official Fame PNG assets are bundled locally', () async {
      const tiers = [
        'Global Fame',
        'Lunar Fame',
        'Martian Fame',
        'Saturnian Fame',
        'Solar Fame',
        'Meteoric Fame',
        'Alien Fame',
        'Starr Force Fame',
      ];
      for (final tier in tiers) {
        final path = AssetRegistry.fameAsset(tier);
        expect(path, startsWith('assets/icons/fame/'));
        final bytes = await rootBundle.load(path);
        expect(bytes.lengthInBytes, greaterThan(1000), reason: 'Missing/empty asset for $tier');
      }
    });

    test('Records badges clamp cleanly to 0..12', () {
      expect(AssetRegistry.recordBadge(-1), contains('/records/regular/0.png'));
      expect(AssetRegistry.recordBadge(6), contains('/records/regular/6.png'));
      expect(AssetRegistry.recordBadge(99), contains('/records/regular/12.png'));
    });
  });

  group('StarrFormatters & ActionLabelResolver (v1.4.0)', () {
    test('Formats Persian power labels cleanly and keeps English P11', () {
      expect(StarrFormatters.formatPowerLabel(11, isFa: true), 'لول ۱۱');
      expect(StarrFormatters.formatPowerLabel(10, isFa: true), 'لول ۱۰');
      expect(StarrFormatters.formatPowerLabel(9, isFa: true), 'لول ۹');
      expect(StarrFormatters.formatPowerLabel(8, isFa: true, orLower: true), 'لول ۸ و پایین‌تر');
      expect(StarrFormatters.formatPowerLabel(11, isFa: false), 'P11');
      expect(StarrFormatters.localizePowerToken('P11', isFa: true), 'لول ۱۱');
      expect(StarrFormatters.formatPowerTransition(9, 11, isFa: true), 'لول ۹ به ۱۱');
    });

    test('Scrubs internal snake_case route identifiers from prose and action chips', () {
      expect(
        StarrFormatters.scrubInternalIdentifiersInProse('برو به export_studio و آمارت رو بساز', isFa: true),
        contains('استودیو گزارش و اشتراک'),
      );
      expect(
        StarrFormatters.scrubInternalIdentifiersInProse('برو به export_studio', isFa: true),
        isNot(contains('export_studio')),
      );
      expect(
        ActionLabelResolver.resolveLabel('export_studio', 'export_studio', isFa: true),
        'استودیو گزارش و اشتراک',
      );
      expect(
        ActionLabelResolver.resolveLabel('save_resources', 'save_resources', isFa: true),
        'مدیریت منابع',
      );
      expect(ActionLabelResolver.normalizeRoute('save_resources'), 'resources');
      expect(ActionLabelResolver.normalizeRoute('starr_road'), 'brawler_blast');
    });

    test('Formats Persian relative timestamps accurately', () {
      final now = DateTime.utc(2026, 12, 29, 16, 0, 0);
      expect(
        StarrFormatters.formatRelativeTime(now.subtract(const Duration(seconds: 20)), isFa: true, now: now),
        'همین الان',
      );
      expect(
        StarrFormatters.formatRelativeTime(now.subtract(const Duration(minutes: 12)), isFa: true, now: now),
        '۱۲ دقیقه پیش',
      );
      expect(
        StarrFormatters.formatRelativeTime(now.subtract(const Duration(hours: 3)), isFa: true, now: now),
        '۳ ساعت پیش',
      );
      expect(
        StarrFormatters.formatRelativeTime(now.subtract(const Duration(days: 1, hours: 2)), isFa: true, now: now),
        'دیروز',
      );
    });
  });

  group('Rebalanced Level 11 optimizer & split Records/Prestige', () {
    test('Dart mirror prefers Level 10 main over low-level meta brawler', () {
      const metaLow = BrawlerModel(
        id: 1,
        name: 'MetaLow',
        power: 7,
        rank: 15,
        trophies: 210,
        highestTrophies: 210,
        hasHypercharge: false,
        rarityName: 'Mythic',
        rarityColor: '#FE5E72',
        className: 'Marksman',
        portraitUrl: '',
        borderedUrl: '',
        pinUrl: '',
        metaWinRate: 58.0,
        starPowers: [],
        gadgets: [EquipmentItem(id: 1, name: 'G1', imageUrl: '', owned: true)],
        gears: [],
      );
      const mainFinisher = BrawlerModel(
        id: 2,
        name: 'MainFinisher',
        power: 10,
        rank: 42,
        trophies: 880,
        highestTrophies: 910,
        hasHypercharge: false,
        rarityName: 'Epic',
        rarityColor: '#D850FF',
        className: 'Tank',
        portraitUrl: '',
        borderedUrl: '',
        pinUrl: '',
        metaWinRate: 50.5,
        starPowers: [EquipmentItem(id: 2, name: 'SP1', imageUrl: '', owned: true)],
        gadgets: [EquipmentItem(id: 3, name: 'G2', imageUrl: '', owned: true)],
        gears: [],
      );
      const player = PlayerProfileModel(
        tag: '#2PYLQ028',
        name: 'Test',
        nameColor: '0xffffffff',
        iconUrl: '',
        trophies: 50000,
        highestTrophies: 52000,
        threeVsThreeVictories: 5000,
        soloVictories: 200,
        duoVictories: 300,
        rankedCurrentTier: 'Mythic I',
        rankedCurrentElo: 6200,
        rankedHighestTier: 'Legendary I',
        rankedHighestElo: 7500,
        rankedCurrentEmblemUrl: '',
        rankedHighestEmblemUrl: '',
        fameTier: 'Solar Fame III',
        famePoints: 76000,
        fameEmblemUrl: '',
        prestigeCount: 1,
        prestigeEmblemUrl: '',
        battleCard: BattleCardModel(
          favoriteBrawlerId: 2,
          favoriteBrawlerName: 'MainFinisher',
          favoriteBrawlerUrl: '',
          iconSlot1Url: '',
          iconSlot2Url: '',
          pinUrl: '',
          title: '',
        ),
        totalBrawlersInGame: 111,
        ownedBrawlersCount: 2,
        power11Count: 0,
        hyperchargeCount: 0,
        brawlers: [metaLow, mainFinisher],
        fetchedAt: '2026-12-29T12:00:00Z',
        isDemo: false,
      );

      final report = StarrIqEngineBridge.instance.analyze(
        player,
        ResourcesModel.empty,
      );
      expect(report.upgradePriorities.first.name, 'MainFinisher');

      final roi = ProgressionData.pickBestRoiUpgrade(
        player,
        ResourcesModel.empty,
      );
      expect(roi?.brawler.name, 'MainFinisher');
    });

    test('PDF v1.4.0 embeds Records vault, theme palette, and official Fame PNG', () async {
      const player = PlayerProfileModel(
        tag: '#2PYLQ028',
        name: 'تست‌گزارش',
        nameColor: '0xffffffff',
        iconUrl: '',
        trophies: 84000,
        highestTrophies: 86000,
        threeVsThreeVictories: 14000,
        soloVictories: 500,
        duoVictories: 700,
        rankedCurrentTier: 'Masters I',
        rankedCurrentElo: 8250,
        rankedHighestTier: 'Masters II',
        rankedHighestElo: 8800,
        rankedCurrentEmblemUrl: '',
        rankedHighestEmblemUrl: '',
        fameTier: 'Starr Force Fame I',
        famePoints: 300000,
        fameEmblemUrl: '',
        prestigeCount: 15,
        prestigeEmblemUrl: '',
        maxWinStreak: 14,
        club: ClubModel(tag: '#9QQQ22', name: 'Persian', badgeUrl: ''),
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
        power11Count: 75,
        hyperchargeCount: 44,
        brawlers: [],
        fetchedAt: '2026-12-29T12:00:00Z',
        isDemo: false,
      );

      final bytes = await ExportRenderer.buildReportPdf(
        player: player,
        club: const ClubDetailsModel(
          tag: '#9QQQ22',
          name: 'Persian',
          description: '',
          badgeId: 8000000,
          badgeUrl: '',
          trophies: 1200000,
          requiredTrophies: 50000,
          type: 'open',
          memberCount: 30,
          maxMembers: 30,
          topMembers: [],
          fetchedAt: '2026-12-29T12:00:00Z',
        ),
        cosmetics: CosmeticsVaultModel.empty,
        prefs: ExportPreferencesModel.defaults,
        prestige: ProgressionData.computePrestigeSummary(player),
        records: const RecordsVaultModel(level: 7, points: 24500),
        themeId: 'royal_sapphire',
        isRtl: true,
      );
      expect(bytes.length, greaterThan(10000));
      final pdfHeader = String.fromCharCodes(bytes.take(8));
      expect(pdfHeader, startsWith('%PDF-'));
    });
  });
}
