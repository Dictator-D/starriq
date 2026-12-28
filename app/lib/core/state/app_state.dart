import 'package:flutter/material.dart';
import '../../core/native/starr_native_bridge.dart';
import '../../core/rust/starriq_engine_bridge.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/demo_fixtures.dart';
import '../../data/repositories/history_store.dart';
import '../../data/repositories/starriq_repository.dart';

class StarrAppState extends ChangeNotifier {
  StarrAppState({required this.repository, HistoryStore? historyStore})
      : historyStore = historyStore ?? HistoryStore();

  final StarrIqRepository repository;
  final HistoryStore historyStore;

  Locale _locale = const Locale('fa');
  bool _initialized = false;
  bool _isConnected = false;
  bool _isSyncing = false;
  bool _hapticsEnabled = true;
  double _displayRefreshRate = 60.0;
  int _activeTab = 0;
  int _syncStepIndex = 0;

  PlayerProfileModel? _player;
  ResourcesModel _resources = ResourcesModel.empty;
  FullAnalysisReport? _analysis;
  DeepIntelligenceModel? _deepIntelligence;
  RealHistoryStats _historyStats = RealHistoryStats.empty;
  List<BattleLogEntryModel> _recentBattles = const [];
  SeasonModel _season = DemoFixtures.sampleSeason();
  List<ActiveEventModel> _activeEvents = const [];
  BrawlerModel? _focusedBrawlerForAi;
  String? _pendingAiPrompt;
  int? _pendingBrawlerInspectId;

  bool _isAiTyping = false;
  final List<ChatMessageModel> _messages = [];

  Locale get locale => _locale;
  bool get isRtl => _locale.languageCode == 'fa';
  bool get initialized => _initialized;
  bool get isConnected => _isConnected && _player != null;
  bool get isSyncing => _isSyncing;
  bool get hapticsEnabled => _hapticsEnabled;
  double get displayRefreshRate => _displayRefreshRate;
  int get activeTab => _activeTab;
  int get syncStepIndex => _syncStepIndex;

  PlayerProfileModel? get player => _player;
  ResourcesModel get resources => _resources;
  FullAnalysisReport? get analysis => _analysis;
  DeepIntelligenceModel? get deepIntelligence => _deepIntelligence;
  RealHistoryStats get historyStats => _historyStats;
  List<BattleLogEntryModel> get recentBattles => _recentBattles;
  SeasonModel get season => _season;
  List<ActiveEventModel> get activeEvents => _activeEvents;
  BrawlerModel? get focusedBrawlerForAi => _focusedBrawlerForAi;
  String? get pendingAiPrompt => _pendingAiPrompt;
  int? get pendingBrawlerInspectId => _pendingBrawlerInspectId;
  bool get isAiTyping => _isAiTyping;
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
    final cachedPlayer = await repository.loadCachedPlayer();
    if (cachedPlayer != null) {
      _player = cachedPlayer;
      _recomputeAnalysis();
      _isConnected = true;

      if (!cachedPlayer.isDemo) {
        final stored = await historyStore.load(cachedPlayer.tag);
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
      _refreshLiveExtras();
    } else if (repository.hasConfiguredWorker) {
      _loadSeasonAndEvents();
    }
  }

  Future<void> _loadSeasonAndEvents() async {
    final season = await repository.fetchSeason();
    final events = await repository.fetchActiveEvents();
    _season = season;
    if (events.isNotEmpty) {
      _activeEvents = events;
    }
    notifyListeners();
  }

  Future<void> _refreshLiveExtras() async {
    final current = _player;
    if (current == null || current.isDemo || !repository.hasConfiguredWorker) return;

    final results = await Future.wait([
      repository.fetchSeason(),
      repository.fetchActiveEvents(),
      repository.fetchBattleLog(current.tag),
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
      _recentBattles = stored.battles;
    }

    _deepIntelligence = await repository.fetchDeepIntelligence(
      player: current,
      battleLog: _recentBattles,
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

  void setTab(int index) {
    if (index < 0 || index > 4) return;
    _activeTab = index;
    notifyListeners();
  }

  void clearPendingBrawlerInspect() {
    _pendingBrawlerInspectId = null;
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

  Future<String?> connectWithTag(String rawTag) async {
    final sanitized = StarrIqRepository.sanitizeTag(rawTag);
    if (!StarrIqRepository.isValidTag(sanitized)) {
      return isRtl ? 'تگ نامعتبر است.' : 'Invalid player tag.';
    }

    _isSyncing = true;
    _syncStepIndex = 0;
    notifyListeners();

    try {
      if (!repository.hasConfiguredWorker) {
        _isSyncing = false;
        notifyListeners();
        return isRtl
            ? 'آدرس سرور زنده تنظیم نشده است.'
            : 'Live server endpoint is not configured.';
      }

      final fetched = await repository.fetchPlayer(sanitized);
      _syncStepIndex = 1;
      notifyListeners();

      _player = fetched;
      _resources = ResourcesModel.empty;
      _recomputeAnalysis();

      final liveBattles = await repository.fetchBattleLog(sanitized);
      _historyStats = await historyStore.recordAndCompute(
        player: fetched,
        incomingBattles: liveBattles,
      );
      final stored = await historyStore.load(fetched.tag);
      _recentBattles = stored.battles;

      _syncStepIndex = 2;
      notifyListeners();

      _isConnected = true;
      _activeTab = 0;
      _isSyncing = false;
      StarrNativeBridge.instance.triggerHaptic('success');
      notifyListeners();
      _refreshLiveExtras();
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
    _recentBattles = const [];
    _deepIntelligence = DemoFixtures.sampleDeepIntelligence();
    _activeEvents = DemoFixtures.sampleEvents();
    await repository.savePlayer(_player!);

    _syncStepIndex = 2;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 160));

    _isConnected = true;
    _isSyncing = false;
    _activeTab = 0;
    StarrNativeBridge.instance.triggerHaptic('success');
    notifyListeners();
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
    _messages.clear();
    notifyListeners();
  }

  void disconnectToOnboarding() {
    _isConnected = false;
    _activeTab = 0;
    _messages.clear();
    notifyListeners();
  }

  Future<void> clearAllCache() async {
    if (_player != null) {
      await historyStore.clear(_player!.tag);
    }
    await repository.clearCache();
    _recentBattles = const [];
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
        await Future<void>.delayed(const Duration(milliseconds: 500));
        final topUpgrade = _analysis!.upgradePriorities.isNotEmpty
            ? _analysis!.upgradePriorities.first
            : null;
        final previewWidgets = <ChatWidgetModel>[
          if (topUpgrade != null)
            BrawlerCardChatWidget(
              brawlerId: topUpgrade.id,
              name: topUpgrade.name,
              portraitUrl:
                  'https://cdn.brawlify.com/brawlers/borderless/${topUpgrade.id}.png',
              power: topUpgrade.currentPower,
              trophies: topUpgrade.trophies,
              highestTrophies: topUpgrade.trophies,
              priorityBadge: 'P${topUpgrade.currentPower} -> 11',
              starPower: '-',
              gadget: '-',
              gears: const [],
              reason: isRtl
                  ? 'اولویت پیشنهادی بعدی برای ارتقا به پاور ۱۱.'
                  : 'Top recommended next Power 11 upgrade.',
            ),
        ];

        _messages.add(
          ChatMessageModel(
            id: 'a_${DateTime.now().microsecondsSinceEpoch}',
            role: 'assistant',
            text: isRtl
                ? 'این یک خلاصه پیش‌نمایش است. برای تحلیل زنده با تاریخچه واقعی مسابقات، با تگ خودت وصل شو.'
                : 'This is a preview summary. Connect your real player tag for live battle analysis.',
            createdAt: DateTime.now(),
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
            toolEvents: reply.toolEvents,
            brawlerRefs: reply.brawlerRefs,
            widgets: reply.widgets,
          ),
        );

        for (final action in reply.clientActions) {
          final type = action['type'];
          final payload =
              Map<String, dynamic>.from((action['payload'] as Map?) ?? {});
          if (type == 'refresh_player') {
            await refreshAccount();
          } else if (type == 'navigate') {
            final route = payload['route'] as String?;
            final brawlerId = (payload['brawlerId'] as num?)?.toInt();
            if (brawlerId != null) {
              _pendingBrawlerInspectId = brawlerId;
            }
            switch (route) {
              case 'dashboard':
                _activeTab = 0;
              case 'brawlers':
                _activeTab = 1;
              case 'ai_coach':
                _activeTab = 2;
              case 'season':
                _activeTab = 3;
              case 'settings':
                _activeTab = 4;
            }
          }
        }
      }
      StarrNativeBridge.instance.triggerHaptic('light');
    } catch (_) {
      _messages.add(
        ChatMessageModel(
          id: 'e_${DateTime.now().microsecondsSinceEpoch}',
          role: 'assistant',
          text: isRtl
              ? 'ارتباط با سرور برقرار نشد. لطفاً دوباره تلاش کنید.'
              : 'Could not reach the server. Please try again.',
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
