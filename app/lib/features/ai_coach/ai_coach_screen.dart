import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/native/starr_native_bridge.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';
import '../export_studio/export_studio_screen.dart';
import 'ai_coach_widgets.dart';
import 'inline_token_parser.dart';
import 'voice_waveform_bar.dart';

class AiCoachScreen extends StatefulWidget {
  const AiCoachScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends State<AiCoachScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  OptimizedScreenshotResult? _attachment;
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumePendingPrompt());
  }

  @override
  void didUpdateWidget(covariant AiCoachScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumePendingPrompt());
  }

  void _consumePendingPrompt() {
    final pending = widget.appState.consumePendingAiPrompt();
    if (pending != null && pending.isNotEmpty && mounted) {
      _send(pending);
    }
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final res = await StarrNativeBridge.instance.pickAndOptimizeScreenshot();
    if (res != null && mounted) {
      setState(() => _attachment = res);
      StarrNativeBridge.instance.triggerHaptic('light');
    }
  }

  Future<void> _send([String? overrideText]) async {
    final txt = overrideText ?? _inputCtrl.text.trim();
    if (txt.isEmpty && _attachment == null) return;
    final att = _attachment;
    _inputCtrl.clear();
    setState(() {
      _attachment = null;
      _isListening = false;
    });
    FocusScope.of(context).unfocus();
    await widget.appState.sendChatMessage(text: txt, attachment: att);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _openHistorySheet() {
    final state = widget.appState;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ChatHistorySheet(appState: state),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;
    final player = state.player;
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final composerBottomOffset =
        keyboardInset > 0 ? keyboardInset + 8 : safeBottom + 86;

    // Max 3 prompts shown strictly on empty conversation (zero cluttered bar above composer)
    final prompts = <String>[
      l10n.chipPrestigePath,
      l10n.chipBattleLog,
      l10n.chipActiveMaps,
    ];

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Clean white-label Tactical Core Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: GlassCard(
                  borderRadius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: ObsidianColors.matteGold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: ObsidianColors.matteGold.withValues(alpha: 0.4),
                          ),
                        ),
                        padding: const EdgeInsets.all(7),
                        child: SvgPicture.asset(
                          'assets/icons/starriq_coach.svg',
                          colorFilter: const ColorFilter.mode(
                            ObsidianColors.matteGold,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.coachTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.titleMedium(locale).copyWith(fontSize: 14.5),
                            ),
                            if (player != null)
                              Row(
                                children: [
                                  const Icon(Icons.circle, size: 7, color: ObsidianColors.matteGreen),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: LtrText(
                                      '${player.tag}  •  ${player.trophies}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ObsidianTypography.mono(
                                        fontSize: 11,
                                        color: ObsidianColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      StarrPressable(
                        borderRadius: 10,
                        onTap: _openHistorySheet,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: ObsidianColors.surfaceLevel2,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: ObsidianColors.borderSubtle),
                          ),
                          child: const Icon(
                            Icons.history_rounded,
                            size: 18,
                            color: ObsidianColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      StarrPressable(
                        borderRadius: 10,
                        onTap: state.startNewThread,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: ObsidianColors.surfaceLevel2,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: ObsidianColors.borderSubtle),
                          ),
                          child: const Icon(
                            Icons.add_comment_outlined,
                            size: 17,
                            color: ObsidianColors.matteGold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (state.focusedBrawlerForAi != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel2,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: ObsidianColors.matteGold.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: StarrNetworkImage(
                            url: state.focusedBrawlerForAi!.portraitUrl,
                            width: 24,
                            height: 24,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            state.isRtl
                                ? '${state.focusedBrawlerForAi!.name} (${StarrFormatters.formatPowerLabel(state.focusedBrawlerForAi!.power, isFa: true)} • ${StarrFormatters.formatInt(state.focusedBrawlerForAi!.trophies, isFa: true)})'
                                : '${state.focusedBrawlerForAi!.name} (P${state.focusedBrawlerForAi!.power} • ${state.focusedBrawlerForAi!.trophies})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ObsidianTypography.microBadge(
                              locale,
                              color: ObsidianColors.matteGold,
                            ).copyWith(fontSize: 11),
                          ),
                        ),
                        GestureDetector(
                          onTap: state.clearFocusedBrawler,
                          child: const Icon(Icons.close_rounded, size: 16, color: ObsidianColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),

              // Chat stream
              Expanded(
                child: ListView.builder(
                  controller: _scrollCtrl,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    composerBottomOffset + 125,
                  ),
                  itemCount: state.messages.isEmpty
                      ? (state.isAiTyping ? 2 : 1)
                      : state.messages.length + (state.isAiTyping ? 1 : 0),
                  itemBuilder: (context, idx) {
                    if (state.messages.isEmpty && idx == 0) {
                      return _WelcomeCard(
                        text: l10n.coachWelcome,
                        prompts: prompts,
                        onPickPrompt: (p) => _send(p),
                      );
                    }
                    final msgIdx = state.messages.isEmpty ? idx - 1 : idx;
                    if (msgIdx >= state.messages.length) {
                      return _LiveThinkingBanner(
                        isFa: state.isRtl,
                        ownedCount: player?.ownedBrawlersCount ?? 0,
                        power11Count: player?.power11Count ?? 0,
                        liveSteps: state.liveThinkingSteps,
                      );
                    }
                    final msg = state.messages[msgIdx];
                    if (msg.role == 'user') {
                      return _UserBubble(message: msg);
                    }
                    return _AssistantBubble(
                      message: msg,
                      state: state,
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // Sleek Voice + Image + Input Composer (zero cluttered chip bar!)
        Positioned(
          left: 14,
          right: 14,
          bottom: composerBottomOffset,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_isListening) VoiceWaveformBanner(isRtl: state.isRtl),
              if (_attachment != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ObsidianColors.champagneGold),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.memory(
                            base64Decode(_attachment!.base64),
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () => setState(() => _attachment = null),
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: const BoxDecoration(
                                color: ObsidianColors.canvasDeep,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close, size: 12, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: ObsidianColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: ObsidianColors.borderElevated),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x55000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    VoiceInputButton(
                      isRtl: state.isRtl,
                      onListeningChanged: (val) => setState(() => _isListening = val),
                      onTranscript: (words) {
                        // MANDATORY PRE-SEND REVIEW: populate field only, NEVER auto-send!
                        _inputCtrl.value = TextEditingValue(
                          text: words,
                          selection: TextSelection.collapsed(offset: words.length),
                        );
                      },
                    ),
                    const SizedBox(width: 4),
                    StarrPressable(
                      borderRadius: 99,
                      onTap: _pickImage,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: ObsidianColors.surfaceInset,
                          shape: BoxShape.circle,
                          border: Border.all(color: ObsidianColors.borderInset),
                        ),
                        child: const Icon(
                          Icons.image_outlined,
                          size: 18,
                          color: ObsidianColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        minLines: 1,
                        maxLines: 3,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        style: ObsidianTypography.bodyMedium(locale),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: l10n.coachInputPlaceholder,
                          hintStyle: ObsidianTypography.microBadge(
                            locale,
                            color: ObsidianColors.textMuted,
                          ).copyWith(fontSize: 12.5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    StarrPressable(
                      borderRadius: 99,
                      hapticStyle: 'medium',
                      onTap: state.isAiTyping ? null : () => _send(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: ObsidianColors.champagneGold,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_upward_rounded,
                          size: 20,
                          color: ObsidianColors.inkOnGold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({
    required this.text,
    required this.prompts,
    required this.onPickPrompt,
  });

  final String text;
  final List<String> prompts;
  final ValueChanged<String> onPickPrompt;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return GlassCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text,
            style: ObsidianTypography.bodyMedium(
              locale,
              color: ObsidianColors.textPrimary,
            ).copyWith(height: 1.55),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: prompts.map((p) {
              return StarrPressable(
                borderRadius: 10,
                onTap: () => onPickPrompt(p),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: ObsidianColors.surfaceLevel2,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: ObsidianColors.borderHighlight),
                  ),
                  child: Text(
                    p,
                    style: ObsidianTypography.microBadge(
                      locale,
                      color: ObsidianColors.matteGold,
                    ).copyWith(fontSize: 11.5),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _LiveThinkingBanner extends StatefulWidget {
  const _LiveThinkingBanner({
    required this.isFa,
    required this.ownedCount,
    required this.power11Count,
    this.liveSteps = const [],
  });

  final bool isFa;
  final int ownedCount;
  final int power11Count;
  final List<String> liveSteps;

  @override
  State<_LiveThinkingBanner> createState() => _LiveThinkingBannerState();
}

class _LiveThinkingBannerState extends State<_LiveThinkingBanner> {
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _cycle();
  }

  void _cycle() async {
    for (var i = 1; i < 4; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 1150));
      if (!mounted) return;
      setState(() => _step = i % 3);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final fallbackLabels = widget.isFa
        ? [
            'بررسی ${widget.ownedCount} براولر و فاصله واقعی تا هدف...',
            'تفکیک ${widget.power11Count} براولر لول ۱۱ و تطبیق با مپ‌های فعال...',
            'چیدمان استراتژی و کارت‌های تعاملی StarrIQ...',
          ]
        : [
            'Scanning ${widget.ownedCount} brawlers and exact trophy gaps...',
            'Checking ${widget.power11Count} Power 11 picks against active maps...',
            'Building inline StarrIQ strategy cards...',
          ];
    final activeText = widget.liveSteps.isNotEmpty
        ? widget.liveSteps.last
        : fallbackLabels[_step];
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ObsidianColors.champagneGold.withValues(alpha: 0.34)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: ObsidianColors.champagneGold,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(
                activeText,
                key: ValueKey<String>(activeText),
                style: ObsidianTypography.microBadge(
                  locale,
                  color: ObsidianColors.champagneGold,
                ).copyWith(fontSize: 11.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.message});
  final ChatMessageModel message;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.only(top: 10, left: 40),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF1A3A5A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF285580)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (message.imageBase64 != null && message.imageBase64!.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  base64Decode(message.imageBase64!),
                  height: 130,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              message.text,
              style: ObsidianTypography.bodyMedium(locale, color: ObsidianColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssistantBubble extends StatefulWidget {
  const _AssistantBubble({required this.message, required this.state});
  final ChatMessageModel message;
  final StarrAppState state;

  @override
  State<_AssistantBubble> createState() => _AssistantBubbleState();
}

class _AssistantBubbleState extends State<_AssistantBubble> {
  bool _reasoningExpanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final msg = widget.message;
    final state = widget.state;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(top: 10, right: 16),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: ObsidianColors.surfaceLevel1,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: msg.isError
                ? ObsidianColors.softRed.withValues(alpha: 0.5)
                : ObsidianColors.borderSubtle,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Expandable Domain-Native Reasoning Drawer
            if (msg.thinkingSteps.isNotEmpty) ...[
              GestureDetector(
                onTap: () => setState(() => _reasoningExpanded = !_reasoningExpanded),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: ObsidianColors.surfaceLevel2,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: ObsidianColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.insights_rounded,
                            size: 14,
                            color: ObsidianColors.matteCyan,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${l10n.coachReasoningTitle} (${msg.thinkingSteps.length})',
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.matteCyan,
                              ),
                            ),
                          ),
                          Icon(
                            _reasoningExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: ObsidianColors.textSecondary,
                          ),
                        ],
                      ),
                      if (_reasoningExpanded) ...[
                        const SizedBox(height: 6),
                        ...msg.thinkingSteps.map(
                          (s) => Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 5),
                                  child: Icon(
                                    Icons.circle,
                                    size: 5,
                                    color: ObsidianColors.matteGold,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    s,
                                    style: ObsidianTypography.microBadge(
                                      locale,
                                      color: ObsidianColors.textSecondary,
                                    ).copyWith(fontSize: 11, height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],

            // Inline Generative UI Prose Flow (clickable chips embedded directly inside text!)
            _InlineRichMessageBody(
              text: msg.text,
              state: state,
            ),

            // Tool execution summary pills (when invoked)
            if (msg.toolEvents.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 5,
                children: msg.toolEvents.map((t) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: ObsidianColors.canvasPrimary,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: ObsidianColors.borderSubtle),
                    ),
                    child: Text(
                      state.isRtl ? t.labelFa : t.labelEn,
                      style: ObsidianTypography.microBadge(
                        locale,
                        color: ObsidianColors.textSecondary,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            // Compact structured cards (all 11 v1.3.0 Generative UI cards)
            ...msg.widgets.map(
              (w) => GenerativeChatWidgetCard(
                widgetModel: w,
                isFa: state.isRtl,
                onOpenBrawler: (id) => state.navigateToRoute('brawler_detail:$id'),
                onOpenMap: (mapName) => state.openMapByName(mapName),
                onApplyMutation: (card) => state.applyStateMutation(msg.id, card),
                onOpenExportStudio: () => Navigator.of(context).push(
                  PageRouteBuilder<void>(
                    transitionDuration: const Duration(milliseconds: 240),
                    pageBuilder: (_, _, _) => ExportStudioScreen(appState: state),
                    transitionsBuilder: (_, anim, _, child) => FadeTransition(
                      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.04),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineRichMessageBody extends StatelessWidget {
  const _InlineRichMessageBody({
    required this.text,
    required this.state,
  });

  final String text;
  final StarrAppState state;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final segments = InlineTokenParser.parse(text);
    final baseStyle = ObsidianTypography.bodyMedium(
      locale,
      color: ObsidianColors.textPrimary,
    ).copyWith(height: 1.65);

    final spans = <InlineSpan>[];
    final roster = state.player?.brawlers ?? const [];

    for (final seg in segments) {
      switch (seg) {
        case TextSegment(:final text):
          spans.add(
            TextSpan(
              text: StarrFormatters.scrubInternalIdentifiersInProse(text, isFa: state.isRtl),
              style: baseStyle,
            ),
          );
          break;
        case BoldTextSegment(:final text):
          spans.add(
            TextSpan(
              text: StarrFormatters.scrubInternalIdentifiersInProse(text, isFa: state.isRtl),
              style: baseStyle.copyWith(
                fontWeight: FontWeight.w800,
                color: ObsidianColors.champagneHighlight,
              ),
            ),
          );
          break;
        case BrawlerToken(:final name, :final powerLabel, :final trophiesLabel):
          final found = roster.where(
            (b) => b.name.toLowerCase() == name.toLowerCase(),
          );
          final portraitUrl = found.isNotEmpty ? found.first.portraitUrl : '';
          final locPower = powerLabel.isNotEmpty
              ? StarrFormatters.localizePowerToken(powerLabel, isFa: state.isRtl)
              : '';
          final locTrophies = trophiesLabel.isNotEmpty
              ? StarrFormatters.toLocalizedDigits(trophiesLabel, isFa: state.isRtl)
              : '';
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: GestureDetector(
                onTap: () => state.openBrawlerByName(name),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: ObsidianColors.surfaceLevel2,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: ObsidianColors.matteGold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    textDirection: state.isRtl ? TextDirection.rtl : TextDirection.ltr,
                    children: [
                      if (portraitUrl.isNotEmpty) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: StarrNetworkImage(
                            url: portraitUrl,
                            width: 17,
                            height: 17,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      LtrText(
                        name,
                        style: ObsidianTypography.microBadge(
                          locale,
                          color: ObsidianColors.textPrimary,
                        ),
                      ),
                      if (locPower.isNotEmpty || locTrophies.isNotEmpty) ...[
                        const SizedBox(width: 4),
                        Text(
                          [
                            if (locPower.isNotEmpty) locPower,
                            if (locTrophies.isNotEmpty) locTrophies,
                          ].join(' • '),
                          style: ObsidianTypography.microBadge(
                            locale,
                            color: ObsidianColors.matteGold,
                          ).copyWith(fontSize: 9.5),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
          break;
        case StatToken(:final label, :final value, :final delta):
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: ObsidianColors.matteGold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: ObsidianColors.matteGold.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$label: ',
                      style: ObsidianTypography.microBadge(
                        locale,
                        color: ObsidianColors.textSecondary,
                      ),
                    ),
                    LtrText(
                      value,
                      style: ObsidianTypography.mono(
                        fontSize: 10.5,
                        color: ObsidianColors.matteGold,
                      ),
                    ),
                    if (delta.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      LtrText(
                        delta,
                        style: ObsidianTypography.mono(
                          fontSize: 9.5,
                          color: ObsidianColors.matteCyan,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
          break;
        case MapToken(:final mapName, :final modeName):
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: GestureDetector(
                onTap: () => state.openMapByName(mapName),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: ObsidianColors.surfaceLevel2,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: ObsidianColors.matteCyan.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    textDirection: TextDirection.ltr,
                    children: [
                      const Icon(Icons.map_rounded, size: 12, color: ObsidianColors.matteCyan),
                      const SizedBox(width: 4),
                      Text(
                        modeName.isNotEmpty ? '$mapName ($modeName)' : mapName,
                        style: ObsidianTypography.microBadge(
                          locale,
                          color: ObsidianColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          break;
        case ResourceToken(:final resourceType, :final amount):
          final asset = switch (resourceType) {
            'gems' || 'gem' => 'assets/icons/gem.svg',
            'power_points' || 'pp' => 'assets/icons/power_point.svg',
            'bling' => 'assets/icons/bling.svg',
            _ => 'assets/icons/coin.svg',
          };
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: ObsidianColors.surfaceLevel2,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: ObsidianColors.borderHighlight),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  textDirection: TextDirection.ltr,
                  children: [
                    SvgPicture.asset(asset, width: 13, height: 13),
                    const SizedBox(width: 4),
                    Text(
                      amount,
                      style: ObsidianTypography.mono(
                        fontSize: 10.5,
                        color: ObsidianColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          break;
        case ActionToken(:final route, :final label):
          final resolvedLabel = ActionLabelResolver.resolveLabel(
            route,
            label,
            isFa: state.isRtl,
          );
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: GestureDetector(
                onTap: () => state.navigateToRoute(route),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: ObsidianColors.matteCyan.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: ObsidianColors.matteCyan.withValues(alpha: 0.55)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.open_in_new_rounded,
                        size: 12,
                        color: ObsidianColors.matteCyan,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        resolvedLabel,
                        style: ObsidianTypography.microBadge(
                          locale,
                          color: ObsidianColors.matteCyan,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          break;
      }
    }

    return Text.rich(TextSpan(children: spans));
  }
}

class _ChatHistorySheet extends StatelessWidget {
  const _ChatHistorySheet({required this.appState});
  final StarrAppState appState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final threads = appState.threads;

    return Container(
      decoration: const BoxDecoration(
        color: ObsidianColors.surfaceLevel1,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: ObsidianColors.borderHighlight)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: ObsidianColors.borderHighlight,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.coachHistoryTitle,
                  style: ObsidianTypography.titleMedium(locale),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  appState.startNewThread();
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.add_rounded, size: 17, color: ObsidianColors.matteGold),
                label: Text(
                  l10n.coachNewChat,
                  style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.matteGold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (threads.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(
                appState.isRtl
                    ? 'هنوز گفتگویی ذخیره نشده است.'
                    : 'No saved conversations yet.',
                textAlign: TextAlign.center,
                style: ObsidianTypography.bodyMedium(locale, color: ObsidianColors.textMuted),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: threads.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final t = threads[i];
                  final active = t.id == appState.activeThreadId;
                  return StarrPressable(
                    borderRadius: 12,
                    onTap: () {
                      appState.selectThread(t.id);
                      Navigator.pop(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: ObsidianColors.surfaceLevel2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: active ? ObsidianColors.matteGold : ObsidianColors.borderSubtle,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ObsidianTypography.labelSmall(
                                    locale,
                                    color: ObsidianColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                LtrText(
                                  '${t.messages.length} msgs',
                                  style: ObsidianTypography.mono(
                                    fontSize: 10,
                                    color: ObsidianColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 18, color: ObsidianColors.softRed),
                            onPressed: () async {
                              await appState.deleteThread(t.id);
                              if (context.mounted) Navigator.pop(context);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
