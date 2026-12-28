import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _refreshSpinController;

  @override
  void initState() {
    super.initState();
    _refreshSpinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void dispose() {
    _refreshSpinController.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    _refreshSpinController.forward(from: 0);
    await widget.appState.refreshAccount();
  }

  void _openRecentPerformanceSheet() {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final stats = widget.appState.historyStats;
    final isFa = widget.appState.isRtl;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.78),
        decoration: const BoxDecoration(
          color: ObsidianColors.surfaceLevel1,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: ObsidianColors.borderSubtle)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ObsidianColors.borderHighlight,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(l10n.pySheetTitle, style: ObsidianTypography.titleMedium(locale)),
              const SizedBox(height: 12),
              if (stats.modeBreakdown.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    isFa
                        ? 'هنوز بازی ذخیره‌شده‌ای وجود ندارد. با دکمه به‌روزرسانی، تاریخچه واقعی مسابقات دریافت می‌شود.'
                        : 'No stored matches yet. Refresh to sync your live battle log.',
                    style: ObsidianTypography.bodyMedium(
                      locale,
                      color: ObsidianColors.textSecondary,
                    ),
                  ),
                )
              else ...[
                Text(
                  l10n.pyModeMasteryTitle,
                  style: ObsidianTypography.labelSmall(
                    locale,
                    color: ObsidianColors.matteGold,
                  ),
                ),
                const SizedBox(height: 8),
                ...stats.modeBreakdown.take(6).map((m) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ObsidianColors.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: LtrText(
                                m.mode,
                                style: ObsidianTypography.labelSmall(
                                  locale,
                                  color: ObsidianColors.textPrimary,
                                ),
                              ),
                            ),
                            LtrText(
                              '${m.wins}/${m.matches}  •  ${m.winRate.toStringAsFixed(0)}%',
                              style: ObsidianTypography.mono(
                                fontSize: 11,
                                color: m.winRate >= 50
                                    ? ObsidianColors.matteGreen
                                    : ObsidianColors.softRed,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: (m.winRate / 100).clamp(0.0, 1.0),
                            minHeight: 6,
                            backgroundColor: ObsidianColors.canvasPrimary,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              m.winRate >= 50
                                  ? ObsidianColors.matteGreen
                                  : ObsidianColors.softRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;
    final player = state.player;
    final analysis = state.analysis;
    final stats = state.historyStats;

    if (player == null || analysis == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            StarrShimmer(width: double.infinity, height: 148, borderRadius: 18),
            SizedBox(height: 12),
            StarrShimmer(width: double.infinity, height: 96, borderRadius: 16),
            SizedBox(height: 12),
            StarrShimmer(width: double.infinity, height: 112, borderRadius: 16),
          ],
        ),
      );
    }

    final nextGoal = analysis.milestones.nextRewardTier;
    final topUpgrade = analysis.upgradePriorities.isNotEmpty
        ? analysis.upgradePriorities.first
        : null;
    final easyPush = analysis.milestones.easyPushBrawlers.isNotEmpty
        ? analysis.milestones.easyPushBrawlers.first
        : null;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Compact Refined Player Profile Card (100% real data only!)
            GlassCard(
              borderRadius: ObsidianRadii.majorCard,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: ObsidianColors.surfaceLevel2,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: ObsidianColors.borderHighlight),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: StarrNetworkImage(
                            url: player.iconUrl,
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LtrText(
                              player.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.titleMedium(locale).copyWith(
                                color: ObsidianColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                LtrText(
                                  player.tag,
                                  style: ObsidianTypography.mono(
                                    fontSize: 11,
                                    color: ObsidianColors.textSecondary,
                                  ),
                                ),
                                if (player.club != null &&
                                    player.club!.name.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ObsidianColors.surfaceLevel2,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: ObsidianColors.borderSubtle,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (player.club!.badgeUrl.isNotEmpty) ...[
                                          StarrNetworkImage(
                                            url: player.club!.badgeUrl,
                                            width: 12,
                                            height: 12,
                                          ),
                                          const SizedBox(width: 4),
                                        ],
                                        LtrText(
                                          player.club!.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: ObsidianTypography.microBadge(
                                            locale,
                                            color: ObsidianColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (player.isDemo
                                            ? ObsidianColors.matteGold
                                            : ObsidianColors.matteGreen)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    player.isDemo
                                        ? l10n.demoDataBadge
                                        : l10n.liveApiBadge,
                                    style: ObsidianTypography.microBadge(
                                      locale,
                                      color: player.isDemo
                                          ? ObsidianColors.matteGold
                                          : ObsidianColors.matteGreen,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      StarrPressable(
                        borderRadius: 10,
                        onTap: _handleRefresh,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: ObsidianColors.surfaceLevel2,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: ObsidianColors.borderSubtle),
                          ),
                          child: RotationTransition(
                            turns: _refreshSpinController,
                            child: const Icon(
                              Icons.refresh_rounded,
                              size: 18,
                              color: ObsidianColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      StarrPressable(
                        borderRadius: 10,
                        onTap: () => state.toggleLocale(),
                        child: Container(
                          width: 40,
                          height: 34,
                          decoration: BoxDecoration(
                            color: ObsidianColors.surfaceLevel2,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: ObsidianColors.borderSubtle),
                          ),
                          alignment: Alignment.center,
                          child: LtrText(
                            state.isRtl ? 'EN' : 'FA',
                            style: ObsidianTypography.mono(
                              fontSize: 11,
                              color: ObsidianColors.matteGold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Compact real trophies + peak + session delta row
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ObsidianColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        SvgPicture.asset('assets/icons/trophy.svg', width: 22, height: 22),
                        const SizedBox(width: 8),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: StarrAnimatedCounter(
                            value: player.trophies,
                            style: ObsidianTypography.mono(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: ObsidianColors.matteGold,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              l10n.highestTrophies,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.textMuted,
                              ),
                            ),
                            LtrText(
                              StarrAnimatedCounter.formatComma(player.highestTrophies),
                              style: ObsidianTypography.mono(
                                fontSize: 12,
                                color: ObsidianColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Compact 3v3 / Solo / Duo win counters
                  Row(
                    children: [
                      Expanded(
                        child: _CompactWinPill(
                          label: l10n.wins3v3,
                          value: player.threeVsThreeVictories,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CompactWinPill(
                          label: l10n.winsSolo,
                          value: player.soloVictories,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CompactWinPill(
                          label: l10n.winsDuo,
                          value: player.duoVictories,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 2. Roster & Account Score Summary (real counts only)
            Row(
              children: [
                Expanded(
                  child: GlassCard(
                    borderRadius: ObsidianRadii.card,
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.isRtl ? 'موجودی براولرها' : 'Roster Depth',
                          style: ObsidianTypography.microBadge(
                            locale,
                            color: ObsidianColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        LtrText(
                          '${player.ownedBrawlersCount} / ${player.totalBrawlersInGame > 0 ? player.totalBrawlersInGame : player.ownedBrawlersCount}',
                          style: ObsidianTypography.mono(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: ObsidianColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        LtrText(
                          'P11: ${player.power11Count}  •  HC: ${player.hyperchargeCount}',
                          style: ObsidianTypography.mono(
                            fontSize: 10.5,
                            color: ObsidianColors.matteGold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlassCard(
                    borderRadius: ObsidianRadii.card,
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      children: [
                        PowerRingGauge(
                          score: analysis.powerIndex.overallScore,
                          size: 46,
                          strokeWidth: 4,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.powerIndexLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: ObsidianColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              LtrText(
                                analysis.powerIndex.grade,
                                style: ObsidianTypography.mono(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: ObsidianColors.matteGold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 3. Trophy Road Progress Bar
            GlassCard(
              borderRadius: ObsidianRadii.card,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        l10n.trophyRoad,
                        style: ObsidianTypography.labelSmall(
                          locale,
                          color: ObsidianColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      LtrText(
                        '${nextGoal.progressPercent.round()}%',
                        style: ObsidianTypography.mono(
                          fontSize: 11.5,
                          color: ObsidianColors.matteGold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: (nextGoal.progressPercent / 100).clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: ObsidianColors.surfaceLevel2,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        ObsidianColors.matteGold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.trophiesToNextReward(
                      StarrAnimatedCounter.formatComma(nextGoal.remaining),
                    ),
                    style: ObsidianTypography.microBadge(
                      locale,
                      color: ObsidianColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 4. Real Recent Performance Card (backed by local HistoryStore + live battlelog)
            StarrPressable(
              borderRadius: ObsidianRadii.card,
              onTap: _openRecentPerformanceSheet,
              child: GlassCard(
                borderRadius: ObsidianRadii.card,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.pyIntelTitle,
                          style: ObsidianTypography.titleMedium(locale).copyWith(fontSize: 14.5),
                        ),
                        const Spacer(),
                        if (stats.totalStoredMatches > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: ObsidianColors.matteGreen.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: LtrText(
                              '${stats.totalStoredMatches} Matches',
                              style: ObsidianTypography.mono(
                                fontSize: 10,
                                color: ObsidianColors.matteGreen,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (stats.recentResults.isEmpty)
                      Text(
                        state.isRtl
                            ? 'با اتصال تگ واقعی و به‌روزرسانی، نرخ برد، روند و حریف سخت اخیرت اینجا ذخیره و تحلیل می‌شود.'
                            : 'Connect a live tag to store and track real win rate, streak, and top opponent.',
                        style: ObsidianTypography.microBadge(
                          locale,
                          color: ObsidianColors.textSecondary,
                        ).copyWith(fontSize: 11.5, height: 1.45),
                      )
                    else ...[
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: stats.recentResults.map((r) {
                            final c = r == 'W'
                                ? ObsidianColors.matteGreen
                                : r == 'D'
                                    ? ObsidianColors.textMuted
                                    : ObsidianColors.softRed;
                            return Container(
                              width: 19,
                              height: 19,
                              decoration: BoxDecoration(
                                color: c.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(color: c.withValues(alpha: 0.6)),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                r,
                                style: ObsidianTypography.mono(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: c,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              label: l10n.pyRecentWr,
                              value: '${stats.winRate.toStringAsFixed(1)}%',
                              color: ObsidianColors.matteGold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MetricTile(
                              label: l10n.pyStreakLabel,
                              value: stats.currentStreak > 0
                                  ? '+${stats.currentStreak}W'
                                  : stats.currentStreak < 0
                                      ? '${stats.currentStreak.abs()}L'
                                      : '0',
                              color: stats.currentStreak >= 0
                                  ? ObsidianColors.matteGreen
                                  : ObsidianColors.softRed,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MetricTile(
                              label: state.isRtl ? 'تغییر کاپ' : 'Delta',
                              value:
                                  '${stats.netBattleTrophyDelta >= 0 ? '+' : ''}${stats.netBattleTrophyDelta}',
                              color: stats.netBattleTrophyDelta >= 0
                                  ? ObsidianColors.matteGreen
                                  : ObsidianColors.softRed,
                            ),
                          ),
                        ],
                      ),
                      if (stats.nemesisName != null && stats.nemesisName!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: ObsidianColors.surfaceLevel2,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: ObsidianColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              if (stats.nemesisPortraitUrl != null) ...[
                                StarrNetworkImage(
                                  url: stats.nemesisPortraitUrl!,
                                  width: 26,
                                  height: 26,
                                ),
                                const SizedBox(width: 8),
                              ],
                              Text(
                                l10n.pyNemesisAlert,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: ObsidianColors.textSecondary,
                                ),
                              ),
                              const Spacer(),
                              LtrText(
                                '${stats.nemesisName!} (${stats.nemesisLosses}L)',
                                style: ObsidianTypography.mono(
                                  fontSize: 11,
                                  color: ObsidianColors.softRed,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 5. Compact Next Upgrade Priority Card (no internal tech buzzwords!)
            GlassCard(
              borderRadius: ObsidianRadii.card,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.rustAiInsightTitle,
                    style: ObsidianTypography.titleMedium(locale).copyWith(fontSize: 14.5),
                  ),
                  const SizedBox(height: 8),
                  if (topUpgrade != null)
                    Row(
                      children: [
                        Text(
                          '${l10n.topUpgradeLabel}: ',
                          style: ObsidianTypography.microBadge(
                            locale,
                            color: ObsidianColors.textSecondary,
                          ),
                        ),
                        LtrText(
                          '${topUpgrade.name} (P${topUpgrade.currentPower} -> 11)',
                          style: ObsidianTypography.mono(
                            fontSize: 11.5,
                            color: ObsidianColors.matteGold,
                          ),
                        ),
                      ],
                    ),
                  if (easyPush != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${l10n.easyPushLabel}: ',
                          style: ObsidianTypography.microBadge(
                            locale,
                            color: ObsidianColors.textSecondary,
                          ),
                        ),
                        LtrText(
                          '${easyPush.name} (+${easyPush.gainPotential})',
                          style: ObsidianTypography.mono(
                            fontSize: 11.5,
                            color: ObsidianColors.matteGreen,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  PrimaryGradientButton(
                    height: 44,
                    label: l10n.openFullAiAnalysis,
                    icon: Icons.auto_awesome_rounded,
                    backgroundColor: ObsidianColors.matteCyan,
                    onTap: () => state.openAiCoachWithPrompt(
                      prompt: l10n.aiPromptPower11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactWinPill extends StatelessWidget {
  const _CompactWinPill({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
      child: Column(
        children: [
          LtrText(
            StarrAnimatedCounter.formatComma(value),
            style: ObsidianTypography.mono(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: ObsidianColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ObsidianTypography.microBadge(
              locale,
              color: ObsidianColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
      child: Column(
        children: [
          LtrText(
            value,
            style: ObsidianTypography.mono(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ObsidianTypography.microBadge(
              locale,
              color: ObsidianColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
