import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starriq/core/rust/starriq_engine_bridge.dart';
import 'package:starriq/core/state/app_state.dart';
import 'package:starriq/data/models/starriq_models.dart';
import 'package:starriq/data/repositories/demo_fixtures.dart';
import 'package:starriq/data/repositories/history_store.dart';
import 'package:starriq/data/repositories/starriq_repository.dart';
import 'package:starriq/main.dart';

void main() {
  test('sanitizeTag normalizes letter O to 0 and validates Brawl Stars tags', () {
    expect(StarrIqRepository.sanitizeTag('#2pO8q9l'), '2P08Q9L');
    expect(StarrIqRepository.isValidTag('#QVCY99CCJ'), isTrue);
    expect(StarrIqRepository.isValidTag('ab'), isFalse);
  });

  test('engine bridge computes bounded Power Index, upgrades, and 100k milestones', () {
    final player = DemoFixtures.samplePlayer();
    final report = StarrIqEngineBridge.instance.analyze(
      player,
      ResourcesModel.empty,
    );

    expect(report.powerIndex.overallScore, inInclusiveRange(1, 100));
    expect(report.upgradePriorities, isNotEmpty);
    expect(report.milestones.nextRewardTier.targetTrophies, 85000);
    expect(
      report.milestones.majorLandmarks.any((g) => g.targetTrophies == 100000),
      isTrue,
    );
    expect(report.milestones.easyPushBrawlers, isNotEmpty);
  });

  test('HistoryStore deduplicates by battleTime and computes real win rate and Nemesis', () async {
    SharedPreferences.setMockInitialValues({});
    final store = HistoryStore();
    final player = PlayerProfileModel.fromJson({
      'tag': '#QVCY99CCJ',
      'name': 'TestPlayer',
      'trophies': 82569,
      'highestTrophies': 82571,
      'threeVsThreeVictories': 12254,
      'soloVictories': 1025,
      'duoVictories': 1443,
      'ownedBrawlersCount': 1,
      'totalBrawlersInGame': 110,
      'brawlers': [
        {
          'id': 16000000,
          'name': 'Shelly',
          'power': 11,
          'rank': 5,
          'trophies': 1000,
          'highestTrophies': 1000,
          'hasHypercharge': true,
        }
      ],
    });

    const b1 = BattleLogEntryModel(
      battleTime: '2026-12-28T15:35:05Z',
      mode: 'bounty',
      mapName: 'Hideout',
      battleType: 'soloRanked',
      result: 'defeat',
      trophyChange: -6,
      durationSeconds: 120,
      userBrawlerId: 16000029,
      userBrawlerName: 'BEA',
      enemyBrawlers: [
        BattlePlayerModel(
          tag: '#E1',
          name: 'Enemy',
          brawlerId: 16000043,
          brawlerName: 'EDGAR',
          brawlerPower: 11,
          brawlerTrophies: 900,
        ),
      ],
    );
    const b2 = BattleLogEntryModel(
      battleTime: '2026-12-28T15:30:05Z',
      mode: 'bounty',
      mapName: 'Hideout',
      battleType: 'soloRanked',
      result: 'victory',
      trophyChange: 8,
      durationSeconds: 95,
      userBrawlerId: 16000029,
      userBrawlerName: 'BEA',
    );

    final stats = await store.recordAndCompute(
      player: player,
      incomingBattles: const [b1, b1, b2], // b1 duplicated intentionally
    );

    expect(stats.totalStoredMatches, 2);
    expect(stats.winRate, 50.0);
    expect(stats.netBattleTrophyDelta, 2);
    expect(stats.currentStreak, -1);
    expect(stats.nemesisName, 'EDGAR');
    expect(stats.nemesisLosses, 1);
  });

  test('ChatWidgetModel defensively parses all 4 Generative UI widgets', () {
    expect(
      ChatWidgetModel.tryParse({
        'type': 'brawler_card',
        'brawlerId': 16000000,
        'name': 'Shelly',
        'power': 11,
        'trophies': 900,
        'recommendedBuild': {'starPower': 'Shell Shock', 'gadget': 'Clay Pigeons', 'gears': ['Damage']},
      }),
      isA<BrawlerCardChatWidget>(),
    );
    expect(
      ChatWidgetModel.tryParse({
        'type': 'brawler_compare',
        'left': {'name': 'Shelly', 'power': 11, 'trophies': 900},
        'right': {'name': 'Piper', 'power': 10, 'trophies': 850},
        'winnerName': 'Shelly',
      }),
      isA<BrawlerCompareChatWidget>(),
    );
    expect(
      ChatWidgetModel.tryParse({
        'type': 'map_draft_card',
        'mapName': 'Hideout',
        'modeName': 'Bounty',
        'recommendedTeam': [
          {'brawlerId': 16000015, 'name': 'Piper', 'ownedP11': true, 'userPower': 11},
        ],
      }),
      isA<MapDraftChatWidget>(),
    );
    expect(
      ChatWidgetModel.tryParse({
        'type': 'battle_stats_card',
        'matchesAnalyzed': 25,
        'recentResults': ['W', 'L', 'W'],
        'winRate': 66.7,
        'currentStreak': 1,
        'tiltStatus': 'LOCKED_IN',
        'netTrophyDelta': 12,
      }),
      isA<BattleStatsChatWidget>(),
    );
    expect(ChatWidgetModel.tryParse({'type': 'unknown_widget'}), isNull);
  });

  testWidgets('StarrIQ boots in Persian RTL Onboarding screen (v1.2.0 white-label)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = StarrAppState(repository: StarrIqRepository());
    await state.bootstrap();

    await tester.pumpWidget(StarrIqApp(appState: state));
    await tester.pump(const Duration(milliseconds: 200));

    expect(state.locale, const Locale('fa'));
    expect(find.text('StarrIQ'), findsOneWidget);
    expect(find.text('پلیر آیدی خود را وارد کنید'), findsOneWidget);
    expect(find.text('اتصال به اکانت'), findsOneWidget);
  });
}
