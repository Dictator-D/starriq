import 'package:flutter/material.dart';
import '../../core/native/starr_native_bridge.dart';
import '../../core/rust/starriq_engine_bridge.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/demo_fixtures.dart';
import '../../data/repositories/starriq_repository.dart';

class StarrAppState extends ChangeNotifier {
  StarrAppState({required this.repository});

  final StarrIqRepository repository;

  Locale _locale = const Locale('fa');
  bool _initialized = false;
  bool _isConnected = false;
  bool _isSyncing = false;
  bool _hapticsEnabled = true;
  double _displayRefreshRate = 60.0;
  int _activeTab = 0;
  int _syncStepIndex = 0;

  PlayerProfileModel? _player;
  ResourcesModel _resources = DemoFixtures.sampleResources;
  FullAnalysisReport? _analysis;
  DeepIntelligenceModel _deepIntelligence =
      DemoFixtures.sampleDeepIntelligence();
  SeasonModel _season = DemoFixtures.sampleSeason();
  List<ActiveEventModel> _activeEvents = DemoFixtures.sampleEvents();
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
  DeepIntelligenceModel get deepIntelligence => _deepIntelligence;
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
      _recomputeRustAnalysis();
      _isConnected = true;
    }

    _initialized = true;
    notifyListeners();

    // Refresh season, live map rotation, and Python Deep Intelligence asynchronously
    _loadSeasonAndEvents();
  }

  Future<void> _loadSeasonAndEvents() async {
    final results = await Future.wait([
      repository.fetchSeason(),
      repository.fetchActiveEvents(),
      if (_player != null)
        repository.fetchDeepIntelligence(
          player: _player!,
          resources: _resources,
        ),
    ]);
    _season = results[0] as SeasonModel;
    _activeEvents = results[1] as List<ActiveEventModel>;
    if (results.length > 2) {
      _deepIntelligence = results[2] as DeepIntelligenceModel;
    }
    notifyListeners();
  }

  void _recomputeRustAnalysis() {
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
      PlayerProfileModel fetched;
      if (repository.hasConfiguredWorker) {
        fetched = await repository.fetchPlayer(sanitized);
      } else {
        // When API_BASE_URL is not yet injected, sync smoothly using verified preview data for that tag.
        await Future<void>.delayed(const Duration(milliseconds: 350));
        fetched = DemoFixtures.samplePlayer(tag: '#$sanitized');
        await repository.savePlayer(fetched);
      }
      _syncStepIndex = 1;
      notifyListeners();

      _player = fetched;
      _recomputeRustAnalysis();
      await Future<void>.delayed(const Duration(milliseconds: 220));

      _syncStepIndex = 2;
      notifyListeners();
      await Future<void>.delayed(const Duration(milliseconds: 220));

      _isConnected = true;
      _activeTab = 0;
      _isSyncing = false;
      StarrNativeBridge.instance.triggerHaptic('success');
      notifyListeners();
      _loadSeasonAndEvents();
      return null;
    } catch (err) {
      _isSyncing = false;
      StarrNativeBridge.instance.triggerHaptic('error');
      notifyListeners();
      return err.toString().contains('404')
          ? (isRtl ? 'اکانتی با این تگ پیدا نشد.' : 'Player tag not found.')
          : (isRtl
              ? 'خطا در اتصال به Worker؛ می‌توانید حالت نمایشی را امتحان کنید.'
              : 'Could not reach Worker; try Demo Mode.');
    }
  }

  Future<void> enterDemoMode() async {
    _isSyncing = true;
    _syncStepIndex = 0;
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 260));
    _player = DemoFixtures.samplePlayer();
    _syncStepIndex = 1;
    notifyListeners();

    _recomputeRustAnalysis();
    await Future<void>.delayed(const Duration(milliseconds: 200));

    _syncStepIndex = 2;
    notifyListeners();
    await repository.savePlayer(_player!);
    await Future<void>.delayed(const Duration(milliseconds: 180));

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
        _player = await repository.fetchPlayer(_player!.tag);
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 450));
      }
      _recomputeRustAnalysis();
      await _loadSeasonAndEvents();
      StarrNativeBridge.instance.triggerHaptic('success');
    } catch (_) {
      StarrNativeBridge.instance.triggerHaptic('error');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> updateResources({
    int? gems,
    int? coins,
    int? powerPoints,
    int? bling,
    String? battleCardTitle,
    String? rankedTier,
    String? fameTier,
    int? prestigeCount,
  }) async {
    _resources = _resources.copyWith(
      gems: gems,
      coins: coins,
      powerPoints: powerPoints,
      bling: bling,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await repository.saveResources(_resources);

    if (_player != null &&
        (battleCardTitle != null ||
            rankedTier != null ||
            fameTier != null ||
            prestigeCount != null)) {
      _player = _player!.copyWith(
        rankedCurrentTier: rankedTier,
        fameTier: fameTier,
        prestigeCount: prestigeCount,
        battleCard: battleCardTitle != null
            ? _player!.battleCard.copyWith(title: battleCardTitle)
            : null,
      );
      await repository.savePlayer(_player!);
    }

    _recomputeRustAnalysis();
    StarrNativeBridge.instance.triggerHaptic('success');
    notifyListeners();
  }

  void clearChat() {
    _messages.clear();
    notifyListeners();
  }

  void disconnectToOnboarding() {
    _isConnected = false;
    _activeTab = 0;
    notifyListeners();
  }

  Future<void> sendChatMessage({
    required String text,
    OptimizedScreenshotResult? attachment,
  }) async {
    if ((text.trim().isEmpty && attachment == null) || _player == null) return;
    _recomputeRustAnalysis();

    final userMsg = ChatMessageModel(
      id: 'u_${DateTime.now().microsecondsSinceEpoch}',
      role: 'user',
      text: text.trim().isEmpty
          ? (isRtl
              ? 'این اسکرین‌شات را نسبت به اکانتم تحلیل کن.'
              : 'Analyze this screenshot against my account.')
          : text.trim(),
      createdAt: DateTime.now(),
      imageBase64: attachment?.base64,
    );
    _messages.add(userMsg);
    _isAiTyping = true;
    notifyListeners();

    try {
      if (!repository.hasConfiguredWorker) {
        // Local intelligent preview response derived from real Rust metrics when Worker URL is not configured yet.
        await Future<void>.delayed(const Duration(milliseconds: 650));
        final topUpgrade = _analysis!.upgradePriorities.isNotEmpty
            ? _analysis!.upgradePriorities.first
            : null;
        final easy = _analysis!.milestones.easyPushBrawlers.isNotEmpty
            ? _analysis!.milestones.easyPushBrawlers.first
            : null;
        final fa = isRtl;
        final previewReply = fa
            ? '''این پاسخ **پیش‌نمایش آفلاین** بر اساس موتور تحلیلی Rust اکانت تو (${_player!.tag}) است (برای فعال‌سازی Gemini 3.1 Flash-Lite زنده، `API_BASE_URL` ورکر Cloudflare را ست کن):

- **وضعیت اکانت:** `${_player!.trophies}` کاپ | رنک `${_player!.rankedCurrentTier}` | شاخص قدرت Rust: **`${_analysis!.powerIndex.overallScore}/100` (${_analysis!.powerIndex.grade})**
- **وضعیت جم‌ها:** `${_resources.gems}` جم | `${_resources.coins}` سکه | `${_resources.powerPoints}` پاور پوینت
${topUpgrade != null ? '- **اولویت اول ارتقا:** **${topUpgrade.name}** (پاور ${topUpgrade.currentPower} -> 11 | نیاز به `${topUpgrade.coinsNeeded}` سکه و `${topUpgrade.ppNeeded}` PP)' : ''}
${easy != null ? '- **آسان‌ترین پوش کاپ:** **${easy.name}** (+${easy.gainPotential} کاپ پتانسیل!)' : ''}

**توصیه جم:** با `${_resources.gems}` جم، بهترین بازدهی این سیزن ذخیره برای آفرهای **79 Gem Hypercharge** یا خرید مستقیم براول پس پلاس است؛ هیچ‌وقت جم را مستقیم صرف سکه نکن!'''
            : '''This is an **offline analytical preview** computed by your Rust engine for `${_player!.tag}` (configure `API_BASE_URL` to connect live Gemini 3.1 Flash-Lite):

- **Account Snapshot:** `${_player!.trophies}` trophies | `${_player!.rankedCurrentTier}` | Rust Power Index: **`${_analysis!.powerIndex.overallScore}/100` (${_analysis!.powerIndex.grade})**
- **Vault:** `${_resources.gems}` Gems | `${_resources.coins}` Coins | `${_resources.powerPoints}` PP
${topUpgrade != null ? '- **Top Upgrade:** **${topUpgrade.name}** (Power ${topUpgrade.currentPower} -> 11 | `${topUpgrade.coinsNeeded}` Coins, `${topUpgrade.ppNeeded}` PP)' : ''}
${easy != null ? '- **Easiest Push:** **${easy.name}** (+${easy.gainPotential} trophy potential)' : ''}

**Gem Strategy:** With `${_resources.gems}` Gems, hold for **79-gem Hypercharge drops** or high-value seasonal offers rather than raw coin conversion.''';

        final refs = <BrawlerInlineRefModel>[
          if (topUpgrade != null)
            BrawlerInlineRefModel(
              id: topUpgrade.id,
              name: topUpgrade.name,
              power: topUpgrade.currentPower,
              portraitUrl:
                  'https://cdn.brawlify.com/brawlers/borderless/${topUpgrade.id}.png',
            ),
          if (easy != null && easy.id != topUpgrade?.id)
            BrawlerInlineRefModel(
              id: easy.id,
              name: easy.name,
              power: easy.power,
              portraitUrl:
                  'https://cdn.brawlify.com/brawlers/borderless/${easy.id}.png',
            ),
        ];

        _messages.add(
          ChatMessageModel(
            id: 'a_${DateTime.now().microsecondsSinceEpoch}',
            role: 'assistant',
            text: previewReply,
            createdAt: DateTime.now(),
            brawlerRefs: refs,
          ),
        );
      } else {
        final reply = await repository.sendAiMessage(
          message: userMsg.text,
          locale: _locale.languageCode,
          player: _player!,
          resources: _resources,
          analysis: _analysis!,
          season: _season,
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
          ),
        );

        // Execute safe client-side actions requested explicitly by Gemini tools.
        for (final action in reply.clientActions) {
          final type = action['type'];
          final payload =
              Map<String, dynamic>.from((action['payload'] as Map?) ?? {});
          if (type == 'sync_resources') {
            await updateResources(
              gems: (payload['gems'] as num?)?.toInt(),
              coins: (payload['coins'] as num?)?.toInt(),
              powerPoints: (payload['powerPoints'] as num?)?.toInt(),
              bling: (payload['bling'] as num?)?.toInt(),
            );
          } else if (type == 'refresh_player') {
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
              ? 'ارتباط با Worker برقرار نشد. آدرس `API_BASE_URL` و کلید `GEMINI_API_KEY` در Cloudflare Worker را بررسی کنید.'
              : 'Could not reach the Cloudflare Worker. Please check `API_BASE_URL` and `GEMINI_API_KEY`.',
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
