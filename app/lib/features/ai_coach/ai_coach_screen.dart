import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/native/starr_native_bridge.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';
import 'ai_coach_widgets.dart';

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prefilled = widget.appState.consumePendingAiPrompt();
      if (prefilled != null && prefilled.isNotEmpty) {
        _sendPrompt(prefilled);
      }
    });
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _attachScreenshot() async {
    final result = await StarrNativeBridge.instance.pickAndOptimizeScreenshot();
    if (result != null && mounted) {
      setState(() => _attachment = result);
    }
  }

  Future<void> _sendPrompt([String? quickText]) async {
    final text = quickText ?? _inputCtrl.text;
    if (text.trim().isEmpty && _attachment == null) return;
    final attach = _attachment;
    _inputCtrl.clear();
    setState(() => _attachment = null);
    FocusScope.of(context).unfocus();

    await widget.appState.sendChatMessage(text: text, attachment: attach);
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 280,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutQuart,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;
    final player = state.player;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final prompts = [
      l10n.aiPromptBattleLog,
      l10n.aiPromptSeason,
      l10n.aiPromptPower11,
      l10n.aiPromptAudit,
      l10n.aiPromptPushForecast,
    ];

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset > 0 ? bottomInset + 8 : 88),
        child: Column(
          children: [
            // Clean Matte Header: real tag & live trophies only (zero fake gem count)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: GlassCard(
                height: 54,
                borderRadius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: ObsidianColors.matteGold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: ObsidianColors.matteGold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        size: 18,
                        color: ObsidianColors.matteGold,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.aiCoachTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ObsidianTypography.bodyMedium(locale).copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (player != null)
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: player.isDemo
                                          ? ObsidianColors.matteGold
                                          : ObsidianColors.matteGreen,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      '${player.tag}  •  ${StarrAnimatedCounter.formatComma(player.trophies)} 🏆',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ObsidianTypography.mono(
                                        fontSize: 10.5,
                                        color: ObsidianColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    StarrPressable(
                      borderRadius: 10,
                      onTap: () => state.clearChat(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: ObsidianColors.surfaceLevel2,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ObsidianColors.borderSubtle),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: ObsidianColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Focused Brawler Scope Banner
            if (state.focusedBrawlerForAi != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                child: GlassCard(
                  borderRadius: 12,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    children: [
                      StarrNetworkImage(
                        url: state.focusedBrawlerForAi!.portraitUrl,
                        width: 24,
                        height: 24,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: LtrText(
                          '${state.focusedBrawlerForAi!.name} (P${state.focusedBrawlerForAi!.power} • ${state.focusedBrawlerForAi!.trophies})',
                          style: ObsidianTypography.labelSmall(
                            locale,
                            color: ObsidianColors.matteGold,
                          ),
                        ),
                      ),
                      StarrPressable(
                        borderRadius: 99,
                        onTap: () => state.clearFocusedBrawler(),
                        child: const Icon(Icons.close_rounded,
                            size: 16, color: ObsidianColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ),

            // Chat Message Stream
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                itemCount: state.messages.length + 1 + (state.isAiTyping ? 1 : 0),
                itemBuilder: (_, idx) {
                  if (idx == 0) {
                    return _AiBubble(
                      text: l10n.aiWelcomeMessage,
                      toolEvents: const [],
                      brawlerRefs: const [],
                      widgets: const [],
                      isFa: state.isRtl,
                    );
                  }
                  final msgIdx = idx - 1;
                  if (msgIdx >= state.messages.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Container(
                          height: 30,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: ObsidianColors.surfaceLevel1,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: ObsidianColors.borderSubtle),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: ObsidianColors.matteGold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                l10n.aiToolExecuting,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: ObsidianColors.matteGold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  final msg = state.messages[msgIdx];
                  if (msg.role == 'user') {
                    return _UserBubble(message: msg);
                  }
                  return _AiBubble(
                    text: msg.text,
                    toolEvents: msg.toolEvents,
                    brawlerRefs: msg.brawlerRefs,
                    widgets: msg.widgets,
                    isError: msg.isError,
                    isFa: state.isRtl,
                    onOpenBrawler: (id) {
                      state.setTab(1);
                    },
                  );
                },
              ),
            ),

            // Localized Smart Action Chips
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: prompts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) => StarrPressable(
                  borderRadius: 10,
                  onTap: state.isAiTyping ? null : () => _sendPrompt(prompts[idx]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel1,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: ObsidianColors.borderSubtle),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      prompts[idx],
                      style: ObsidianTypography.microBadge(
                        locale,
                        color: ObsidianColors.textPrimary,
                      ).copyWith(fontSize: 11.5),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),

            if (_attachment != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          base64Decode(_attachment!.base64),
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: -6,
                        right: -6,
                        child: StarrPressable(
                          borderRadius: 99,
                          onTap: () => setState(() => _attachment = null),
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: const BoxDecoration(
                              color: ObsidianColors.softRed,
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

            // Clean Matte Input Composer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: ObsidianColors.surfaceLevel1,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: ObsidianColors.borderSubtle),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StarrPressable(
                      borderRadius: 12,
                      onTap: _attachScreenshot,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: ObsidianColors.surfaceLevel2,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ObsidianColors.borderSubtle),
                        ),
                        child: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 19,
                          color: ObsidianColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        minLines: 1,
                        maxLines: 4,
                        style: ObsidianTypography.bodyMedium(locale),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: l10n.aiInputHint,
                          contentPadding: const EdgeInsets.symmetric(vertical: 9),
                          hintStyle: ObsidianTypography.bodyMedium(
                            locale,
                            color: ObsidianColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StarrPressable(
                      borderRadius: 12,
                      hapticStyle: 'medium',
                      onTap: state.isAiTyping ? null : () => _sendPrompt(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: ObsidianColors.matteCyan,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.arrow_upward_rounded,
                          size: 20,
                          color: ObsidianColors.canvasPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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
    final maxW = MediaQuery.of(context).size.width * 0.80;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        constraints: BoxConstraints(maxWidth: maxW),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: const BoxDecoration(
          gradient: ObsidianColors.userBubbleGradient,
          borderRadius: BorderRadiusDirectional.only(
            topStart: Radius.circular(14),
            topEnd: Radius.circular(14),
            bottomStart: Radius.circular(14),
            bottomEnd: Radius.circular(4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.imageBase64 != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  base64Decode(message.imageBase64!),
                  height: 120,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              message.text,
              style: ObsidianTypography.bodyMedium(locale, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiBubble extends StatelessWidget {
  const _AiBubble({
    required this.text,
    required this.toolEvents,
    required this.brawlerRefs,
    required this.widgets,
    required this.isFa,
    this.isError = false,
    this.onOpenBrawler,
  });

  final String text;
  final List<ToolEventModel> toolEvents;
  final List<BrawlerInlineRefModel> brawlerRefs;
  final List<ChatWidgetModel> widgets;
  final bool isFa;
  final bool isError;
  final ValueChanged<int>? onOpenBrawler;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final maxW = MediaQuery.of(context).size.width * 0.92;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        constraints: BoxConstraints(maxWidth: maxW),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: ObsidianColors.surfaceLevel1,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isError
                ? ObsidianColors.softRed.withValues(alpha: 0.45)
                : ObsidianColors.borderSubtle,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (toolEvents.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: toolEvents.map((ev) {
                  return Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel2,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: ObsidianColors.borderSubtle),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          ev.status == 'error'
                              ? Icons.error_outline_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 12,
                          color: ev.status == 'error'
                              ? ObsidianColors.softRed
                              : ObsidianColors.matteGreen,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isFa ? ev.labelFa : ev.labelEn,
                          style: ObsidianTypography.microBadge(
                            locale,
                            color: ObsidianColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],
            MarkdownBody(
              data: text,
              selectable: true,
              styleSheet: MarkdownStyleSheet(
                p: ObsidianTypography.bodyMedium(locale),
                strong: ObsidianTypography.bodyMedium(
                  locale,
                  color: ObsidianColors.matteGold,
                ).copyWith(fontWeight: FontWeight.w800),
                code: ObsidianTypography.mono(
                  fontSize: 12,
                  color: ObsidianColors.matteCyan,
                ),
                codeblockDecoration: BoxDecoration(
                  color: ObsidianColors.canvasPrimary,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            // Native Generative UI interactive cards
            ...widgets.map(
              (w) => GenerativeChatWidgetCard(
                widgetModel: w,
                isFa: isFa,
                onOpenBrawler: onOpenBrawler,
              ),
            ),
            if (brawlerRefs.isNotEmpty && widgets.isEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: brawlerRefs.map((ref) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel2,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: ObsidianColors.borderSubtle),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StarrNetworkImage(
                          url: ref.portraitUrl,
                          width: 26,
                          height: 26,
                        ),
                        const SizedBox(width: 6),
                        LtrText(
                          '${ref.name} P${ref.power}',
                          style: ObsidianTypography.microBadge(
                            locale,
                            color: ObsidianColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
