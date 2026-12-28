import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starriq/core/rust/starriq_engine_bridge.dart';
import 'package:starriq/core/state/app_state.dart';
import 'package:starriq/data/repositories/demo_fixtures.dart';
import 'package:starriq/data/repositories/starriq_repository.dart';
import 'package:starriq/main.dart';

void main() {
  test('sanitizeTag normalizes letter O to 0 and validates Brawl Stars tags', () {
    expect(StarrIqRepository.sanitizeTag('#2pO8q9l'), '2P08Q9L');
    expect(StarrIqRepository.isValidTag('#2PO8Q9L'), isTrue);
    expect(StarrIqRepository.isValidTag('ab'), isFalse);
  });

  test('engine bridge computes bounded Power Index, upgrades, and 100k milestones', () {
    final player = DemoFixtures.samplePlayer();
    final report = StarrIqEngineBridge.instance.analyze(
      player,
      DemoFixtures.sampleResources,
    );

    expect(report.powerIndex.overallScore, inInclusiveRange(1, 100));
    expect(report.upgradePriorities, isNotEmpty);
    expect(report.milestones.nextRewardTier.targetTrophies, 85000);
    expect(report.milestones.nextRewardTier.remaining, 2666);
    expect(
      report.milestones.majorLandmarks.any((g) => g.targetTrophies == 100000),
      isTrue,
    );
    expect(report.milestones.easyPushBrawlers, isNotEmpty);
  });

  testWidgets('StarrIQ boots in Persian RTL Onboarding screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = StarrAppState(repository: StarrIqRepository());
    await state.bootstrap();

    await tester.pumpWidget(StarrIqApp(appState: state));
    await tester.pump(const Duration(milliseconds: 200));

    expect(state.locale, const Locale('fa'));
    expect(find.text('StarrIQ'), findsOneWidget);
    expect(find.text('اتصال به اکانت'), findsOneWidget);
  });

  test('Phase 2 DeepIntelligence fixture exposes valid psychology, nemesis, and forecast', () {
    final intel = DemoFixtures.sampleDeepIntelligence();
    expect(intel.battlePsychology.matchesAnalyzed, 25);
    expect(intel.nemesisReport, hasLength(5));
    expect(intel.nemesisReport.first.recommendedCounters, isNotEmpty);
    expect(intel.pushForecast, isNotNull);
    expect(
      intel.pushForecast!.p25Matches <= intel.pushForecast!.p50Matches &&
          intel.pushForecast!.p50Matches <= intel.pushForecast!.p75Matches,
      isTrue,
    );
  });
}
