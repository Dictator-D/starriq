import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/native/starr_native_bridge.dart';
import '../../core/rust/starriq_engine_bridge.dart';
import '../../core/services/asset_preloader_service.dart';
import '../../core/services/push_service.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/chat_store.dart';
import '../../data/repositories/cosmetics_store.dart';
import '../../data/repositories/demo_fixtures.dart';
import '../../data/repositories/history_store.dart';
import '../../data/repositories/map_analysis_cache.dart';
import '../../data/repositories/starriq_repository.dart';
import '../../features/ai_coach/inline_token_parser.dart';

class StarrAppState extends ChangeNotifier {
  StarrAppState({
    required this.repository,
    HistoryStore? historyStore,
    ChatStore? chatStore,
    CosmeticsStore? cosmeticsStore,
    MapAnalysisCache? mapAnalysisCache,
  })  : historyStore = historyStore ?? HistoryStore(),
        chatStore = chatStore ?? ChatStore(),
        cosmeticsStore = cosmeticsStore ?? CosmeticsStore(),
        mapAnalysisCache = mapAnalysisCache ?? MapAnalysisCache();

  final StarrIqRepository repository;
  final HistoryStore historyStore;
  final ChatStore chatStore;
  final CosmeticsStore cosmeticsStore;
  final MapAnalysisCache mapAnalysisCache;

  Locale _locale = const Locale('fa');
  bool _isLightMode = false;
  bool _initialized = false;
  bool _isConnected = false;
  bool _isSyncing = false;
  bool _hapticsEnabled = true;
  bool _notificationsEnabled = true;
  bool _isXiaomiDevice = false;
  double _displayRefreshRate = 60.0;
  int _activeTab = 0; // 0: Dashboard, 1: Hub, 2: Coach, 3: News, 4: Profile
  int _hubSubTab = 0; // 0: Brawlers, 1: Maps, 2: Brawler Blast
  int _syncStepIndex = 0;

  PlayerProfileModel? _player;
  ClubDetailsModel? _clubDetails;
  BattleLogForensicsModel? _forensics;
  ResourcesModel _resources = ResourcesModel.empty;
  CosmeticsVaultModel _cosmetics = CosmeticsVaultModel.empty;
  RecordsVaultModel _records = RecordsVaultModel.empty;
  ExportPreferencesModel _exportPrefs = ExportPreferencesModel.defaults;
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
  DateTime? _lastSilentSyncAt;

  BrawlerModel? _focusedBrawlerForAi;
  String? _pendingAiPrompt;
  int? _pendingBrawlerInspectId;
  int? _pendingMapInspectId;
  String? _pendingDashboardSheet; // 'trophy_road' | 'fame' | 'records' | 'prestige' | 'resources' | 'cosmetics' | 'shop_roi' | 'club'
  String? _pendingPushRoute; // 'stats' | 'export_studio' | 'scam_shield'
  String? _pendingProfileSheet; // 'memory'
  ProgressAlertEventModel? _pendingProgressAlert;

  bool _isAiTyping = false;
  List<String> _liveThinkingSteps = const [];
  List<ChatThreadModel> _threads = [];
  String? _activeThreadId;
  final List<ChatMessageModel> _messages = [];

  Locale get locale => _locale;
  bool get isRtl => _locale.languageCode == 'fa';
  bool get isLightMode => _isLightMode;
  bool get initialized => _initialized;
  bool get isConnected => _isConnected && _player != null;
  bool get isSyncing => _isSyncing;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get isXiaomiDevice => _isXiaomiDevice;
  double get displayRefreshRate => _displayRefreshRate;
  int get activeTab => _activeTab;
  int get hubSubTab => _hubSubTab;
  int get syncStepIndex => _syncStepIndex;

  PlayerProfileModel? get player => _player;
  ClubDetailsModel? get clubDetails => _clubDetails;
  BattleLogForensicsModel? get forensics => _forensics;
  ResourcesModel get resources => _resources;
  CosmeticsVaultModel get cosmetics => _cosmetics;
  RecordsVaultModel get records => _records;
  ExportPreferencesModel get exportPrefs => _exportPrefs;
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
  List<String> get liveThinkingSteps => _liveThinkingSteps;
  List<ChatThreadModel> get threads => List.unmodifiable(_threads);
  String? get activeThreadId => _activeThreadId;
  List<ChatMessageModel> get messages => List.unmodifiable(_messages);

  ProgressAlertEventModel? consumePendingProgressAlert() {
    final a = _pendingProgressAlert;
    _pendingProgressAlert = null;
    return a;
  }

  String? consumePendingProfileSheet() {
    final s = _pendingProfileSheet;
    _pendingProfileSheet = null;
    return s;
  }

  int get _tzOffsetMinutes => DateTime.now().timeZoneOffset.inMinutes;

  Future<void> bootstrap() async {
    final savedLocale = await repository.loadSavedLocale();
    _locale = Locale(savedLocale);
    _isLightMode = await cosmeticsStore.loadLightMode();
    _hapticsEnabled = await repository.loadHapticsEnabled();
    _notificationsEnabled = await repository.loadNotificationsEnabled();
    StarrNativeBridge.instance.hapticsEnabled = _hapticsEnabled;

    if (_hapticsEnabled) {
      _displayRefreshRate = await StarrNativeBridge.instance.enableHighRefreshRate();
    }
    final devInfo = await StarrNativeBridge.instance.getDeviceInfo();
    if (devInfo != null) {
      _isXiaomiDevice = devInfo.isXiaomiFamily;
    }

    await PushService.instance.initialize(
      onRoute: (route) => navigateToRoute(route),
    );

    _resources = await repository.loadResources();
    _cosmetics = await cosmeticsStore.loadCosmetics();
    _records = await cosmeticsStore.loadRecords();
    _exportPrefs = await cosmeticsStore.loadExportPrefs();
    _memory = await chatStore.loadMemory();
    _threads = await chatStore.loadThreads();
    if (_threads.isNotEmpty) {
      _activeThreadId = _threads.first.id;
      _messages
        ..clear()
        ..addAll(_threads.first.messages);
    }

    final cachedPlayer = await repository.loadCachedPlayer();
    if (cachedPlayer != null && !cachedPlayer.isDemo) {
      _player = cachedPlayer;
      _recomputeAnalysis();
      _isConnected = true;

      unawaited(PushService.instance.bindPlayerTag(cachedPlayer.tag));

      final stored = await historyStore.load(cachedPlayer.tag);
      _trophySnapshots = stored.snapshots;
      _recentBattles = stored.battles;
      _historyStats = historyStore.computeStats(
        snapshots: stored.snapshots,
        battles: stored.battles,
      );
    }

    _initialized = true;
    notifyListeners();

    if (_player != null && repository.hasConfiguredWorker) {
      // Immediately perform a live bypass-cache refresh on app launch so Prestige
      // changes (e.g. a brawler hitting Prestige 1 while closed) surface instantly!
      unawaited(refreshAccount(silent: true, bypassCache: true));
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
    if (events.isNotEmpty) _activeEvents = events;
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
    if (current == null || !repository.hasConfiguredWorker) return;

    _isNewsLoading = true;
    final clubTag = current.club?.tag ?? '';
    final results = await Future.wait([
      repository.fetchSeason(),
      repository.fetchActiveEvents(),
      repository.fetchBattleLogWithForensics(
        current.tag,
        tzOffsetMinutes: _tzOffsetMinutes,
      ),
      repository.fetchNews(),
      if (clubTag.isNotEmpty) repository.fetchClub(clubTag) else Future.value(null),
    ]);

    _season = results[0] as SeasonModel;
    final events = results[1] as List<ActiveEventModel>;
    if (events.isNotEmpty) _activeEvents = events;

    final blogBundle = results[2] as BattleLogBundle;
    _forensics = blogBundle.forensics;
    if (blogBundle.entries.isNotEmpty || _recentBattles.isEmpty) {
      _historyStats = await historyStore.recordAndCompute(
        player: current,
        incomingBattles: blogBundle.entries,
      );
      final stored = await historyStore.load(current.tag);
      _trophySnapshots = stored.snapshots;
      _recentBattles = stored.battles;
    }

    _news = results[3] as List<NewsArticleModel>;
    final club = results[4] as ClubDetailsModel?;
    if (club != null) _clubDetails = club;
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

  Future<void> setLightMode(bool enabled) async {
    if (_isLightMode == enabled) return;
    _isLightMode = enabled;
    await cosmeticsStore.saveLightMode(enabled);
    StarrNativeBridge.instance.triggerHaptic('light');
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    StarrNativeBridge.instance.hapticsEnabled = value;
    await repository.saveHapticsEnabled(value);
    if (value) {
      _displayRefreshRate = await StarrNativeBridge.instance.enableHighRefreshRate();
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

  Future<void> saveCosmetics(CosmeticsVaultModel updated) async {
    _cosmetics = updated;
    await cosmeticsStore.saveCosmetics(updated);
    StarrNativeBridge.instance.triggerHaptic('success');
    notifyListeners();
  }

  Future<void> saveRecords(RecordsVaultModel updated) async {
    final stamped = updated.copyWith(
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _records = stamped;
    await cosmeticsStore.saveRecords(stamped);
    StarrNativeBridge.instance.triggerHaptic('success');
    notifyListeners();
  }

  Future<void> saveExportPrefs(ExportPreferencesModel updated) async {
    _exportPrefs = updated;
    await cosmeticsStore.saveExportPrefs(updated);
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

  /// Atomically applies user-approved mutations proposed by the Coach.
  Future<void> applyStateMutation(String messageId, StateMutationChatWidget card) async {
    var nextRes = _resources;
    var nextCos = _cosmetics;
    var nextExp = _exportPrefs;
    var nextMem = _memory;
    var resDirty = false;
    var cosDirty = false;
    var expDirty = false;
    var memDirty = false;

    int asInt(dynamic v) => v is num ? v.toInt() : (int.tryParse('$v'.replaceAll(',', '')) ?? 0);
    bool asBool(dynamic v) {
      if (v is bool) return v;
      final s = '$v'.toLowerCase().trim();
      return s == 'true' || s == '1' || s == 'yes' || s == 'on';
    }

    for (final m in card.mutations) {
      switch (m.domain) {
        case 'resources':
          resDirty = true;
          if (m.key == 'coins') nextRes = nextRes.copyWith(coins: asInt(m.value));
          if (m.key == 'gems') nextRes = nextRes.copyWith(gems: asInt(m.value));
          if (m.key == 'powerPoints') nextRes = nextRes.copyWith(powerPoints: asInt(m.value));
          if (m.key == 'bling') nextRes = nextRes.copyWith(bling: asInt(m.value));
        case 'cosmetics':
        case 'profile':
          cosDirty = true;
          if (m.key == 'accountCreationYear') nextCos = nextCos.copyWith(accountCreationYear: asInt(m.value));
          if (m.key == 'rareSkins') nextCos = nextCos.copyWith(rareSkins: asInt(m.value));
          if (m.key == 'superRareSkins') nextCos = nextCos.copyWith(superRareSkins: asInt(m.value));
          if (m.key == 'epicSkins') nextCos = nextCos.copyWith(epicSkins: asInt(m.value));
          if (m.key == 'mythicSkins') nextCos = nextCos.copyWith(mythicSkins: asInt(m.value));
          if (m.key == 'legendarySkins') nextCos = nextCos.copyWith(legendarySkins: asInt(m.value));
          if (m.key == 'hyperchargeSkins') nextCos = nextCos.copyWith(hyperchargeSkins: asInt(m.value));
          if (m.key == 'sprays') nextCos = nextCos.copyWith(sprays: asInt(m.value));
          if (m.key == 'pins') nextCos = nextCos.copyWith(pins: asInt(m.value));
          if (m.key == 'profileIcons') nextCos = nextCos.copyWith(profileIcons: asInt(m.value));
        case 'export_toggle':
          expDirty = true;
          if (m.key == 'showSkins') nextExp = nextExp.copyWith(showSkins: asBool(m.value));
          if (m.key == 'showCosmetics') nextExp = nextExp.copyWith(showCosmetics: asBool(m.value));
          if (m.key == 'showClub') nextExp = nextExp.copyWith(showClub: asBool(m.value));
          if (m.key == 'showFame') nextExp = nextExp.copyWith(showFame: asBool(m.value));
          if (m.key == 'showRanked') nextExp = nextExp.copyWith(showRanked: asBool(m.value));
          if (m.key == 'showPrestige') nextExp = nextExp.copyWith(showPrestige: asBool(m.value));
          if (m.key == 'showCreationYear') nextExp = nextExp.copyWith(showCreationYear: asBool(m.value));
        case 'memory':
          memDirty = true;
          if (m.key == 'pushGoal') nextMem = nextMem.copyWith(pushGoal: '${m.value}');
          if (m.key == 'aiTone') nextMem = nextMem.copyWith(aiTone: '${m.value}');
          if (m.key == 'notes') nextMem = nextMem.copyWith(notes: '${m.value}');
          if (m.key == 'dislikedBrawlers') {
            final list = '${m.value}'.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
            nextMem = nextMem.copyWith(dislikedBrawlers: list);
          }
        case 'settings':
          if (m.key == 'lightMode' || m.key == 'isLightMode') await setLightMode(asBool(m.value));
          if (m.key == 'hapticsEnabled') await setHapticsEnabled(asBool(m.value));
          if (m.key == 'locale') await setLocale(Locale('${m.value}' == 'en' ? 'en' : 'fa'));
      }
    }

    if (resDirty) await saveResources(nextRes);
    if (cosDirty) await saveCosmetics(nextCos);
    if (expDirty) await saveExportPrefs(nextExp);
    if (memDirty) await savePersonalMemory(nextMem);

    // Mark the card applied inside the thread message
    final idx = _messages.indexWhere((m) => m.id == messageId);
    if (idx != -1) {
      final old = _messages[idx];
      final updatedWidgets = old.widgets.map((w) {
        if (w is StateMutationChatWidget && w.title == card.title) {
          return StateMutationChatWidget(title: w.title, mutations: w.mutations, applied: true);
        }
        return w;
      }).toList();
      _messages[idx] = ChatMessageModel(
        id: old.id,
        role: old.role,
        text: old.text,
        createdAt: old.createdAt,
        thinkingSteps: old.thinkingSteps,
        toolEvents: old.toolEvents,
        brawlerRefs: old.brawlerRefs,
        widgets: updatedWidgets,
        isError: old.isError,
      );
      await _persistActiveThread();
    }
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

  void requestPushRoute(String route) {
    _pendingPushRoute = route;
    notifyListeners();
  }

  String? consumePendingPushRoute() {
    final r = _pendingPushRoute;
    _pendingPushRoute = null;
    return r;
  }

  void navigateToRoute(String rawRoute) {
    final route = ActionLabelResolver.normalizeRoute(rawRoute);
    if (route.startsWith('brawler_detail:')) {
      final id = int.tryParse(route.split(':').last);
      if (id != null) _pendingBrawlerInspectId = id;
      _hubSubTab = 0;
      _activeTab = 1;
      notifyListeners();
      return;
    }
    if (route.startsWith('map_detail:')) {
      final id = int.tryParse(route.split(':').last);
      if (id != null) _pendingMapInspectId = id;
      _hubSubTab = 1;
      _activeTab = 1;
      notifyListeners();
      return;
    }

    switch (route) {
      case 'dashboard':
        _activeTab = 0;
      case 'stats':
        _pendingPushRoute = 'stats';
      case 'export_studio':
        _pendingPushRoute = 'export_studio';
      case 'scam_shield':
        _pendingPushRoute = 'scam_shield';
      case 'brawlers':
        _hubSubTab = 0;
        _activeTab = 1;
      case 'maps':
        _hubSubTab = 1;
        _activeTab = 1;
      case 'brawler_blast':
        _hubSubTab = 2;
        _activeTab = 1;
      case 'trophy_road':
        _pendingDashboardSheet = 'trophy_road';
        _activeTab = 0;
      case 'fame':
        _pendingDashboardSheet = 'fame';
        _activeTab = 0;
      case 'records':
        _pendingDashboardSheet = 'records';
        _activeTab = 0;
      case 'prestige':
        _pendingDashboardSheet = 'prestige';
        _activeTab = 0;
      case 'resources':
        _pendingDashboardSheet = 'resources';
        _activeTab = 0;
      case 'cosmetics':
        _pendingDashboardSheet = 'cosmetics';
        _activeTab = 0;
      case 'shop_roi':
        _pendingDashboardSheet = 'shop_roi';
        _activeTab = 0;
      case 'club':
        _pendingDashboardSheet = 'club';
        _activeTab = 0;
      case 'ai_coach':
        _activeTab = 2;
      case 'news':
        _activeTab = 3;
      case 'memory':
        _pendingProfileSheet = 'memory';
        _activeTab = 4;
      case 'profile':
      case 'settings':
        _activeTab = 4;
      default:
        _activeTab = 0;
    }
    StarrNativeBridge.instance.triggerHaptic('light');
    notifyListeners();
  }

  void clearPendingBrawlerInspect() => _pendingBrawlerInspectId = null;
  void clearPendingMapInspect() => _pendingMapInspectId = null;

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
        return isRtl ? 'آدرس سرویس متصل نیست.' : 'Live service endpoint is unavailable.';
      }

      final fetched = await repository.fetchPlayer(sanitized);
      _syncStepIndex = 1;
      notifyListeners();

      _player = fetched;
      _recomputeAnalysis();

      final blogBundle = await repository.fetchBattleLogWithForensics(
        sanitized,
        tzOffsetMinutes: _tzOffsetMinutes,
      );
      _forensics = blogBundle.forensics;
      _historyStats = await historyStore.recordAndCompute(
        player: fetched,
        incomingBattles: blogBundle.entries,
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
      if (_notificationsEnabled) {
        unawaited(
          PushService.instance.requestPermissionGracefully().then(
                (_) => PushService.instance.bindPlayerTag(fetched.tag),
              ),
        );
      }
      unawaited(
        repository.syncProfileToCloud(
          playerTag: fetched.tag,
          localeCode: _locale.languageCode,
          notificationsEnabled: _notificationsEnabled,
        ),
      );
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

  Future<RecoveryProfileSummary?> lookupRecovery(String rawTag) {
    return repository.lookupRecoveryProfile(rawTag);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    await repository.saveNotificationsEnabled(enabled);
    await PushService.instance.setOptIn(enabled);
    if (_player != null) {
      unawaited(
        repository.syncProfileToCloud(
          playerTag: _player!.tag,
          localeCode: _locale.languageCode,
          notificationsEnabled: enabled,
        ),
      );
    }
    notifyListeners();
  }

  List<ProgressAlertEventModel> _diffLocalProgress(
    PlayerProfileModel prev,
    PlayerProfileModel next,
  ) {
    final events = <ProgressAlertEventModel>[];
    final prevById = {for (final b in prev.brawlers) b.id: b};

    for (final b in next.brawlers) {
      final old = prevById[b.id];
      if (old == null) continue;
      final oldP = old.prestigeLevel > (old.trophies ~/ 1000) ? old.prestigeLevel : (old.trophies ~/ 1000);
      final newP = b.prestigeLevel > (b.trophies ~/ 1000) ? b.prestigeLevel : (b.trophies ~/ 1000);
      if (newP > oldP) {
        final lvlFa = StarrFormatters.toLocalizedDigits('$newP', isFa: true);
        events.add(
          ProgressAlertEventModel(
            kind: 'prestige_up',
            titleFa: 'پرستیژ جدید برای ${b.name}!',
            titleEn: 'New Prestige on ${b.name}!',
            bodyFa: '${b.name} به پرستیژ $lvlFa رسید (${StarrFormatters.formatInt(b.trophies, isFa: true)} کاپ).',
            bodyEn: '${b.name} reached Prestige $newP (${StarrFormatters.formatInt(b.trophies)} trophies)!',
            route: 'brawler_detail:${b.id}',
            brawlerId: b.id,
            brawlerName: b.name,
            newLevel: newP,
          ),
        );
      } else if (b.power >= 11 && old.power < 11) {
        events.add(
          ProgressAlertEventModel(
            kind: 'new_l11',
            titleFa: '${b.name} به لول ۱۱ رسید!',
            titleEn: '${b.name} hit Level 11!',
            bodyFa: 'ارتقای ${b.name} به لول ۱۱ روی اکانتت ثبت شد.',
            bodyEn: '${b.name} is now Level 11 on your account.',
            route: 'brawler_detail:${b.id}',
            brawlerId: b.id,
            brawlerName: b.name,
            newLevel: 11,
          ),
        );
      }
    }
    if (events.isEmpty && next.prestigeCount > prev.prestigeCount) {
      events.add(
        ProgressAlertEventModel(
          kind: 'new_prestige_total',
          titleFa: 'مجموع پرستیژ اکانت افزایش یافت!',
          titleEn: 'Total Prestige Increased!',
          bodyFa: 'پرستیژ کل به ${StarrFormatters.toLocalizedDigits('${next.prestigeCount}', isFa: true)} رسید.',
          bodyEn: 'Total Prestige reached ${next.prestigeCount}.',
          route: 'prestige',
          newLevel: next.prestigeCount,
        ),
      );
    }
    return events;
  }

  Future<void> refreshAccount({
    bool silent = false,
    bool bypassCache = true,
  }) async {
    if (_player == null || _isSyncing) return;
    if (silent && _lastSilentSyncAt != null) {
      final elapsed = DateTime.now().difference(_lastSilentSyncAt!);
      if (elapsed.inSeconds < 20) return;
    }
    if (silent) _lastSilentSyncAt = DateTime.now();

    final previous = _player!;
    if (!silent) {
      _isSyncing = true;
      notifyListeners();
    }
    try {
      if (repository.hasConfiguredWorker) {
        final fetched = await repository.fetchPlayer(
          previous.tag,
          bypassCache: bypassCache,
        );
        _player = fetched;
        _recomputeAnalysis();

        // Merge server-detected events with client-side diff so no milestone is ever missed.
        final alerts = fetched.progressEvents.isNotEmpty
            ? fetched.progressEvents
            : _diffLocalProgress(previous, fetched);
        if (alerts.isNotEmpty) {
          final top = alerts.first;
          _pendingProgressAlert = top;
          if (_notificationsEnabled) {
            unawaited(
              StarrNativeBridge.instance.showLocalAlert(
                title: isRtl ? top.titleFa : top.titleEn,
                body: isRtl ? top.bodyFa : top.bodyEn,
                route: top.route,
              ),
            );
          }
        }
        await _refreshLiveExtras();
      } else {
        _recomputeAnalysis();
      }
      if (!silent) StarrNativeBridge.instance.triggerHaptic('success');
    } catch (_) {
      if (!silent) StarrNativeBridge.instance.triggerHaptic('error');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  void clearChat() => startNewThread();

  void disconnectToOnboarding() {
    _isConnected = false;
    _activeTab = 0;
    _hubSubTab = 0;
    _clubDetails = null;
    _forensics = null;
    _messages.clear();
    _activeThreadId = null;
    unawaited(PushService.instance.unbindPlayer());
    notifyListeners();
  }

  Future<void> clearAllCache() async {
    if (_player != null) await historyStore.clear(_player!.tag);
    await repository.clearCache();
    await AssetPreloaderService.clearCache();
    _recentBattles = const [];
    _trophySnapshots = const [];
    _forensics = null;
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
          ? (isRtl ? 'این اسکرین‌شات را بررسی کن.' : 'Analyze this screenshot against my account.')
          : text.trim(),
      createdAt: DateTime.now(),
      imageBase64: attachment?.base64,
    );
    _messages.add(userMsg);
    _isAiTyping = true;
    _liveThinkingSteps = const [];
    notifyListeners();

    final assistantId = 'a_${DateTime.now().microsecondsSinceEpoch}';
    var streamAdded = false;
    var rawBuffer = '';
    var thinkingSteps = <String>[];
    var streamedWidgets = <ChatWidgetModel>[];

    try {
      if (!repository.hasConfiguredWorker) {
        throw Exception('WORKER_URL_MISSING');
      }

      // Primary path: live SSE streaming with bracket-buffering
      await for (final ev in repository.sendAiMessageStream(
        message: userMsg.text,
        locale: _locale.languageCode,
        player: _player!,
        analysis: _analysis!,
        season: _season,
        historyStats: _historyStats,
        resources: _resources,
        cosmetics: _cosmetics,
        memory: _memory,
        history: _messages,
        timezoneOffsetMinutes: _tzOffsetMinutes,
        focusedBrawler: _focusedBrawlerForAi,
        imageBase64: attachment?.base64,
        imageMimeType: attachment?.mimeType,
      )) {
        switch (ev) {
          case AiStreamThinking(:final step):
            if (!thinkingSteps.contains(step)) {
              thinkingSteps = [...thinkingSteps, step];
              _liveThinkingSteps = thinkingSteps;
              notifyListeners();
            }
          case AiStreamToken(:final text):
            rawBuffer += text;
            final visible = InlineTokenParser.trimIncompleteTokenForStream(rawBuffer);
            final msg = ChatMessageModel(
              id: assistantId,
              role: 'assistant',
              text: visible,
              createdAt: DateTime.now(),
              thinkingSteps: thinkingSteps,
              widgets: streamedWidgets,
            );
            if (!streamAdded) {
              _messages.add(msg);
              streamAdded = true;
            } else {
              _messages[_messages.length - 1] = msg;
            }
            notifyListeners();
          case AiStreamWidgets(:final widgets):
            streamedWidgets = widgets;
            if (streamAdded) {
              _messages[_messages.length - 1] = ChatMessageModel(
                id: assistantId,
                role: 'assistant',
                text: rawBuffer,
                createdAt: DateTime.now(),
                thinkingSteps: thinkingSteps,
                widgets: streamedWidgets,
              );
              notifyListeners();
            }
          case AiStreamDone(:final thinkingSteps, :final clientActions):
            final finalSteps = thinkingSteps.isNotEmpty ? thinkingSteps : _liveThinkingSteps;
            final finalMsg = ChatMessageModel(
              id: assistantId,
              role: 'assistant',
              text: rawBuffer.trim(),
              createdAt: DateTime.now(),
              thinkingSteps: finalSteps,
              widgets: streamedWidgets,
            );
            if (!streamAdded && rawBuffer.trim().isNotEmpty) {
              _messages.add(finalMsg);
              streamAdded = true;
            } else if (streamAdded) {
              _messages[_messages.length - 1] = finalMsg;
            }
            for (final action in clientActions) {
              if (action['type'] == 'refresh_player') unawaited(refreshAccount());
            }
        }
      }

      if (!streamAdded) {
        // Fallback to non-streaming call if stream yielded zero tokens
        final reply = await repository.sendAiMessage(
          message: userMsg.text,
          locale: _locale.languageCode,
          player: _player!,
          analysis: _analysis!,
          season: _season,
          historyStats: _historyStats,
          resources: _resources,
          cosmetics: _cosmetics,
          memory: _memory,
          history: _messages,
          timezoneOffsetMinutes: _tzOffsetMinutes,
          focusedBrawler: _focusedBrawlerForAi,
          imageBase64: attachment?.base64,
          imageMimeType: attachment?.mimeType,
        );
        _messages.add(
          ChatMessageModel(
            id: assistantId,
            role: 'assistant',
            text: reply.reply,
            createdAt: DateTime.now(),
            thinkingSteps: reply.thinkingSteps,
            toolEvents: reply.toolEvents,
            brawlerRefs: reply.brawlerRefs,
            widgets: reply.widgets,
          ),
        );
      }

      await _persistActiveThread();
      StarrNativeBridge.instance.triggerHaptic('light');
    } catch (_) {
      if (!streamAdded) {
        // Graceful fallback to standard POST
        try {
          final reply = await repository.sendAiMessage(
            message: userMsg.text,
            locale: _locale.languageCode,
            player: _player!,
            analysis: _analysis!,
            season: _season,
            historyStats: _historyStats,
            resources: _resources,
            cosmetics: _cosmetics,
            memory: _memory,
            history: _messages,
            timezoneOffsetMinutes: _tzOffsetMinutes,
            focusedBrawler: _focusedBrawlerForAi,
            imageBase64: attachment?.base64,
            imageMimeType: attachment?.mimeType,
          );
          _messages.add(
            ChatMessageModel(
              id: assistantId,
              role: 'assistant',
              text: reply.reply,
              createdAt: DateTime.now(),
              thinkingSteps: reply.thinkingSteps,
              toolEvents: reply.toolEvents,
              brawlerRefs: reply.brawlerRefs,
              widgets: reply.widgets,
            ),
          );
          await _persistActiveThread();
        } catch (_) {
          _messages.add(
            ChatMessageModel(
              id: 'e_${DateTime.now().microsecondsSinceEpoch}',
              role: 'assistant',
              text: isRtl
                  ? 'ارتباط با StarrIQ برقرار نشد. دوباره امتحان کن.'
                  : 'Could not reach StarrIQ right now. Please try again.',
              createdAt: DateTime.now(),
              isError: true,
            ),
          );
          StarrNativeBridge.instance.triggerHaptic('error');
        }
      }
    } finally {
      _isAiTyping = false;
      _liveThinkingSteps = const [];
      notifyListeners();
    }
  }
}
