import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/rust/starriq_engine_bridge.dart';
import '../models/starriq_models.dart';
import 'demo_fixtures.dart';
import 'history_store.dart';

class AiChatReplyBundle {
  const AiChatReplyBundle({
    required this.reply,
    required this.model,
    required this.toolEvents,
    required this.brawlerRefs,
    required this.widgets,
    required this.clientActions,
  });

  final String reply;
  final String model;
  final List<ToolEventModel> toolEvents;
  final List<BrawlerInlineRefModel> brawlerRefs;
  final List<ChatWidgetModel> widgets;
  final List<Map<String, dynamic>> clientActions;
}

/// Offline-first repository combining SharedPreferences persistence with
/// the live StarrIQ Cloudflare Workers API (`--dart-define=API_BASE_URL=...`).
class StarrIqRepository {
  StarrIqRepository({String? apiBaseUrl})
      : apiBaseUrl = (apiBaseUrl ??
                const String.fromEnvironment(
                  'API_BASE_URL',
                  defaultValue: '',
                ))
            .trim()
            .replaceAll(RegExp(r'/+$'), '');

  final String apiBaseUrl;

  static const _kLocale = 'starriq_locale';
  static const _kPlayerJson = 'starriq_player_json';
  static const _kResourcesJson = 'starriq_resources_json';
  static const _kHapticsEnabled = 'starriq_haptics_enabled';
  static const _kTag = 'starriq_player_tag';

  bool get hasConfiguredWorker => apiBaseUrl.isNotEmpty;

  static String sanitizeTag(String raw) {
    return raw
        .trim()
        .toUpperCase()
        .replaceAll('#', '')
        .replaceAll(RegExp(r'[^A-Z0-9]'), '')
        .replaceAll('O', '0');
  }

  static bool isValidTag(String raw) {
    final cleaned = sanitizeTag(raw);
    return RegExp(r'^[0289PYLQGRJCUV]{3,12}$').hasMatch(cleaned);
  }

  Future<String> loadSavedLocale() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kLocale) ?? 'fa';
  }

  Future<void> saveLocale(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocale, code);
  }

  Future<bool> loadHapticsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kHapticsEnabled) ?? true;
  }

  Future<void> saveHapticsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHapticsEnabled, enabled);
  }

  Future<String?> loadSavedTag() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kTag);
  }

  Future<void> savePlayer(PlayerProfileModel player) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTag, player.tag);
    await prefs.setString(_kPlayerJson, jsonEncode(player.toJson()));
  }

  Future<PlayerProfileModel?> loadCachedPlayer() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kPlayerJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      return PlayerProfileModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveResources(ResourcesModel resources) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kResourcesJson, jsonEncode(resources.toJson()));
  }

  Future<ResourcesModel> loadResources() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kResourcesJson);
    if (raw == null || raw.isEmpty) return ResourcesModel.empty;
    try {
      return ResourcesModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return ResourcesModel.empty;
    }
  }

  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPlayerJson);
    await prefs.remove(_kResourcesJson);
  }

  Future<PlayerProfileModel> fetchPlayer(String rawTag) async {
    final tag = sanitizeTag(rawTag);
    if (!hasConfiguredWorker) {
      throw Exception('WORKER_URL_MISSING');
    }
    final uri = Uri.parse('$apiBaseUrl/api/v1/player/$tag');
    final res = await http.get(uri, headers: {
      'Accept': 'application/json',
      'X-StarrIQ-Client': 'flutter-android/1.1.0',
    }).timeout(const Duration(seconds: 15));

    if (res.statusCode != 200) {
      throw Exception('PLAYER_FETCH_${res.statusCode}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final player = PlayerProfileModel.fromJson(json);
    await savePlayer(player);
    return player;
  }

  Future<List<BattleLogEntryModel>> fetchBattleLog(String rawTag) async {
    if (!hasConfiguredWorker) return const [];
    final tag = sanitizeTag(rawTag);
    final res = await http
        .get(Uri.parse('$apiBaseUrl/api/v1/player/$tag/battlelog'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return const [];
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return ((decoded['items'] as List?) ?? const [])
        .map((e) => BattleLogEntryModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<SeasonModel> fetchSeason() async {
    if (!hasConfiguredWorker) {
      return DemoFixtures.sampleSeason();
    }
    try {
      final res = await http
          .get(Uri.parse('$apiBaseUrl/api/v1/season/current'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return SeasonModel.fromJson(
          jsonDecode(res.body) as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    return DemoFixtures.sampleSeason();
  }

  Future<List<ActiveEventModel>> fetchActiveEvents() async {
    if (!hasConfiguredWorker) {
      return DemoFixtures.sampleEvents();
    }
    try {
      final res = await http
          .get(Uri.parse('$apiBaseUrl/api/v1/events/active'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final items = ((decoded['events'] as List?) ?? const [])
            .map((e) =>
                ActiveEventModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (items.isNotEmpty) return items;
      }
    } catch (_) {}
    return const [];
  }

  Future<DeepIntelligenceModel?> fetchDeepIntelligence({
    required PlayerProfileModel player,
    required List<BattleLogEntryModel> battleLog,
  }) async {
    if (!hasConfiguredWorker || player.isDemo) {
      return null;
    }
    try {
      final res = await http
          .post(
            Uri.parse('$apiBaseUrl/api/v1/analytics/deep'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'player': {
                'tag': player.tag,
                'name': player.name,
                'trophies': player.trophies,
                'highestTrophies': player.highestTrophies,
                'threeVsThreeVictories': player.threeVsThreeVictories,
                'soloVictories': player.soloVictories,
                'duoVictories': player.duoVictories,
                'rankedElo': player.rankedCurrentElo,
                'totalBrawlersInGame': player.totalBrawlersInGame,
                'brawlers': player.brawlers
                    .map((b) => {
                          'id': b.id,
                          'name': b.name,
                          'power': b.power,
                          'rank': b.rank,
                          'trophies': b.trophies,
                          'highestTrophies': b.highestTrophies,
                          'hasHypercharge': b.hasHypercharge,
                          'className': b.className,
                          'metaWinRate': b.metaWinRate,
                        })
                    .toList(),
              },
              'battleLog': battleLog.map((b) => b.toJson()).toList(),
              'resources': ResourcesModel.empty.toJson(),
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (res.statusCode == 200) {
        return DeepIntelligenceModel.fromJson(
          jsonDecode(res.body) as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    return null;
  }

  Future<AiChatReplyBundle> sendAiMessage({
    required String message,
    required String locale,
    required PlayerProfileModel player,
    required FullAnalysisReport analysis,
    required SeasonModel season,
    required RealHistoryStats historyStats,
    required List<ChatMessageModel> history,
    BrawlerModel? focusedBrawler,
    String? imageBase64,
    String? imageMimeType,
  }) async {
    if (!hasConfiguredWorker) {
      throw Exception('WORKER_URL_MISSING');
    }

    final payload = {
      'message': message,
      'locale': locale,
      'accountContext': {
        'tag': player.tag,
        'name': player.name,
        'trophies': player.trophies,
        'highestTrophies': player.highestTrophies,
        'threeVsThreeVictories': player.threeVsThreeVictories,
        'soloVictories': player.soloVictories,
        'duoVictories': player.duoVictories,
        if (player.club != null) 'clubName': player.club!.name,
        if (player.rankedCurrentTier.isNotEmpty)
          'rankedCurrent': player.rankedCurrentTier,
        if (player.rankedCurrentElo > 0) 'rankedElo': player.rankedCurrentElo,
        if (player.rankedHighestTier.isNotEmpty)
          'rankedHighest': player.rankedHighestTier,
        if (player.fameTier.isNotEmpty) 'fameTier': player.fameTier,
        if (player.prestigeCount > 0) 'prestigeCount': player.prestigeCount,
        'ownedBrawlers': player.ownedBrawlersCount,
        'totalBrawlers':
            player.totalBrawlersInGame > 0 ? player.totalBrawlersInGame : player.brawlers.length,
        'power11Count': player.power11Count,
        'hyperchargeCount': player.hyperchargeCount,
        if (historyStats.totalStoredMatches > 0)
          'battleLogSummary': historyStats.toSummaryJson(),
        'powerIndex': analysis.powerIndex.toJson(),
        'topUpgradeCandidates': analysis.upgradePriorities
            .take(5)
            .map((u) => u.toJson())
            .toList(),
        'easyPushBrawlers': analysis.milestones.easyPushBrawlers
            .take(5)
            .map((e) => e.toJson())
            .toList(),
        'seasonEndsAtUtc': season.endsAtUtc.toUtc().toIso8601String(),
        if (focusedBrawler != null)
          'focusedBrawler': {
            'id': focusedBrawler.id,
            'name': focusedBrawler.name,
            'power': focusedBrawler.power,
            'trophies': focusedBrawler.trophies,
            'highestTrophies': focusedBrawler.highestTrophies,
            'rarityName': focusedBrawler.rarityName,
            'className': focusedBrawler.className,
            'hasHypercharge': focusedBrawler.hasHypercharge,
            'ownedStarPowers': focusedBrawler.starPowers
                .where((s) => s.owned)
                .map((s) => s.name)
                .toList(),
            'missingStarPowers': focusedBrawler.starPowers
                .where((s) => !s.owned)
                .map((s) => s.name)
                .toList(),
            'ownedGadgets': focusedBrawler.gadgets
                .where((g) => g.owned)
                .map((g) => g.name)
                .toList(),
            'missingGadgets': focusedBrawler.gadgets
                .where((g) => !g.owned)
                .map((g) => g.name)
                .toList(),
          },
        'brawlerRosterCompact': player.brawlers
            .take(50)
            .map((b) => {
                  'id': b.id,
                  'name': b.name,
                  'power': b.power,
                  'trophies': b.trophies,
                  'hc': b.hasHypercharge,
                })
            .toList(),
      },
      'history': history
          .where((m) => !m.isError)
          .toList()
          .reversed
          .take(6)
          .toList()
          .reversed
          .map((m) => {'role': m.role, 'content': m.text})
          .toList(),
      'imageBase64': ?imageBase64,
      'imageMimeType': ?imageMimeType,
    };

    final res = await http
        .post(
          Uri.parse('$apiBaseUrl/api/v1/ai/chat'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 38));

    if (res.statusCode != 200) {
      throw Exception('AI_CHAT_${res.statusCode}');
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final rawWidgets = (decoded['widgets'] as List?) ?? const [];
    final widgets = rawWidgets
        .map((e) => e is Map ? ChatWidgetModel.tryParse(Map<String, dynamic>.from(e)) : null)
        .whereType<ChatWidgetModel>()
        .toList();

    return AiChatReplyBundle(
      reply: (decoded['reply'] as String?) ?? '',
      model: (decoded['model'] as String?) ?? 'gemini-3.1-flash-lite',
      toolEvents: ((decoded['toolEvents'] as List?) ?? const [])
          .map((e) => ToolEventModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      brawlerRefs: ((decoded['brawlerRefs'] as List?) ?? const [])
          .map((e) => BrawlerInlineRefModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      widgets: widgets,
      clientActions: ((decoded['clientActions'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }
}
