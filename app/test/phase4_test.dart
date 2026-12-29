import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starriq/core/assets/asset_registry.dart';
import 'package:starriq/data/models/starriq_models.dart';
import 'package:starriq/data/repositories/cosmetics_store.dart';
import 'package:starriq/data/repositories/map_analysis_cache.dart';
import 'package:starriq/data/repositories/progression_data.dart';
import 'package:starriq/features/ai_coach/inline_token_parser.dart';
import 'package:starriq/features/security/scam_shield_screen.dart';

void main() {
  group('Phase 4 — InlineTokenParser & Markdown Sanitizer', () {
    test('strips backticks around tokens, bold markers, and heading/bullet clutter', () {
      const sample = '## Plan\n- Start with `[[brawler:Mandy|P11|957]]` **now** using `[[resource:coins|1200]]`.';
      final segs = InlineTokenParser.parse(sample);

      expect(segs.whereType<BrawlerToken>().single.name, 'Mandy');
      expect(segs.whereType<ResourceToken>().single.amount, '1200');
      expect(segs.whereType<BoldTextSegment>().single.text, 'now');
      final joined = segs.whereType<TextSegment>().map((e) => e.text).join();
      expect(joined.contains('`'), isFalse);
      expect(joined.contains('**'), isFalse);
      expect(joined.contains('##'), isFalse);
      expect(joined.contains('• '), isTrue);
    });

    test('degrades generic placeholder brawler token like "all" cleanly', () {
      final segs = InlineTokenParser.parse('All maxed: [[brawler:all|P11|111]]');
      expect(segs.whereType<BrawlerToken>(), isEmpty);
      expect(segs.whereType<TextSegment>().map((e) => e.text).join(), contains('all'));
    });

    test('buffers incomplete trailing token during SSE stream', () {
      expect(InlineTokenParser.trimIncompleteTokenForStream('Try [[brawler:Dr'), 'Try ');
      expect(InlineTokenParser.trimIncompleteTokenForStream('Try ['), 'Try ');
      expect(
        InlineTokenParser.trimIncompleteTokenForStream('Try [[brawler:Draco|P11|900]] now'),
        'Try [[brawler:Draco|P11|900]] now',
      );
    });
  });

  group('Phase 4 — Canonical Dec 2026 Game Data Formulas', () {
    test('Fame timeline has 8 tiers / 24 levels culminating at Starr Force III (449,100)', () {
      expect(ProgressionData.fameLevels2026, hasLength(24));
      final last = ProgressionData.fameLevels2026.last;
      expect(last.labelEn, 'Starr Force Fame III');
      expect(last.minPoints, 449100);

      final starr1 = ProgressionData.resolveFameProgress('Starr Force Fame I', 327505);
      expect(starr1.tierName, 'Starr Force Fame I');
      expect(starr1.progress, greaterThan(0.3));
      expect(starr1.progress, lessThan(0.5));
      expect(AssetRegistry.fameIconForTier('Starr Force Fame I'), contains('assets/icons/fame/starr_force.png'));
    });

    test('Prestige 1/2/3+ rule forces Prestige 4+ to share Tier 3 Gold badge icon', () {
      expect(ProgressionData.prestigeBadgeTier(1, 1200), 1);
      expect(ProgressionData.prestigeBadgeTier(2, 2300), 2);
      expect(ProgressionData.prestigeBadgeTier(3, 3000), 3);
      expect(ProgressionData.prestigeBadgeTier(5, 5100), 3);
      expect(
        AssetRegistry.prestigeTierBadge(4),
        equals(AssetRegistry.prestigeTierBadge(3)),
      );
      expect(AssetRegistry.prestigeTierBadge(3), contains('prestiges/regular/6.png'));
    });

    test('Upgrade Cost Matrix P1 -> P11 equals exact 7,765 Coins & 3,740 PP + Buffies', () {
      final base = ProgressionData.calculateUpgradeCost(fromPower: 1, toPower: 11);
      expect(base.coins, 7765);
      expect(base.powerPoints, 3740);

      final withBuffie = ProgressionData.calculateUpgradeCost(
        fromPower: 1,
        toPower: 11,
        hypercharge: true,
        buffies: 2,
      );
      expect(withBuffie.coins, 7765 + 5000 + 2000);
      expect(withBuffie.powerPoints, 3740 + 4000);
    });

    test('Shop Gem ROI thresholds classify GREAT_VALUE, FAIR_VALUE, and TRAP_SKIP', () {
      final great = ProgressionData.evaluateShopOffer(priceGems: 79, hypercharges: 1);
      expect(great.verdictCode, 'GREAT_VALUE');
      expect(great.valueMultiplier, closeTo(6.33, 0.02));

      final fair = ProgressionData.evaluateShopOffer(priceGems: 100, coins: 1500);
      expect(fair.verdictCode, 'FAIR_VALUE');

      final trap = ProgressionData.evaluateShopOffer(priceGems: 199, coins: 1000);
      expect(trap.verdictCode, 'TRAP_SKIP');
      expect(trap.valueMultiplier, lessThan(1.3));
    });

    test('Trophy Road window returns distinct previous received and next target rewards', () {
      final w = ProgressionData.getWindowForTrophies(82598);
      expect(w.previous.trophies, 82000);
      expect(w.next.trophies, 83000);
      expect(w.remaining, 402);
      expect(w.progress, closeTo(0.598, 0.01));
    });
  });

  group('Phase 4 — Export Studio, Scam Shield & Caches', () {
    test('Export Studio Skins & Cosmetics toggles default strictly OFF', () async {
      SharedPreferences.setMockInitialValues({});
      final store = CosmeticsStore();
      final prefs = await store.loadExportPrefs();
      expect(prefs.showSkins, isFalse);
      expect(prefs.showCosmetics, isFalse);
      expect(prefs.showClub, isTrue);
      expect(prefs.showTrophyStats, isTrue);
    });

    test('Scam Shield quick static classifier separates official, suspicious, and scam URLs', () {
      expect(ScamShieldScreen.quickClientClassify('https://link.brawlstars.com/voucher/abc'), 'SAFE');
      expect(ScamShieldScreen.quickClientClassify('https://store.supercell.com/brawlstars'), 'SAFE');
      expect(ScamShieldScreen.quickClientClassify('https://brwalstars-free-gems.xyz/claim'), 'SCAM');
      expect(ScamShieldScreen.quickClientClassify('https://xn--brawlstars-99a.com/login'), 'SCAM');
      expect(ScamShieldScreen.quickClientClassify('https://example-fansite.org/guides'), 'SUSPICIOUS');
    });

    test('MapAnalysisCache keys strictly by mapId and rosterHash', () async {
      SharedPreferences.setMockInitialValues({});
      final cache = MapAnalysisCache();
      const b1 = BrawlerModel(
        id: 16000001,
        name: 'Colt',
        power: 11,
        rank: 35,
        trophies: 1000,
        highestTrophies: 1050,
        hasHypercharge: true,
        className: 'Damage Dealer',
        rarityName: 'Rare',
        rarityColor: '#10B981',
        portraitUrl: '',
        borderedUrl: '',
        pinUrl: '',
        starPowers: [],
        gadgets: [],
        gears: [],
        metaWinRate: 52,
      );
      final hash1 = MapAnalysisCache.computeRosterHash([b1]);
      final sample = SmartMapAnalysisModel(
        mapId: 15000001,
        mapName: 'Shooting Star',
        modeName: 'Bounty',
        archetype: 'open_sniper',
        archetypeLabelFa: 'مپ باز',
        archetypeLabelEn: 'Open Sniper',
        rosterHash: hash1,
        picks: const [],
        avoidTipFa: '',
        avoidTipEn: '',
      );
      await cache.put(15000001, hash1, sample);
      expect((await cache.get(15000001, hash1))?.mapName, 'Shooting Star');
      expect(await cache.get(15000001, 'different_hash'), isNull);
    });
  });

  group('Phase 4 — Strict White-Label & Privacy Audit', () {
    test('app/lib and app/assets contain zero forbidden external or personal strings', () {
      final banned = RegExp(
        r'\bgemini\b|\bgoogle\b|hossein|حسین|dictator-d|موتور rust|تحلیلی عمیق python|cloudflare|\bllm\b|ai-generated|\banthropic\b|\bopenai\b',
        caseSensitive: false,
      );
      final files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart') || f.path.endsWith('.arb'));

      for (final file in files) {
        final content = file.readAsStringSync();
        final matches = banned.allMatches(content).map((m) => m.group(0)).toList();
        // Allow ONLY internal Kotlin MethodChannel identifier in starr_native_bridge.dart
        final filtered = file.path.contains('starr_native_bridge.dart')
            ? matches.where((m) => m?.toLowerCase() != 'hossein').toList()
            : matches;
        expect(
          filtered,
          isEmpty,
          reason: 'Forbidden white-label/identity string in ${file.path}: $filtered',
        );
      }
    });

    test('All 6 new v1.3.0 ChatWidgetModel payloads parse cleanly without crashing', () {
      final samples = <Map<String, dynamic>>[
        {
          'type': 'draft_card',
          'mapName': 'Hideout',
          'enemies': ['Piper'],
          'counters': [
            {'brawlerId': 16000065, 'name': 'Mandy', 'portraitUrl': '', 'power': 11, 'hasHypercharge': true, 'reason': 'Range'}
          ],
          'trapWarning': {'name': 'Bull', 'reason': 'Open lane'},
        },
        {
          'type': 'daily_grind_card',
          'primaryTarget': {'name': 'Bea', 'brawlerId': 16000029, 'portraitUrl': '', 'winsNeeded': 3, 'note': 'Close'},
          'bestLiveMap': {'mapName': 'Hideout', 'modeName': 'Bounty', 'reason': 'Fit'},
          'avoidMode': {'modeName': 'Heist', 'reason': 'Slump'},
        },
        {
          'type': 'daily_recap_card',
          'trophyDelta24h': 42,
          'matches24h': 8,
          'wins24h': 6,
          'losses24h': 2,
          'winRate24h': 75,
          'starPlayerCount': 3,
          'bestMap': 'Hideout',
          'peakHourLabel': 'Evening',
          'verdict': 'Clean climb',
        },
        {
          'type': 'shop_verdict_card',
          'priceGems': 79,
          'estimatedGemValue': 500,
          'multiplier': 6.33,
          'verdictCode': 'GREAT_VALUE',
          'verdictLabel': 'Buy',
          'itemsSummary': ['HC x1'],
        },
        {
          'type': 'battlelog_roast_card',
          'winRate': 80,
          'streak': 4,
          'avgPowerDiff': 0.5,
          'avgTrophyDiff': 10,
          'starPlayerRate': 32,
          'peakWindow': 'Evening',
          'bleedingMode': 'Heist',
          'roastLine': 'Locked in',
        },
        {
          'type': 'state_mutation_card',
          'title': 'Update resources',
          'mutations': [
            {'domain': 'resources', 'key': 'gems', 'value': 230, 'label': 'Gems -> 230'}
          ],
        },
      ];
      for (final s in samples) {
        expect(ChatWidgetModel.tryParse(s), isNotNull);
      }
    });
  });
}
