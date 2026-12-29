import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/rust/starriq_engine_bridge.dart';
import '../models/starriq_models.dart';
import '../../core/config/app_config.dart';
import 'cosmetics_store.dart';
import 'demo_fixtures.dart';
import 'history_store.dart';
import 'map_analysis_cache.dart';
import 'progression_data.dart';

class RecoveryProfileSummary {
  const RecoveryProfileSummary({
    required this.playerTag,
    required this.playerName,
    required this.iconId,
    required this.avatarUrl,
    required this.trophies,
    required this.highestTrophies,
    required this.power11Count,
    required this.ownedBrawlers,
    required this.source,
    this.clubName,
    this.clubTag,
    this.updatedAt,
  });

  final String playerTag;
  final String playerName;
  final int iconId;
  final String avatarUrl;
  final int trophies;
  final int highestTrophies;
  final int power11Count;
  final int ownedBrawlers;
  final String source;
  final String? clubName;
  final String? clubTag;
  final String? updatedAt;

  factory RecoveryProfileSummary.fromJson(
    Map<String, dynamic> json, {
    required String source,
  }) =>
      RecoveryProfileSummary(
        playerTag: (json['playerTag'] as String?) ?? '',
        playerName: (json['playerName'] as String?) ?? '',
        iconId: (json['iconId'] as num?)?.toInt() ?? 28000000,
        avatarUrl: (json['avatarUrl'] as String?) ?? '',
        trophies: (json['trophies'] as num?)?.toInt() ?? 0,
        highestTrophies: (json['highestTrophies'] as num?)?.toInt() ?? 0,
        power11Count: (json['power11Count'] as num?)?.toInt() ?? 0,
        ownedBrawlers: (json['ownedBrawlers'] as num?)?.toInt() ?? 0,
        clubName: json['clubName'] as String?,
        clubTag: json['clubTag'] as String?,
        updatedAt: json['updatedAt'] as String?,
        source: source,
      );
}

class AiChatReplyBundle {
  const AiChatReplyBundle({
    required this.reply,
    required this.thinkingSteps,
    required this.engine,
    required this.toolEvents,
    required this.brawlerRefs,
    required this.widgets,
    required this.clientActions,
  });

  final String reply;
  final List<String> thinkingSteps;
  final String engine;
  final List<ToolEventModel> toolEvents;
  final List<BrawlerInlineRefModel> brawlerRefs;
  final List<ChatWidgetModel> widgets;
  final List<Map<String, dynamic>> clientActions;
}

class BattleLogBundle {
  const BattleLogBundle({required this.entries, this.forensics});
  final List<BattleLogEntryModel> entries;
  final BattleLogForensicsModel? forensics;
}

sealed class AiStreamEvent {
  const AiStreamEvent();
}

class AiStreamThinking extends AiStreamEvent {
  const AiStreamThinking(this.step);
  final String step;
}

class AiStreamToken extends AiStreamEvent {
  const AiStreamToken(this.text);
  final String text;
}

class AiStreamWidgets extends AiStreamEvent {
  const AiStreamWidgets(this.widgets);
  final List<ChatWidgetModel> widgets;
}

class AiStreamDone extends AiStreamEvent {
  const AiStreamDone({
    required this.engine,
    required this.thinkingSteps,
    required this.clientActions,
  });
  final String engine;
  final List<String> thinkingSteps;
  final List<Map<String, dynamic>> clientActions;
}

/// Offline-first repository combining local persistence with the live StarrIQ edge API.
class StarrIqRepository {
  StarrIqRepository({String? apiBaseUrl})
      : apiBaseUrl = (apiBaseUrl ?? StarrAppConfig.apiBaseUrl)
            .trim()
            .replaceAll(RegExp(r'/+$'), '');

  final String apiBaseUrl;

  static const _kLocale = 'starriq_locale';
  static const _kPlayerJson = 'starriq_player_json';
  static const _kResourcesJson = 'starriq_resources_json';
  static const _kHapticsEnabled = 'starriq_haptics_enabled';
  static const _kNotificationsEnabled = 'starriq_notifications_enabled';
  static const _kDeviceId = 'starriq_device_id';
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

  Future<bool> loadNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kNotificationsEnabled) ?? true;
  }

  Future<void> saveNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotificationsEnabled, enabled);
  }

  Future<String> loadOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_kDeviceId);
    if (existing != null && existing.length >= 8) return existing;
    final generated = 'sq_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    await prefs.setString(_kDeviceId, generated);
    return generated;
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

  Future<PlayerProfileModel> fetchPlayer(String rawTag, {bool bypassCache = false}) async {
    final tag = sanitizeTag(rawTag);
    if (!hasConfiguredWorker) {
      throw Exception('WORKER_URL_MISSING');
    }
    final query = bypassCache ? '?force=1' : '';
    final uri = Uri.parse('$apiBaseUrl/api/v1/player/$tag$query');
    final res = await http.get(uri, headers: {
      'Accept': 'application/json',
      'X-StarrIQ-Client': 'flutter-android/1.4.0',
    }).timeout(const Duration(seconds: 15));

    if (res.statusCode != 200) {
      throw Exception('PLAYER_FETCH_${res.statusCode}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final player = PlayerProfileModel.fromJson(json);
    await savePlayer(player);
    return player;
  }

  Future<bool> syncProfileToCloud({
    required String playerTag,
    required String localeCode,
    required bool notificationsEnabled,
  }) async {
    final tag = sanitizeTag(playerTag);
    if (!hasConfiguredWorker || tag.isEmpty) return false;
    try {
      final deviceId = await loadOrCreateDeviceId();
      final res = await http
          .post(
            Uri.parse('$apiBaseUrl/api/v1/profile/sync'),
            headers: {
              'Content-Type': 'application/json',
              'X-StarrIQ-Client': 'flutter-android/1.4.0',
            },
            body: jsonEncode({
              'playerTag': tag,
              'deviceId': deviceId,
              'locale': localeCode,
              'notificationsEnabled': notificationsEnabled,
            }),
          )
          .timeout(const Duration(seconds: 12));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<RecoveryProfileSummary?> lookupRecoveryProfile(String rawTag) async {
    final tag = sanitizeTag(rawTag);
    if (!hasConfiguredWorker || !isValidTag(tag)) return null;
    try {
      final res = await http.get(
        Uri.parse('$apiBaseUrl/api/v1/profile/recover/$tag'),
        headers: {
          'Accept': 'application/json',
          'X-StarrIQ-Client': 'flutter-android/1.4.0',
        },
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      if (decoded['found'] != true || decoded['profile'] is! Map) return null;
      return RecoveryProfileSummary.fromJson(
        Map<String, dynamic>.from(decoded['profile'] as Map),
        source: (decoded['source'] as String?) ?? 'live_preview',
      );
    } catch (_) {
      return null;
    }
  }

  Future<ClubDetailsModel?> fetchClub(String rawClubTag) async {
    final tag = sanitizeTag(rawClubTag);
    if (!hasConfiguredWorker || tag.isEmpty) return null;
    try {
      final res = await http.get(
        Uri.parse('$apiBaseUrl/api/v1/club/$tag'),
        headers: {'Accept': 'application/json', 'X-StarrIQ-Client': 'flutter-android/1.4.0'},
      ).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        return ClubDetailsModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<BattleLogBundle> fetchBattleLogWithForensics(String rawTag, {int tzOffsetMinutes = 210}) async {
    if (!hasConfiguredWorker) return const BattleLogBundle(entries: []);
    final tag = sanitizeTag(rawTag);
    try {
      final res = await http
          .get(Uri.parse('$apiBaseUrl/api/v1/player/$tag/battlelog?tzOffset=$tzOffsetMinutes'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return const BattleLogBundle(entries: []);
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final entries = ((decoded['items'] as List?) ?? const [])
          .map((e) => BattleLogEntryModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final forensics = decoded['forensics'] is Map
          ? BattleLogForensicsModel.fromJson(Map<String, dynamic>.from(decoded['forensics'] as Map))
          : null;
      return BattleLogBundle(entries: entries, forensics: forensics);
    } catch (_) {
      return const BattleLogBundle(entries: []);
    }
  }

  Future<List<BattleLogEntryModel>> fetchBattleLog(String rawTag) async {
    final b = await fetchBattleLogWithForensics(rawTag);
    return b.entries;
  }

  Future<SmartMapAnalysisModel?> analyzeMap({
    required String playerTag,
    required ActiveEventModel event,
    List<String> dislikedBrawlers = const [],
  }) async {
    if (!hasConfiguredWorker) return null;
    try {
      final res = await http
          .post(
            Uri.parse('$apiBaseUrl/api/v1/maps/analyze'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'playerTag': sanitizeTag(playerTag),
              'mapId': event.effectiveMapId,
              'mapName': event.mapName,
              'modeName': event.modeName,
              'dislikedBrawlers': dislikedBrawlers,
            }),
          )
          .timeout(const Duration(seconds: 14));
      if (res.statusCode == 200) {
        return SmartMapAnalysisModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<ShopOfferVerdict?> evaluateShopOfferRemote({
    required double priceGems,
    required Map<String, int> items,
  }) async {
    if (!hasConfiguredWorker) return null;
    try {
      final res = await http
          .post(
            Uri.parse('$apiBaseUrl/api/v1/shop/evaluate'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'priceGems': priceGems, 'items': items}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body) as Map<String, dynamic>;
        return ShopOfferVerdict(
          totalGemValue: (j['totalGemValue'] as num?)?.toDouble() ?? 0,
          effectivePriceGems: (j['effectivePriceGems'] as num?)?.toDouble() ?? priceGems,
          valueMultiplier: (j['valueMultiplier'] as num?)?.toDouble() ?? 0,
          verdictCode: (j['verdictCode'] as String?) ?? 'TRAP_SKIP',
          verdictFa: (j['verdictFa'] as String?) ?? '',
          verdictEn: (j['verdictEn'] as String?) ?? '',
          itemsSummary: ((j['itemsSummary'] as List?) ?? const []).map((e) => e.toString()).toList(),
        );
      }
    } catch (_) {}
    return null;
  }

  Future<LinkInspectionResultModel> inspectLink(String url) async {
    if (!hasConfiguredWorker) {
      throw Exception('WORKER_URL_MISSING');
    }
    final res = await http
        .post(
          Uri.parse('$apiBaseUrl/api/v1/security/inspect-link'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'url': url}),
        )
        .timeout(const Duration(seconds: 16));
    if (res.statusCode != 200) {
      throw Exception('LINK_INSPECT_${res.statusCode}');
    }
    return LinkInspectionResultModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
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

  Future<List<NewsArticleModel>> fetchNews({String? category}) async {
    if (!hasConfiguredWorker) return _fallbackNews();
    try {
      final query = category != null && category.isNotEmpty
          ? '?category=${Uri.encodeQueryComponent(category)}'
          : '';
      final res = await http
          .get(Uri.parse('$apiBaseUrl/api/v1/news$query'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final items = ((decoded['items'] as List?) ?? const [])
            .map((e) =>
                NewsArticleModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (items.isNotEmpty) return items;
      }
    } catch (_) {}
    return _fallbackNews();
  }

  List<NewsArticleModel> _fallbackNews() => const [
        NewsArticleModel(
          id: 's57-brawlidays',
          title: 'Season 57 Brawlidays 2026 & Calendar Rewards',
          titleFa: 'سیزن ۵۷ برالیدیز ۲۰۲۶ و جوایز تقویم زمستانی',
          summary: 'Festive winter tracks, special skins, and daily calendar rewards running through January 7, 2027.',
          summaryFa: 'سیزن برالیدیز با جوایز روزانه تقویم، اسکین‌های ویژه و چالش‌های زمستانی تا ۷ ژانویه ۲۰۲۷ فعال است.',
          category: 'official',
          badgeFa: 'رسمی',
          badgeEn: 'Official',
          sourceName: 'StarrIQ Dispatch',
          url: 'https://supercell.com/brawlstars/en/blog/',
          imageUrl: 'https://cdn.brawlify.com/boxes/regular/5.png',
          publishedAt: '2026-12-03T08:00:00Z',
        ),
        NewsArticleModel(
          id: 's57-balance-meta',
          title: 'December 2026 Meta Shifts: Draco, Hank & Mandy',
          titleFa: 'تغییرات متای دسامبر ۲۰۲۶: Draco، Hank و Mandy',
          summary: 'Balance shifts boosted Hank in Hot Zone, lifted Draco Super output, and elevated Mandy across long-range maps.',
          summaryFa: 'باف‌های جدید Hank را در Hot Zone و Mandy را در مپ‌های باز Bounty و Knockout بسیار قوی‌تر کرده است.',
          category: 'balance',
          badgeFa: 'متا و بالانس',
          badgeEn: 'Balance',
          sourceName: 'Meta Tracker',
          url: 'https://brawlhub.gg/balance-changes/',
          imageUrl: 'https://cdn.brawlify.com/brawlers/borderless/16000065.png',
          publishedAt: '2026-12-24T09:00:00Z',
        ),
      ];

  Future<VisionSyncModel> scanResourcesWithVision({
    required String imageBase64,
    required String imageMimeType,
    required String locale,
  }) async {
    if (!hasConfiguredWorker) {
      throw Exception('WORKER_URL_MISSING');
    }
    final res = await http
        .post(
          Uri.parse('$apiBaseUrl/api/v1/ai/vision-sync'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'imageBase64': imageBase64,
            'imageMimeType': imageMimeType,
            'locale': locale,
          }),
        )
        .timeout(const Duration(seconds: 28));

    if (res.statusCode != 200) {
      throw Exception('VISION_${res.statusCode}');
    }
    return VisionSyncModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<DeepIntelligenceModel?> fetchDeepIntelligence({
    required PlayerProfileModel player,
    required List<BattleLogEntryModel> battleLog,
    required ResourcesModel resources,
  }) async {
    if (!hasConfiguredWorker || player.isDemo) return null;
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
              'resources': resources.toJson(),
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

  Map<String, dynamic> _buildChatPayload({
    required String message,
    required String locale,
    required PlayerProfileModel player,
    required FullAnalysisReport analysis,
    required SeasonModel season,
    required RealHistoryStats historyStats,
    required ResourcesModel resources,
    required CosmeticsVaultModel cosmetics,
    required PersonalMemoryModel memory,
    required List<ChatMessageModel> history,
    required int timezoneOffsetMinutes,
    BrawlerModel? focusedBrawler,
    String? imageBase64,
    String? imageMimeType,
  }) {
    final trWindow = ProgressionData.getWindowForTrophies(player.trophies);
    return {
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
        if (player.club != null) 'clubTag': player.club!.tag,
        if (player.club != null) 'clubName': player.club!.name,
        if (player.rankedCurrentTier.isNotEmpty) 'rankedCurrent': player.rankedCurrentTier,
        if (player.rankedCurrentElo > 0) 'rankedElo': player.rankedCurrentElo,
        if (player.rankedHighestTier.isNotEmpty) 'rankedHighest': player.rankedHighestTier,
        if (player.fameTier.isNotEmpty) 'fameTier': player.fameTier,
        if (player.famePoints > 0) 'famePoints': player.famePoints,
        if (player.prestigeCount > 0) 'prestigeCount': player.prestigeCount,
        'ownedBrawlers': player.ownedBrawlersCount,
        'totalBrawlers': player.totalBrawlersInGame > 0 ? player.totalBrawlersInGame : player.brawlers.length,
        'power11Count': player.power11Count,
        'hyperchargeCount': player.hyperchargeCount,
        'timezoneOffsetMinutes': timezoneOffsetMinutes,
        if (resources.hasValues) 'resources': resources.toJson(),
        if (cosmetics.hasAnyData) 'cosmetics': cosmetics.toJson(),
        if (memory.hasContent) 'personalMemory': memory.toJson(),
        'trophyRoadNext': {
          'target': trWindow.next.trophies,
          'remaining': trWindow.remaining,
          'rewardLabel': locale == 'fa' ? trWindow.next.rewardLabelFa : trWindow.next.rewardLabelEn,
        },
        if (historyStats.totalStoredMatches > 0) 'battleLogSummary': historyStats.toSummaryJson(),
        'powerIndex': analysis.powerIndex.toJson(),
        'topUpgradeCandidates': analysis.upgradePriorities.take(6).map((u) => u.toJson()).toList(),
        'easyPushBrawlers': analysis.milestones.easyPushBrawlers.take(6).map((e) => e.toJson()).toList(),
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
            'ownedStarPowers': focusedBrawler.starPowers.where((s) => s.owned).map((s) => s.name).toList(),
            'missingStarPowers': focusedBrawler.starPowers.where((s) => !s.owned).map((s) => s.name).toList(),
            'ownedGadgets': focusedBrawler.gadgets.where((g) => g.owned).map((g) => g.name).toList(),
            'missingGadgets': focusedBrawler.gadgets.where((g) => !g.owned).map((g) => g.name).toList(),
          },
        'brawlerRosterCompact': player.brawlers
            .map((b) => {
                  'id': b.id,
                  'name': b.name,
                  'power': b.power,
                  'trophies': b.trophies,
                  'highest': b.highestTrophies,
                  'hc': b.hasHypercharge,
                  'streak': b.currentWinStreak,
                  'prestigeLevel': b.prestigeLevel,
                })
            .toList(),
      },
      'history': history
          .where((m) => !m.isError)
          .toList()
          .reversed
          .take(10)
          .toList()
          .reversed
          .map((m) => {'role': m.role, 'content': m.text})
          .toList(),
      if (imageBase64 != null) 'imageBase64': imageBase64,
      if (imageMimeType != null) 'imageMimeType': imageMimeType,
    };
  }

  Future<AiChatReplyBundle> sendAiMessage({
    required String message,
    required String locale,
    required PlayerProfileModel player,
    required FullAnalysisReport analysis,
    required SeasonModel season,
    required RealHistoryStats historyStats,
    required ResourcesModel resources,
    required CosmeticsVaultModel cosmetics,
    required PersonalMemoryModel memory,
    required List<ChatMessageModel> history,
    int timezoneOffsetMinutes = 210,
    BrawlerModel? focusedBrawler,
    String? imageBase64,
    String? imageMimeType,
  }) async {
    if (!hasConfiguredWorker) throw Exception('WORKER_URL_MISSING');
    final payload = _buildChatPayload(
      message: message,
      locale: locale,
      player: player,
      analysis: analysis,
      season: season,
      historyStats: historyStats,
      resources: resources,
      cosmetics: cosmetics,
      memory: memory,
      history: history,
      timezoneOffsetMinutes: timezoneOffsetMinutes,
      focusedBrawler: focusedBrawler,
      imageBase64: imageBase64,
      imageMimeType: imageMimeType,
    );

    final res = await http
        .post(
          Uri.parse('$apiBaseUrl/api/v1/ai/chat'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 42));

    if (res.statusCode != 200) throw Exception('AI_CHAT_${res.statusCode}');
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final rawWidgets = (decoded['widgets'] as List?) ?? const [];
    final widgets = rawWidgets
        .map((e) => e is Map ? ChatWidgetModel.tryParse(Map<String, dynamic>.from(e)) : null)
        .whereType<ChatWidgetModel>()
        .toList();

    return AiChatReplyBundle(
      reply: (decoded['reply'] as String?) ?? '',
      thinkingSteps: ((decoded['thinkingSteps'] as List?) ?? const []).map((e) => e.toString()).toList(),
      engine: (decoded['engine'] as String?) ?? 'StarrIQ Tactical Core',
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

  /// SSE streaming client for `/api/v1/ai/chat/stream` yielding live thinking, token, widget, and done events.
  Stream<AiStreamEvent> sendAiMessageStream({
    required String message,
    required String locale,
    required PlayerProfileModel player,
    required FullAnalysisReport analysis,
    required SeasonModel season,
    required RealHistoryStats historyStats,
    required ResourcesModel resources,
    required CosmeticsVaultModel cosmetics,
    required PersonalMemoryModel memory,
    required List<ChatMessageModel> history,
    int timezoneOffsetMinutes = 210,
    BrawlerModel? focusedBrawler,
    String? imageBase64,
    String? imageMimeType,
  }) async* {
    if (!hasConfiguredWorker) throw Exception('WORKER_URL_MISSING');
    final payload = _buildChatPayload(
      message: message,
      locale: locale,
      player: player,
      analysis: analysis,
      season: season,
      historyStats: historyStats,
      resources: resources,
      cosmetics: cosmetics,
      memory: memory,
      history: history,
      timezoneOffsetMinutes: timezoneOffsetMinutes,
      focusedBrawler: focusedBrawler,
      imageBase64: imageBase64,
      imageMimeType: imageMimeType,
    );

    final client = http.Client();
    try {
      final request = http.Request('POST', Uri.parse('$apiBaseUrl/api/v1/ai/chat/stream'));
      request.headers['Content-Type'] = 'application/json';
      request.headers['Accept'] = 'text/event-stream';
      request.body = jsonEncode(payload);

      final streamed = await client.send(request).timeout(const Duration(seconds: 45));
      if (streamed.statusCode != 200) {
        throw Exception('AI_STREAM_${streamed.statusCode}');
      }

      var currentEvent = '';
      var buffer = '';
      await for (final chunk in streamed.stream.transform(utf8.decoder)) {
        buffer += chunk;
        final lines = buffer.split('\n');
        buffer = lines.removeLast();
        for (final rawLine in lines) {
          final line = rawLine.trimRight();
          if (line.startsWith('event:')) {
            currentEvent = line.substring(6).trim();
          } else if (line.startsWith('data:')) {
            final dataStr = line.substring(5).trim();
            if (dataStr.isEmpty) continue;
            try {
              final data = jsonDecode(dataStr) as Map<String, dynamic>;
              if (currentEvent == 'thinking') {
                final step = (data['step'] as String?) ?? '';
                if (step.isNotEmpty) yield AiStreamThinking(step);
              } else if (currentEvent == 'token') {
                final txt = (data['text'] as String?) ?? '';
                if (txt.isNotEmpty) yield AiStreamToken(txt);
              } else if (currentEvent == 'widgets') {
                final list = ((data['widgets'] as List?) ?? const [])
                    .map((e) => e is Map ? ChatWidgetModel.tryParse(Map<String, dynamic>.from(e)) : null)
                    .whereType<ChatWidgetModel>()
                    .toList();
                if (list.isNotEmpty) yield AiStreamWidgets(list);
              } else if (currentEvent == 'done') {
                yield AiStreamDone(
                  engine: (data['engine'] as String?) ?? 'StarrIQ Tactical Core',
                  thinkingSteps: ((data['thinkingSteps'] as List?) ?? const []).map((e) => e.toString()).toList(),
                  clientActions: ((data['clientActions'] as List?) ?? const [])
                      .map((e) => Map<String, dynamic>.from(e as Map))
                      .toList(),
                );
              }
            } catch (_) {}
          }
        }
      }
    } finally {
      client.close();
    }
  }
}
