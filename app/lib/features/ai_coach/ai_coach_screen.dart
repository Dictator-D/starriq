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

class AiCoachScreen extends StatefulWidget {
  const AiCoachScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends State<AiCoachScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  late final AnimationController _orbController;
  OptimizedScreenshotResult? _attachment;

  @override
  void initState() {
    super.initState();
    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prefilled = widget.appState.consumePendingAiPrompt();
      if (prefilled != null && prefilled.isNotEmpty) {
        _sendPrompt(prefilled);
      }
    });
  }

  @override
  void dispose() {
    _orbController.dispose();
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
        _scrollCtrl.position.maxScrollExtent + 220,
        duration: const Duration(milliseconds: 280),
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
      l10n.aiPromptPushForecast,
      l10n.aiPromptAudit,
      l10n.aiPromptGems,
      l10n.aiPromptPower11,
      l10n.aiPromptSeason,
    ];

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset > 0 ? bottomInset + 8 : 96),
        child: Column(
          children: [
            // Floating Glass Context Header (58px)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: GlassCard(
                height: 58,
                borderRadius: 18,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    AnimatedBuilder(
                      animation: _orbController,
                      builder: (_, __) => Transform.rotate(
                        angle: _orbController.value * 6.28318,
                        child: Container(
                          width: 36,
                          height: 36,
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: SweepGradient(
                              colors: [
                                ObsidianColors.starrCyan,
                                ObsidianColors.hyperPurple,
                                ObsidianColors.solarGold,
                                ObsidianColors.starrCyan,
                              ],
                            ),
                          ),
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: ObsidianColors.canvasPrimary,
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              size: 16,
                              color: ObsidianColors.starrCyan,
                            ),
                          ),
                        ),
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
                            textDirection: TextDirection.ltr,
                            style: ObsidianTypography.bodyMedium(locale).copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (player != null)
                            Text(
                              l10n.aiConnectedStatus(
                                player.tag,
                                StarrAnimatedCounter.formatComma(player.trophies),
                                StarrAnimatedCounter.formatComma(state.resources.gems),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.gemGreen,
                              ),
                            ),
                        ],
                      ),
                    ),
                    StarrPressable(
                      borderRadius: 999,
                      onTap: () => state.clearChat(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.delete_sweep_rounded,
                          size: 18,
                          color: ObsidianColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Focused Brawler Scope Banner if opened from Brawler Inspector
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
                        child: Text(
                          '${state.focusedBrawlerForAi!.name} (P${state.focusedBrawlerForAi!.power})',
                          textDirection: TextDirection.ltr,
                          style: ObsidianTypography.labelSmall(
                            locale,
                            color: ObsidianColors.starrCyan,
                          ),
                        ),
                      ),
                      StarrPressable(
                        borderRadius: 99,
                        onTap: () => state.clearFocusedBrawler(),
                        child: const Icon(Icons.close_rounded, size: 16, color: ObsidianColors.textMuted),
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
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                itemCount: state.messages.length + 1 + (state.isAiTyping ? 1 : 0),
                itemBuilder: (_, idx) {
                  if (idx == 0) {
                    return _AiBubble(
                      text: l10n.aiWelcomeMessage,
                      toolEvents: const [],
                      brawlerRefs: const [],
                    );
                  }
                  final msgIdx = idx - 1;
                  if (msgIdx >= state.messages.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Container(
                            height: 28,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: ObsidianColors.starrCyan.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: ObsidianColors.starrCyan.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: ObsidianColors.starrCyan,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l10n.aiToolExecuting,
                                  style: ObsidianTypography.microBadge(
                                    locale,
                                    color: ObsidianColors.starrCyan,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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
                    isError: msg.isError,
                  );
                },
              ),
            ),

            // Quick Smart Prompt Chips (height 38)
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: prompts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) => StarrPressable(
                  borderRadius: 12,
                  onTap: state.isAiTyping ? null : () => _sendPrompt(prompts[idx]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: ObsidianColors.starrCyan.withValues(alpha: 0.28),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      prompts[idx],
                      style: ObsidianTypography.labelSmall(
                        locale,
                        color: ObsidianColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Removable 56x56 Screenshot Attachment Preview
            if (_attachment != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          base64Decode(_attachment!.base64),
                          width: 56,
                          height: 56,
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
                              color: ObsidianColors.dangerRed,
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

            // Multimodal Vision & Input Composer Capsule
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GlassCard(
                borderRadius: 27,
                fillColor: ObsidianColors.surfaceLevel1,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StarrPressable(
                      borderRadius: 999,
                      onTap: _attachScreenshot,
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ObsidianColors.hyperPurple.withValues(alpha: 0.2),
                          border: Border.all(
                            color: ObsidianColors.hyperPurple.withValues(alpha: 0.45),
                          ),
                        ),
                        child: const Icon(
                          Icons.add_photo_alternate_rounded,
                          size: 20,
                          color: ObsidianColors.textPrimary,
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
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                          hintStyle: ObsidianTypography.bodyMedium(
                            locale,
                            color: ObsidianColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StarrPressable(
                      borderRadius: 999,
                      hapticStyle: 'medium',
                      onTap: state.isAiTyping ? null : () => _sendPrompt(),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: ObsidianColors.cyanActionGradient,
                        ),
                        child: const Icon(
                          Icons.arrow_upward_rounded,
                          size: 22,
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
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(
          gradient: ObsidianColors.userBubbleGradient,
          borderRadius: BorderRadiusDirectional.only(
            topStart: Radius.circular(18),
            topEnd: Radius.circular(18),
            bottomStart: Radius.circular(18),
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
    this.isError = false,
  });

  final String text;
  final List<ToolEventModel> toolEvents;
  final List<BrawlerInlineRefModel> brawlerRefs;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isFa = locale.languageCode == 'fa';
    final maxW = MediaQuery.of(context).size.width * 0.92;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        constraints: BoxConstraints(maxWidth: maxW),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ObsidianColors.aiBubbleFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: (isError ? ObsidianColors.dangerRed : ObsidianColors.starrCyan)
                .withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (toolEvents.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: toolEvents.map((ev) {
                  final isPythonTool = ev.tool == 'run_python_deep_audit' ||
                      ev.tool == 'simulate_trophy_push';
                  final chipColor = isPythonTool
                      ? const Color(0xFFFFD43B)
                      : ObsidianColors.starrCyan;
                  return Container(
                    height: 26,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: (isPythonTool
                              ? const Color(0xFF3776AB)
                              : ObsidianColors.starrCyan)
                          .withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: chipColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPythonTool
                              ? Icons.insights_rounded
                              : Icons.verified_rounded,
                          size: 13,
                          color: isPythonTool
                              ? chipColor
                              : ObsidianColors.gemGreen,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isFa ? ev.labelFa : ev.labelEn,
                          style: ObsidianTypography.microBadge(
                            locale,
                            color: chipColor,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
            ],
            MarkdownBody(
              data: text,
              selectable: true,
              styleSheet: MarkdownStyleSheet(
                p: ObsidianTypography.bodyMedium(locale),
                strong: ObsidianTypography.bodyMedium(
                  locale,
                  color: ObsidianColors.starrCyan,
                ).copyWith(fontWeight: FontWeight.w800),
                code: ObsidianTypography.mono(
                  fontSize: 12,
                  color: ObsidianColors.solarGold,
                ),
                codeblockDecoration: BoxDecoration(
                  color: ObsidianColors.canvasPrimary,
                  borderRadius: BorderRadius.circular(10),
                ),
                tableBorder: TableBorder.all(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
            ),
            if (brawlerRefs.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: brawlerRefs.map((ref) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StarrNetworkImage(
                          url: ref.portraitUrl,
                          width: 30,
                          height: 30,
                        ),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ref.name,
                              textDirection: TextDirection.ltr,
                              style: ObsidianTypography.labelSmall(
                                locale,
                                color: ObsidianColors.textPrimary,
                              ),
                            ),
                            Text(
                              'P${ref.power}',
                              textDirection: TextDirection.ltr,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.hyperPink,
                              ),
                            ),
                          ],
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
