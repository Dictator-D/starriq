import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/native/starr_native_bridge.dart';
import '../../core/rust/starriq_engine_bridge.dart';
import '../../core/services/asset_preloader_service.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/chat_store.dart';
import '../../data/repositories/demo_fixtures.dart';
import '../../data/repositories/history_store.dart';
import '../../data/repositories/starriq_repository.dart';
import '../../features/ai_coach/inline_token_parser.dart';

class StarrAppState extends ChangeNotifier {
  StarrAppState({
    required this.repository,
    HistoryStore? historyStore,
    ChatStore? chatStore,
  })  : historyStore = historyStore ?? HistoryStore(),
        chatStore = chatStore ?? ChatStore();

  final StarrIqRepository repository;
  final HistoryStore historyStore;
  final ChatStore chatStore;

  Locale _locale = const Locale('fa');
  bool _initialized = false;
  bool _isConnected = false;
  bool _isSyncing = false;
  bool _hapticsEnabled = true;
  double _displayRefreshRate = 60.0;
  int _activeTab = 0; // 0: Dashboard, 1: Hub, 2: Coach, 3: News, 4: Profile
  int _hubSubTab = 0; // 0: Brawlers, 1: Maps, 2: Starr Road
  int _syncStepIndex = 0;

  PlayerProfileModel? _player;
  ResourcesModel _resources = ResourcesModel.empty;
  PersonalMemoryModel _memory = PersonalMemoryModel.empty;
  FullAnalysisReport? _analysis;
  DeepIntelligenceModel? _deepIntelligence;
  RealHistoryStats _historyStats = RealHistoryStats.empty;
  List<AccountSnapshotRecord> _trophySnapshots = const [];
  List<BattleLogEntryModel> _recentBattles = const [];
  SeasonModel _season = DemoFixtures.sampleSeason();
  List<ActiveEventModel> _activeEvents = const [];
  List<NewsArticleModel> _news = const [];
  bool _isNewsLoading = false;

  BrawlerModel? _focusedBrawlerForAi;
  String? _pendingAiPrompt;
  int? _pendingBrawlerInspectId;
  int? _pendingMapInspectId;
  String? _pendingDashboardSheet; // 'trophy_road' | 'fame' | 'resources'

  bool _isAiTyping = false;
  List<ChatThreadModel> _threads = [];
  String? _activeThreadId;
  final List<ChatMessageModel> _messages = [];

  Locale get locale => _locale;
  bool get isRtl => _locale.languageCode == 'fa';
  bool get initialized => _initialized;
  bool get isConnected => _isConnected && _player != null;
  bool get isSyncing => _isSyncing;
  bool get hapticsEnabled => _hapticsEnabled;
  double get displayRefreshRate => _displayRefreshRate;
  int get activeTab => _activeTab;
  int get hubSubTab => _hubSubTab;
  int get syncStepIndex => _syncStepIndex;

  PlayerProfileModel? get player => _player;
  ResourcesModel get resources => _resources;
  PersonalMemoryModel get memory => _memory;
  FullAnalysisReport? get analysis => _analysis;
  DeepIntelligenceModel? get deepIntelligence => _deepIntelligence;
  RealHistoryStats get historyStats => _historyStats;
  List<AccountSnapshotRecord> get trophySnapshots => _trophySnapshots;
  List<BattleLogEntryModel> get recentBattles => _recentBattles;
  SeasonModel get season => _season;
  List<ActiveEventModel> get activeEvents => _activeEvents;
  List<NewsArticleModel> get news => _news;
  bool get isNewsLoading => _isNewsLoading;
  BrawlerModel? get focusedBrawlerForAi => _focusedBrawlerForAi;
  String? get pendingAiPrompt => _pendingAiPrompt;
  int? get pendingBrawlerInspectId => _pendingBrawlerInspectId;
  int? get pendingMapInspectId => _pendingMapInspectId;
  String? get pendingDashboardSheet => _pendingDashboardSheet;
  bool get isAiTyping => _isAiTyping;
  List<ChatThreadModel> get threads => List.unmodifiable(_threads);
  String? get activeThreadId => _activeThreadId;
  List<ChatMessageModel> get messages => List.unmodifiable(_messages);

  Future<void> bootstrap() async {
    final savedLocale = await repository.loadSavedLocale();
    _locale = Locale(savedLocale);
    _hapticsEnabled = await repository.loadHapticsEnabled();
    StarrNativeBridge.instance.hapticsEnabled = _hapticsEnabled;

    if (_hapticsEnabled) {
      _displayRefreshRate =
          await StarrNativeBridge.instance.enableHighRefreshRate();
    }

    _resources = await repository.loadResources();
    _memory = await chatStore.loadMemory();
    _threads = await chatStore.loadThreads();
    if (_threads.isNotEmpty) {
      _activeThreadId = _threads.first.id;
      _messages
        ..clear()
        ..addAll(_threads.first.messages);
    }

    final cachedPlayer = await repository.loadCachedPlayer();
    if (cachedPlayer != null) {
      _player = cachedPlayer;
      _recomputeAnalysis();
      _isConnected = true;

      if (!cachedPlayer.isDemo) {
        final stored = await historyStore.load(cachedPlayer.tag);
        _trophySnapshots = stored.snapshots;
        _recentBattles = stored.battles;
        _historyStats = historyStore.computeStats(
          snapshots: stored.snapshots,
          battles: stored.battles,
        );
      }
    }

    _initialized = true;
    notifyListeners();

    if (_player != null && !_player!.isDemo && repository.hasConfiguredWorker) {
      unawaited(_refreshLiveExtras());
    } else if (repository.hasConfiguredWorker) {
      unawaited(_loadPublicFeeds());
    } else {
      _news = await repository.fetchNews();
      notifyListeners();
    }
  }

  Future<void> _loadPublicFeeds() async {
    _isNewsLoading = true;
    notifyListeners();
    final results = await Future.wait([
      repository.fetchSeason(),
      repository.fetchActiveEvents(),
      repository.fetchNews(),
    ]);
    _season = results[0] as SeasonModel;
    final events = results[1] as List<ActiveEventModel>;
    if (events.isNotEmpty) {
      _activeEvents = events;
    }
    _news = results[2] as List<NewsArticleModel>;
    _isNewsLoading = false;
    notifyListeners();

    unawaited(
      AssetPreloaderService.preloadEcosystem(
        player: _player,
        events: _activeEvents,
        season: _season,
        news: _news,
      ),
    );
  }

  Future<void> refreshNews({String? category}) async {
    _isNewsLoading = true;
    notifyListeners();
    _news = await repository.fetchNews(category: category);
    _isNewsLoading = false;
    notifyListeners();
  }

  Future<void> _refreshLiveExtras() async {
    final current = _player;
    if (current == null || current.isDemo || !repository.hasConfiguredWorker) return;

    _isNewsLoading = true;
    final results = await Future.wait([
      repository.fetchSeason(),
      repository.fetchActiveEvents(),
      repository.fetchBattleLog(current.tag),
      repository.fetchNews(),
    ]);
    _season = results[0] as SeasonModel;
    final events = results[1] as List<ActiveEventModel>;
    if (events.isNotEmpty) {
      _activeEvents = events;
    }
    final liveBattles = results[2] as List<BattleLogEntryModel>;
    if (liveBattles.isNotEmpty || _recentBattles.isEmpty) {
      _historyStats = await historyStore.recordAndCompute(
        player: current,
        incomingBattles: liveBattles,
      );
      final stored = await historyStore.load(current.tag);
      _trophySnapshots = stored.snapshots;
      _recentBattles = stored.battles;
    }
    _news = results[3] as List<NewsArticleModel>;
    _isNewsLoading = false;

    unawaited(
      AssetPreloaderService.preloadEcosystem(
        player: current,
        events: _activeEvents,
        season: _season,
        news: _news,
      ),
    );

    _deepIntelligence = await repository.fetchDeepIntelligence(
      player: current,
      battleLog: _recentBattles,
      resources: _resources,
    );
    notifyListeners();
  }

  void _recomputeAnalysis() {
    if (_player == null) return;
    _analysis = StarrIqEngineBridge.instance.analyze(_player!, _resources);
  }

  Future<void> setLocale(Locale next) async {
    if (_locale.languageCode == next.languageCode) return;
    _locale = next;
    await repository.saveLocale(next.languageCode);
    notifyListeners();
  }

  Future<void> toggleLocale() async {
    await setLocale(Locale(_locale.languageCode == 'fa' ? 'en' : 'fa'));
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    StarrNativeBridge.instance.hapticsEnabled = value;
    await repository.saveHapticsEnabled(value);
    if (value) {
      _displayRefreshRate =
          await StarrNativeBridge.instance.enableHighRefreshRate();
      StarrNativeBridge.instance.triggerHaptic('light');
    }
    notifyListeners();
  }

  Future<void> saveResources(ResourcesModel updated) async {
    final stamped = updated.copyWith(
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _resources = stamped;
    await repository.saveResources(stamped);
    _recomputeAnalysis();
    StarrNativeBridge.instance.triggerHaptic('success');
    notifyListeners();
  }

  Future<VisionSyncModel?> scanResourcesFromScreenshot(
    OptimizedScreenshotResult image,
  ) async {
    final result = await repository.scanResourcesWithVision(
      imageBase64: image.base64,
      imageMimeType: image.mimeType,
      locale: _locale.languageCode,
    );
    final merged = ResourcesModel(
      gems: result.gems ?? _resources.gems,
      coins: result.coins ?? _resources.coins,
      powerPoints: result.powerPoints ?? _resources.powerPoints,
      bling: result.bling ?? _resources.bling,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    await saveResources(merged);
    return result;
  }

  Future<void> savePersonalMemory(PersonalMemoryModel updated) async {
    _memory = updated;
    await chatStore.saveMemory(updated);
    StarrNativeBridge.instance.triggerHaptic('success');
    notifyListeners();
  }

  void setTab(int index) {
    if (index < 0 || index > 4) return;
    _activeTab = index;
    notifyListeners();
  }

  void setHubSubTab(int subIndex) {
    if (subIndex < 0 || subIndex > 2) return;
    _hubSubTab = subIndex;
    _activeTab = 1;
    notifyListeners();
  }

  /// Centralized 12-route deep navigation controller for inline Coach tokens & actions.
  void navigateToRoute(String rawRoute) {
    final route = rawRoute.trim();
    if (route.startsWith('brawler_detail:')) {
      final idStr = route.split(':').last;
      final id = int.tryParse(idStr);
      if (id != null) {
        _pendingBrawlerInspectId = id;
      }
      _hubSubTab = 0;
      _activeTab = 1;
      notifyListeners();
      return;
    }
    if (route.startsWith('map_detail:')) {
      final idStr = route.split(':').last;
      final id = int.tryParse(idStr);
      if (id != null) {
        _pendingMapInspectId = id;
      }
      _hubSubTab = 1;
      _activeTab = 1;
      notifyListeners();
      return;
    }

    switch (route) {
      case 'dashboard':
        _activeTab = 0;
      case 'brawlers':
        _hubSubTab = 0;
        _activeTab = 1;
      case 'maps':
        _hubSubTab = 1;
        _activeTab = 1;
      case 'starr_road':
        _hubSubTab = 2;
        _activeTab = 1;
      case 'trophy_road':
        _pendingDashboardSheet = 'trophy_road';
        _activeTab = 0;
      case 'fame':
        _pendingDashboardSheet = 'fame';
        _activeTab = 0;
      case 'resources':
        _pendingDashboardSheet = 'resources';
        _activeTab = 0;
      case 'ai_coach':
        _activeTab = 2;
      case 'news':
      case 'season':
        _activeTab = 3;
      case 'profile':
      case 'settings':
        _activeTab = 4;
      default:
        _activeTab = 0;
    }
    StarrNativeBridge.instance.triggerHaptic('light');
    notifyListeners();
  }

  void clearPendingBrawlerInspect() {
    _pendingBrawlerInspectId = null;
  }

  void clearPendingMapInspect() {
    _pendingMapInspectId = null;
  }

  String? consumePendingDashboardSheet() {
    final s = _pendingDashboardSheet;
    _pendingDashboardSheet = null;
    return s;
  }

  void openAiCoachWithPrompt({String? prompt, BrawlerModel? brawler}) {
    _focusedBrawlerForAi = brawler;
    _pendingAiPrompt = prompt;
    _activeTab = 2;
    notifyListeners();
  }

  String? consumePendingAiPrompt() {
    final p = _pendingAiPrompt;
    _pendingAiPrompt = null;
    return p;
  }

  void clearFocusedBrawler() {
    _focusedBrawlerForAi = null;
    notifyListeners();
  }

  void openBrawlerByName(String name) {
    final p = _player;
    if (p == null) return;
    final match = p.brawlers.where(
      (b) => b.name.toLowerCase() == name.trim().toLowerCase(),
    );
    if (match.isNotEmpty) {
      navigateToRoute('brawler_detail:${match.first.id}');
    } else {
      navigateToRoute('brawlers');
    }
  }

  void openMapByName(String mapName) {
    final match = _activeEvents.where(
      (e) => e.mapName.toLowerCase() == mapName.trim().toLowerCase(),
    );
    if (match.isNotEmpty) {
      navigateToRoute('map_detail:${match.first.slotId}');
    } else {
      navigateToRoute('maps');
    }
  }

  Future<void> _persistActiveThread() async {
    if (_messages.isEmpty) return;
    final now = DateTime.now();
    final threadId = _activeThreadId ?? 't_${now.microsecondsSinceEpoch}';
    _activeThreadId = threadId;

    final firstUser = _messages.firstWhere(
      (m) => m.role == 'user',
      orElse: () => _messages.first,
    );
    final rawTitle = InlineTokenParser.toPlainPreview(firstUser.text);
    final title = rawTitle.length > 42 ? '${rawTitle.substring(0, 42)}…' : rawTitle;

    final updatedThread = ChatThreadModel(
      id: threadId,
      title: title.isEmpty ? (isRtl ? 'گفتگوی جدید' : 'New chat') : title,
      updatedAt: now,
      messages: List<ChatMessageModel>.from(_messages),
    );
    _threads.removeWhere((t) => t.id == threadId);
    _threads.insert(0, updatedThread);
    await chatStore.saveThreads(_threads);
  }

  void startNewThread() {
    _activeThreadId = null;
    _messages.clear();
    _focusedBrawlerForAi = null;
    StarrNativeBridge.instance.triggerHaptic('light');
    notifyListeners();
  }

  void selectThread(String threadId) {
    final found = _threads.where((t) => t.id == threadId);
    if (found.isEmpty) return;
    final thread = found.first;
    _activeThreadId = thread.id;
    _messages
      ..clear()
      ..addAll(thread.messages);
    notifyListeners();
  }

  Future<void> deleteThread(String threadId) async {
    _threads.removeWhere((t) => t.id == threadId);
    await chatStore.saveThreads(_threads);
    if (_activeThreadId == threadId) {
      _activeThreadId = null;
      _messages.clear();
    }
    notifyListeners();
  }

  Future<String?> connectWithTag(String rawTag) async {
    final sanitized = StarrIqRepository.sanitizeTag(rawTag);
    if (!StarrIqRepository.isValidTag(sanitized)) {
      return isRtl ? 'تگ بازیکن نامعتبر است.' : 'Invalid player tag.';
    }

    _isSyncing = true;
    _syncStepIndex = 0;
    notifyListeners();

    try {
      if (!repository.hasConfiguredWorker) {
        _isSyncing = false;
        notifyListeners();
        return isRtl
            ? 'آدرس سرویس متصل نیست.'
            : 'Live service endpoint is unavailable.';
      }

      final fetched = await repository.fetchPlayer(sanitized);
      _syncStepIndex = 1;
      notifyListeners();

      _player = fetched;
      _recomputeAnalysis();

      final liveBattles = await repository.fetchBattleLog(sanitized);
      _historyStats = await historyStore.recordAndCompute(
        player: fetched,
        incomingBattles: liveBattles,
      );
      final stored = await historyStore.load(fetched.tag);
      _trophySnapshots = stored.snapshots;
      _recentBattles = stored.battles;

      _syncStepIndex = 2;
      notifyListeners();

      _isConnected = true;
      _activeTab = 0;
      _isSyncing = false;
      StarrNativeBridge.instance.triggerHaptic('success');
      notifyListeners();
      unawaited(_refreshLiveExtras());
      return null;
    } catch (err) {
      _isSyncing = false;
      StarrNativeBridge.instance.triggerHaptic('error');
      notifyListeners();
      return err.toString().contains('404')
          ? (isRtl ? 'اکانتی با این تگ پیدا نشد.' : 'Player tag not found.')
          : (isRtl
              ? 'خطا در دریافت آمار زنده. اتصال اینترنت یا تگ را بررسی کنید.'
              : 'Could not load live stats. Please check your connection or tag.');
    }
  }

  Future<void> enterDemoMode() async {
    _isSyncing = true;
    _syncStepIndex = 0;
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 220));
    _player = DemoFixtures.samplePlayer();
    _syncStepIndex = 1;
    notifyListeners();

    _recomputeAnalysis();
    _historyStats = RealHistoryStats.empty;
    _trophySnapshots = const [];
    _recentBattles = const [];
    _deepIntelligence = DemoFixtures.sampleDeepIntelligence();
    _activeEvents = DemoFixtures.sampleEvents();
    _news = await repository.fetchNews();
    await repository.savePlayer(_player!);

    _syncStepIndex = 2;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 160));

    _isConnected = true;
    _isSyncing = false;
    _activeTab = 0;
    StarrNativeBridge.instance.triggerHaptic('success');
    notifyListeners();

    unawaited(
      AssetPreloaderService.preloadEcosystem(
        player: _player,
        events: _activeEvents,
        season: _season,
        news: _news,
      ),
    );
  }

  Future<void> refreshAccount() async {
    if (_player == null || _isSyncing) return;
    _isSyncing = true;
    notifyListeners();
    try {
      if (repository.hasConfiguredWorker && !_player!.isDemo) {
        final fetched = await repository.fetchPlayer(_player!.tag);
        _player = fetched;
        _recomputeAnalysis();
        await _refreshLiveExtras();
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 350));
        _recomputeAnalysis();
      }
      StarrNativeBridge.instance.triggerHaptic('success');
    } catch (_) {
      StarrNativeBridge.instance.triggerHaptic('error');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  void clearChat() {
    startNewThread();
  }

  void disconnectToOnboarding() {
    _isConnected = false;
    _activeTab = 0;
    _hubSubTab = 0;
    _messages.clear();
    _activeThreadId = null;
    notifyListeners();
  }

  Future<void> clearAllCache() async {
    if (_player != null) {
      await historyStore.clear(_player!.tag);
    }
    await repository.clearCache();
    await AssetPreloaderService.clearCache();
    _recentBattles = const [];
    _trophySnapshots = const [];
    _historyStats = RealHistoryStats.empty;
    notifyListeners();
  }

  Future<void> sendChatMessage({
    required String text,
    OptimizedScreenshotResult? attachment,
  }) async {
    if ((text.trim().isEmpty && attachment == null) || _player == null) return;
    _recomputeAnalysis();

    final userMsg = ChatMessageModel(
      id: 'u_${DateTime.now().microsecondsSinceEpoch}',
      role: 'user',
      text: text.trim().isEmpty
          ? (isRtl
              ? 'این اسکرین‌شات را بررسی کن.'
              : 'Analyze this screenshot against my account.')
          : text.trim(),
      createdAt: DateTime.now(),
      imageBase64: attachment?.base64,
    );
    _messages.add(userMsg);
    _isAiTyping = true;
    notifyListeners();

    try {
      if (!repository.hasConfiguredWorker || _player!.isDemo) {
        await Future<void>.delayed(const Duration(milliseconds: 450));
        final top = _player!.brawlers.isNotEmpty ? _player!.brawlers.first : null;
        final previewWidgets = <ChatWidgetModel>[
          if (top != null)
            BrawlerCardChatWidget(
              brawlerId: top.id,
              name: top.name,
              portraitUrl: top.portraitUrl,
              power: top.power,
              trophies: top.trophies,
              highestTrophies: top.highestTrophies,
              priorityBadge: top.power < 11 ? 'P${top.power} -> 11' : 'MAX',
              starPower: top.starPowers.isNotEmpty ? top.starPowers.first.name : '-',
              gadget: top.gadgets.isNotEmpty ? top.gadgets.first.name : '-',
              gears: top.gears.take(2).map((g) => g.name).toList(),
              reason: isRtl
                  ? 'نمونه نمایشی آفلاین. با اتصال پلیر آیدی خودت تحلیل زنده دریافت کن.'
                  : 'Offline preview card. Connect your Player Tag for live analysis.',
            ),
        ];
        _messages.add(
          ChatMessageModel(
            id: 'a_${DateTime.now().microsecondsSinceEpoch}',
            role: 'assistant',
            text: isRtl
                ? 'این یک پیش‌نمایش است. برای تحلیل کامل، از [[action:settings|تنظیمات]] اکانت واقعی خودت را وصل کن.'
                : 'Preview reply. Connect your real account in [[action:settings|Settings]] for live tactical coaching.',
            createdAt: DateTime.now(),
            thinkingSteps: isRtl
                ? const ['بررسی داده‌های پیش‌نمایش...', 'چیدمان کارت نمونه...']
                : const ['Scanning preview roster...', 'Building sample card...'],
            widgets: previewWidgets,
          ),
        );
      } else {
        final reply = await repository.sendAiMessage(
          message: userMsg.text,
          locale: _locale.languageCode,
          player: _player!,
          analysis: _analysis!,
          season: _season,
          historyStats: _historyStats,
          resources: _resources,
          memory: _memory,
          history: _messages,
          focusedBrawler: _focusedBrawlerForAi,
          imageBase64: attachment?.base64,
          imageMimeType: attachment?.mimeType,
        );

        _messages.add(
          ChatMessageModel(
            id: 'a_${DateTime.now().microsecondsSinceEpoch}',
            role: 'assistant',
            text: reply.reply,
            createdAt: DateTime.now(),
            thinkingSteps: reply.thinkingSteps,
            toolEvents: reply.toolEvents,
            brawlerRefs: reply.brawlerRefs,
            widgets: reply.widgets,
          ),
        );

        for (final action in reply.clientActions) {
          final type = action['type'];
          if (type == 'refresh_player') {
            unawaited(refreshAccount());
          }
          // Inline [[action:route|label]] buttons let the user trigger navigation cleanly
        }
      }
      await _persistActiveThread();
      StarrNativeBridge.instance.triggerHaptic('light');
    } catch (_) {
      _messages.add(
        ChatMessageModel(
          id: 'e_${DateTime.now().microsecondsSinceEpoch}',
          role: 'assistant',
          text: isRtl
              ? 'ارتباط با StarrIQ برقرار نشد. لطفاً دوباره تلاش کنید.'
              : 'Could not reach StarrIQ right now. Please try again.',
          createdAt: DateTime.now(),
          isError: true,
        ),
      );
      StarrNativeBridge.instance.triggerHaptic('error');
    } finally {
      _isAiTyping = false;
      notifyListeners();
    }
  }
}
