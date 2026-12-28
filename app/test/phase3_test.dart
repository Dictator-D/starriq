import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starriq/data/models/starriq_models.dart';
import 'package:starriq/data/repositories/chat_store.dart';
import 'package:starriq/data/repositories/progression_data.dart';
import 'package:starriq/features/ai_coach/inline_token_parser.dart';

void main() {
  group('InlineTokenParser', () {
    test('parses brawler, stat, map, resource, and action tokens inline', () {
      const sample =
          'Start with [[brawler:Mandy|P11|957]] at [[stat:Gap|43T|P11+HC]] on [[map:Hideout|Bounty]] using [[resource:coins|1200]] or [[action:settings|Open Settings]].';
      final segs = InlineTokenParser.parse(sample);

      expect(segs.whereType<BrawlerToken>().single.name, 'Mandy');
      expect(segs.whereType<BrawlerToken>().single.powerLabel, 'P11');
      expect(segs.whereType<BrawlerToken>().single.trophiesLabel, '957');
      expect(segs.whereType<StatToken>().single.value, '43T');
      expect(segs.whereType<MapToken>().single.mapName, 'Hideout');
      expect(segs.whereType<ResourceToken>().single.amount, '1200');
      expect(segs.whereType<ActionToken>().single.route, 'settings');
    });

    test('handles malformed tokens gracefully without throwing', () {
      final segs = InlineTokenParser.parse('Hello [[unknown:foo]] and [[stat:onlyone]] [[brawler:');
      expect(segs, isNotEmpty);
      expect(InlineTokenParser.toPlainPreview('Try [[brawler:Bea|P11|827]]'), 'Try Bea');
    });
  });

  group('ProgressionData', () {
    test('provides accurate high-resolution Trophy Road intervals near 82k (no 20k jump)', () {
      final window = ProgressionData.getWindowForTrophies(82569);
      expect(window.next.trophies, 83000);
      expect(window.next.trophies - window.previous.trophies, lessThanOrEqualTo(1000));
      expect(window.window.length, greaterThanOrEqualTo(5));
    });

    test('computes Fame progress cleanly from live points', () {
      final fame = ProgressionData.resolveFameProgress('Solar Fame III', 78471);
      expect(fame.progress, greaterThan(0.5));
      expect(fame.progress, lessThanOrEqualTo(1.0));
    });
  });

  group('ChatStore persistence', () {
    test('persists multi-thread chat history and personal memory locally', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ChatStore();

      final thread = ChatThreadModel(
        id: 't1',
        title: 'Prestige 1 plan',
        updatedAt: DateTime.utc(2026, 12, 28, 12, 0),
        messages: [
          ChatMessageModel(
            id: 'm1',
            role: 'user',
            text: 'Who hits 1000 fastest?',
            createdAt: DateTime.utc(2026, 12, 28, 12, 0),
          ),
          ChatMessageModel(
            id: 'm2',
            role: 'assistant',
            text: 'Push [[brawler:Mandy|P11|957]].',
            createdAt: DateTime.utc(2026, 12, 28, 12, 1),
            thinkingSteps: const ['Checked 110 brawlers'],
            widgets: const [
              RoadmapChatWidget(
                headline: 'Path',
                steps: [
                  RoadmapStepItem(title: 'Step 1', target: '957 -> 1000', detail: '43T left'),
                ],
              ),
            ],
          ),
        ],
      );

      await store.saveThreads([thread]);
      final loaded = await store.loadThreads();
      expect(loaded, hasLength(1));
      expect(loaded.first.messages.last.thinkingSteps.single, 'Checked 110 brawlers');
      expect(loaded.first.messages.last.widgets.single, isA<RoadmapChatWidget>());

      await store.saveMemory(const PersonalMemoryModel(
        pushGoal: 'Hit 85k and Prestige 1',
        preferredModes: ['Knockout', 'Bounty'],
        favoriteBrawlers: ['Mandy'],
        notes: 'Prefer long range',
      ));
      final mem = await store.loadMemory();
      expect(mem.pushGoal, 'Hit 85k and Prestige 1');
      expect(mem.preferredModes, contains('Knockout'));
    });
  });

  group('White-label & identity checks', () {
    test('l10n ARB files contain zero forbidden external or personal strings', () {
      final banned = RegExp(
        r'gemini|google|hossein|حسین|dictator-d|qvcy99ccj|موتور rust|تحلیلی عمیق python|cloudflare|\bllm\b|ai-generated',
        caseSensitive: false,
      );
      for (final path in ['lib/core/l10n/app_fa.arb', 'lib/core/l10n/app_en.arb']) {
        final content = File(path).readAsStringSync();
        expect(banned.hasMatch(content), isFalse, reason: 'Found forbidden brand/identity token in $path');
      }
    });
  });
}
