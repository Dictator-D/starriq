import 'package:flutter/material.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/ask_coach_sheet.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/progression_data.dart';

/// Interactive 24-node vertical Fame Timeline auto-scrolled to the player's active tier.
Future<void> showFameTimelineSheet(
  BuildContext context,
  StarrAppState state,
  PlayerProfileModel player,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _FameTimelineSheet(appState: state, player: player),
  );
}

class _FameTimelineSheet extends StatefulWidget {
  const _FameTimelineSheet({required this.appState, required this.player});

  final StarrAppState appState;
  final PlayerProfileModel player;

  @override
  State<_FameTimelineSheet> createState() => _FameTimelineSheetState();
}

class _FameTimelineSheetState extends State<_FameTimelineSheet> {
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      final info = ProgressionData.resolveFameProgress(
        widget.player.fameTier,
        widget.player.famePoints,
      );
      final targetOffset = (info.levelIndex * 86.0 - 120.0)
          .clamp(0.0, _scrollCtrl.position.maxScrollExtent);
      _scrollCtrl.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Color _hex(String raw) {
    final clean = raw.replaceAll('#', '');
    final parsed = int.tryParse(clean.length == 6 ? 'FF$clean' : clean, radix: 16);
    return Color(parsed ?? 0xFFEAB949);
  }

  String _fmt(int n) => n.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final l10n = AppLocalizations.of(context);
    final isRtl = widget.appState.isRtl;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final surface = isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfaceElevated;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderElevated;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;

    final info = ProgressionData.resolveFameProgress(
      widget.player.fameTier,
      widget.player.famePoints,
    );
    final levels = ProgressionData.fameLevels2026;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.86),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              AssetRegistry.fameEmblemWidget(widget.player.fameTier, size: 42),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRtl ? 'مسیر کامل فیم (۲۴ رده)' : 'Full Fame Timeline (24 Levels)',
                      style: ObsidianTypography.titleLarge(locale, color: primaryInk).copyWith(fontSize: 17),
                    ),
                    LtrText(
                      '${info.tierName} • ${_fmt(widget.player.famePoints)} pts',
                      style: ObsidianTypography.mono(
                        fontSize: 11.5,
                        color: ObsidianColors.champagneGold,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: secondaryInk),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              physics: const BouncingScrollPhysics(),
              itemCount: levels.length,
              itemBuilder: (_, idx) {
                final lvl = levels[idx];
                final completed = idx < info.levelIndex;
                final active = idx == info.levelIndex;
                final accent = _hex(lvl.accentHex);

                return SizedBox(
                  height: 86,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 30,
                        child: Column(
                          children: [
                            Expanded(
                              child: Container(
                                width: 2,
                                color: idx == 0
                                    ? Colors.transparent
                                    : (completed || active ? accent : border),
                              ),
                            ),
                            Container(
                              width: active ? 18 : 12,
                              height: active ? 18 : 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: completed
                                    ? ObsidianColors.emeraldMint
                                    : active
                                        ? ObsidianColors.champagneGold
                                        : inset,
                                border: Border.all(
                                  color: completed
                                      ? ObsidianColors.emeraldMint
                                      : active
                                          ? ObsidianColors.champagneHighlight
                                          : border,
                                  width: active ? 2.5 : 1.5,
                                ),
                              ),
                              child: completed
                                  ? const Icon(Icons.check_rounded, size: 8, color: Colors.black)
                                  : null,
                            ),
                            Expanded(
                              child: Container(
                                width: 2,
                                color: idx == levels.length - 1
                                    ? Colors.transparent
                                    : (completed ? accent : border),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 5),
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                          decoration: BoxDecoration(
                            color: active
                                ? ObsidianColors.champagneGold.withValues(alpha: 0.12)
                                : completed
                                    ? ObsidianColors.emeraldMint.withValues(alpha: 0.06)
                                    : inset,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: active
                                  ? ObsidianColors.champagneGold.withValues(alpha: 0.55)
                                  : completed
                                      ? ObsidianColors.emeraldMint.withValues(alpha: 0.3)
                                      : border,
                            ),
                          ),
                          child: Row(
                            children: [
                              AssetRegistry.fameEmblemWidget(lvl.tierName, size: 34),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: LtrText(
                                            isRtl ? lvl.labelFa : lvl.labelEn,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: ObsidianTypography.labelSmall(
                                              locale,
                                              color: active
                                                  ? ObsidianColors.champagneGold
                                                  : completed
                                                      ? primaryInk
                                                      : secondaryInk,
                                            ),
                                          ),
                                        ),
                                        if (lvl.isNewest && lvl.subLevel == 3) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: ObsidianColors.starrViolet.withValues(alpha: 0.16),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(
                                                color: ObsidianColors.starrViolet.withValues(alpha: 0.4),
                                              ),
                                            ),
                                            child: Text(
                                              isRtl ? 'جدیدترین رده' : 'NEWEST',
                                              style: ObsidianTypography.microBadge(
                                                locale,
                                                color: ObsidianColors.starrVioletSoft,
                                              ).copyWith(fontSize: 9),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isRtl ? lvl.rewardFa : lvl.rewardEn,
                                      style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                                    ),
                                    if (active) ...[
                                      const SizedBox(height: 4),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(99),
                                        child: LinearProgressIndicator(
                                          value: info.progress,
                                          minHeight: 4,
                                          backgroundColor: border,
                                          valueColor: const AlwaysStoppedAnimation(
                                            ObsidianColors.champagneGold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  LtrText(
                                    _fmt(lvl.minPoints),
                                    style: ObsidianTypography.mono(
                                      fontSize: 10.5,
                                      color: active ? ObsidianColors.champagneGold : secondaryInk,
                                    ),
                                  ),
                                  if (active)
                                    Text(
                                      isRtl
                                          ? '${_fmt(info.remainingPoints)} مانده'
                                          : '${_fmt(info.remainingPoints)} left',
                                      style: ObsidianTypography.microBadge(
                                        locale,
                                        color: ObsidianColors.champagneHighlight,
                                      ).copyWith(fontSize: 9.5),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          PrimaryGradientButton(
            label: isRtl ? 'مشاوره کردیت و فیم با مربی' : l10n.sendToCoach,
            backgroundColor: ObsidianColors.champagneGold,
            onTap: () {
              final state = widget.appState;
              final tierName = info.tierName;
              final pts = widget.player.famePoints;
              Navigator.pop(context);
              showAskCoachSheet(
                context,
                state,
                CoachContextEntity(
                  kind: 'fame',
                  title: isRtl ? info.labelFa : tierName,
                  subtitle: '${StarrFormatters.formatInt(pts, isFa: isRtl)} pts',
                  localAsset: AssetRegistry.fameAsset(tierName),
                  accentColor: ObsidianColors.champagneGold,
                  suggestionsFa: const [
                    'کردیت‌هامو بذارم روی براولر جدید یا فیم؟',
                    'تا رده بعدی فیم چقدر مونده؟',
                    'سریع‌ترین راه جمع کردن کردیت چیه؟',
                  ],
                  suggestionsEn: const [
                    'Should I save Credits for new brawlers or Fame?',
                    'How far am I from the next Fame tier?',
                    'What is the fastest way to farm Credits?',
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
