import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/progression_data.dart';
import 'resources_sheet.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPendingSheet());
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPendingSheet());
  }

  void _checkPendingSheet() {
    final sheet = widget.appState.consumePendingDashboardSheet();
    if (!mounted || sheet == null) return;
    final player = widget.appState.player;
    if (sheet == 'resources') {
      showResourcesManagerSheet(context, widget.appState);
    } else if (sheet == 'trophy_road' && player != null) {
      _showTrophyRoadSheet(player);
    } else if (sheet == 'fame' && player != null) {
      _showFameSheet(player);
    }
  }

  void _showTrophyRoadSheet(PlayerProfileModel player) {
    final tr = ProgressionData.getWindowForTrophies(player.trophies);
    final isRtl = widget.appState.isRtl;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final locale = Localizations.localeOf(ctx);
        final l10n = AppLocalizations.of(ctx);
        return Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.78),
          decoration: const BoxDecoration(
            color: ObsidianColors.surfaceLevel1,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: ObsidianColors.borderHighlight)),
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
                    color: ObsidianColors.borderHighlight,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SvgPicture.asset('assets/icons/trophy.svg', width: 22, height: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.trophyRoadTitle,
                      style: ObsidianTypography.titleLarge(locale).copyWith(fontSize: 18),
                    ),
                  ),
                  LtrText(
                    _fmt(player.trophies),
                    style: ObsidianTypography.mono(fontSize: 14, color: ObsidianColors.matteGold),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  itemCount: tr.window.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final m = tr.window[i];
                    final reached = player.trophies >= m.trophies;
                    final label = isRtl ? m.rewardLabelFa : m.rewardLabelEn;
                    return StarrPressable(
                      borderRadius: 14,
                      onTap: () {
                        Navigator.pop(ctx);
                        widget.appState.openAiCoachWithPrompt(
                          prompt: isRtl
                              ? 'برای رسیدن به جایزه ${m.trophies} کاپ ($label) توی تروفی رود چطور سریع‌تر پوش بدم؟'
                              : 'What is the fastest path to reach the ${m.trophies} Trophy Road reward ($label)?',
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: ObsidianColors.surfaceLevel2,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: reached
                                ? ObsidianColors.matteGreen.withValues(alpha: 0.45)
                                : m.isMajor
                                    ? ObsidianColors.matteGold.withValues(alpha: 0.45)
                                    : ObsidianColors.borderSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            StarrNetworkImage(url: m.iconUrl, width: 34, height: 34),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      LtrText(
                                        _fmt(m.trophies),
                                        style: ObsidianTypography.mono(
                                          fontSize: 13.5,
                                          color: reached
                                              ? ObsidianColors.matteGreen
                                              : ObsidianColors.matteGold,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (reached)
                                        const Icon(Icons.check_circle_rounded,
                                            size: 14, color: ObsidianColors.matteGreen),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$label (${m.amountLabel})',
                                    style: ObsidianTypography.microBadge(
                                      locale,
                                      color: ObsidianColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: ObsidianColors.textMuted,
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
      },
    );
  }

  void _showFameSheet(PlayerProfileModel player) {
    final fameInfo = ProgressionData.resolveFameProgress(player.fameTier, player.famePoints);
    final isRtl = widget.appState.isRtl;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final locale = Localizations.localeOf(ctx);
        final l10n = AppLocalizations.of(ctx);
        return Container(
          decoration: const BoxDecoration(
            color: ObsidianColors.surfaceLevel1,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: ObsidianColors.borderHighlight)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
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
              const SizedBox(height: 14),
              Row(
                children: [
                  StarrNetworkImage(
                    url: player.fameEmblemUrl.isNotEmpty
                        ? player.fameEmblemUrl
                        : fameInfo.emblemUrl,
                    width: 48,
                    height: 48,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.fameTitle,
                            style: ObsidianTypography.microBadge(locale,
                                color: ObsidianColors.textMuted)),
                        LtrText(
                          fameInfo.tierName,
                          style: ObsidianTypography.titleLarge(locale).copyWith(
                            fontSize: 18,
                            color: ObsidianColors.matteGold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  LtrText(
                    '${_fmt(player.famePoints)} pts',
                    style: ObsidianTypography.mono(fontSize: 13, color: ObsidianColors.textPrimary),
                  ),
                  LtrText(
                    '${fameInfo.nextTierName} (${_fmt(fameInfo.nextPoints)})',
                    style: ObsidianTypography.mono(fontSize: 11, color: ObsidianColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: fameInfo.progress,
                  minHeight: 9,
                  backgroundColor: ObsidianColors.surfaceLevel2,
                  valueColor: const AlwaysStoppedAnimation<Color>(ObsidianColors.matteGold),
                ),
              ),
              const SizedBox(height: 16),
              PrimaryGradientButton(
                label: l10n.sendToCoach,
                backgroundColor: ObsidianColors.matteCyan,
                onTap: () {
                  Navigator.pop(ctx);
                  widget.appState.openAiCoachWithPrompt(
                    prompt: isRtl
                        ? 'وضعیت Fame من (${fameInfo.tierName} با ${player.famePoints} امتیاز) رو بررسی کن و بگو چطور کردیت‌هام رو هوشمندانه خرج کنم.'
                        : 'Review my Fame status (${fameInfo.tierName}, ${player.famePoints} pts) and suggest how to manage future credits.',
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _fmt(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final pos = s.length - i;
      buf.write(s[i]);
      if (pos > 1 && pos % 3 == 1) buf.write(',');
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;
    final player = state.player;
    if (player == null) return const SizedBox.shrink();

    final analysis = state.analysis;
    final tr = ProgressionData.getWindowForTrophies(player.trophies);
    final topUpgrade = (analysis?.upgradePriorities ?? const []).isNotEmpty
        ? analysis!.upgradePriorities.first
        : null;
    final fameInfo = player.fameTier.isNotEmpty
        ? ProgressionData.resolveFameProgress(player.fameTier, player.famePoints)
        : null;

    // Proximity list for Prestige 1 chart (closest brawlers < 1000)
    final closest = player.brawlers
        .where((b) => b.trophies < 1000)
        .toList()
      ..sort((a, b) => (1000 - a.trophies).compareTo(1000 - b.trophies));
    final topClosest = closest.take(6).toList();

    // Power distribution counts
    final p11 = player.brawlers.where((b) => b.power >= 11).length;
    final p10 = player.brawlers.where((b) => b.power == 10).length;
    final p9 = player.brawlers.where((b) => b.power == 9).length;
    final pLow = player.brawlers.where((b) => b.power <= 8).length;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: ObsidianColors.matteGold,
        backgroundColor: ObsidianColors.surfaceLevel1,
        onRefresh: state.refreshAccount,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 126),
          children: [
            // Compact Player Header + Resources Button
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: ObsidianColors.matteGold, width: 1.5),
                  ),
                  child: ClipOval(
                    child: StarrNetworkImage(url: player.iconUrl, width: 40, height: 40, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LtrText(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ObsidianTypography.titleMedium(locale),
                      ),
                      Row(
                        children: [
                          LtrText(
                            player.tag,
                            style: ObsidianTypography.mono(
                              fontSize: 11,
                              color: ObsidianColors.textSecondary,
                            ),
                          ),
                          if (player.club != null && player.club!.name.isNotEmpty) ...[
                            const Text('  •  ', style: TextStyle(color: ObsidianColors.textMuted, fontSize: 10)),
                            Flexible(
                              child: LtrText(
                                player.club!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: ObsidianColors.matteGold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                // Compact Resources button (no fake defaults)
                StarrPressable(
                  borderRadius: 11,
                  onTap: () => showResourcesManagerSheet(context, state),
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel1,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: state.resources.hasValues
                            ? ObsidianColors.matteGold.withValues(alpha: 0.45)
                            : ObsidianColors.borderSubtle,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset('assets/icons/coin.svg', width: 15, height: 15),
                        const SizedBox(width: 5),
                        Text(
                          l10n.resourcesButton,
                          style: ObsidianTypography.microBadge(
                            locale,
                            color: ObsidianColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                StarrPressable(
                  borderRadius: 10,
                  onTap: state.isSyncing ? null : state.refreshAccount,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel1,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: ObsidianColors.borderSubtle),
                    ),
                    child: state.isSyncing
                        ? const Padding(
                            padding: EdgeInsets.all(10),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ObsidianColors.matteGold,
                            ),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            size: 18,
                            color: ObsidianColors.textSecondary,
                          ),
                  ),
                ),
              ],
            ),

            // Recorded Resources Mini-Strip (ONLY shown if user explicitly entered/scanned them!)
            if (state.resources.hasValues) ...[
              const SizedBox(height: 10),
              StarrPressable(
                borderRadius: 14,
                onTap: () => showResourcesManagerSheet(context, state),
                child: GlassCard(
                  borderRadius: 14,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _MiniResChip(asset: 'assets/icons/coin.svg', value: _fmt(state.resources.coins)),
                      _MiniResChip(asset: 'assets/icons/gem.svg', value: _fmt(state.resources.gems)),
                      _MiniResChip(asset: 'assets/icons/power_point.svg', value: _fmt(state.resources.powerPoints)),
                      _MiniResChip(asset: 'assets/icons/bling.svg', value: _fmt(state.resources.bling)),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Compact Profile Stats Card (Trophies + 3v3 / Solo / Duo)
            GlassCard(
              borderRadius: 18,
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      SvgPicture.asset('assets/icons/trophy.svg', width: 26, height: 26),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LtrText(
                              _fmt(player.trophies),
                              style: ObsidianTypography.mono(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: ObsidianColors.matteGold,
                              ),
                            ),
                            LtrText(
                              'Peak ${_fmt(player.highestTrophies)}',
                              style: ObsidianTypography.mono(
                                fontSize: 11,
                                color: ObsidianColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (analysis != null) PowerRingGauge(score: analysis.powerIndex.overallScore, size: 46),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _CompactWinPill(
                          label: l10n.victories3v3,
                          value: _fmt(player.threeVsThreeVictories),
                          color: ObsidianColors.matteCyan,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CompactWinPill(
                          label: l10n.victoriesSolo,
                          value: _fmt(player.soloVictories),
                          color: ObsidianColors.matteGreen,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CompactWinPill(
                          label: l10n.victoriesDuo,
                          value: _fmt(player.duoVictories),
                          color: ObsidianColors.matteGold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Accurate Trophy Road Progress Card (clickable!)
            StarrPressable(
              borderRadius: 16,
              onTap: () => _showTrophyRoadSheet(player),
              child: GlassCard(
                borderRadius: 16,
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        StarrNetworkImage(url: tr.next.iconUrl, width: 32, height: 32),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.trophyRoadTitle,
                                style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textPrimary),
                              ),
                              Text(
                                state.isRtl ? tr.next.rewardLabelFa : tr.next.rewardLabelEn,
                                style: ObsidianTypography.microBadge(locale, color: ObsidianColors.matteGold),
                              ),
                            ],
                          ),
                        ),
                        LtrText(
                          _fmt(tr.next.trophies),
                          style: ObsidianTypography.mono(fontSize: 14, color: ObsidianColors.matteGold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: tr.progress,
                        minHeight: 7,
                        backgroundColor: ObsidianColors.surfaceLevel2,
                        valueColor: const AlwaysStoppedAnimation<Color>(ObsidianColors.matteGold),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.trophyRoadLeft(_fmt((tr.next.trophies - player.trophies).clamp(0, 200000))),
                      style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Dual Ranked + Fame / Prestige Cards
            Row(
              children: [
                if (player.rankedCurrentTier.isNotEmpty)
                  Expanded(
                    child: GlassCard(
                      borderRadius: 16,
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          if (player.rankedCurrentEmblemUrl.isNotEmpty)
                            StarrNetworkImage(
                              url: player.rankedCurrentEmblemUrl,
                              width: 40,
                              height: 40,
                            ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l10n.rankedTitle,
                                    style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted)),
                                LtrText(
                                  player.rankedCurrentTier,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textPrimary),
                                ),
                                LtrText(
                                  '${player.rankedCurrentElo} ELO',
                                  style: ObsidianTypography.mono(fontSize: 10.5, color: ObsidianColors.matteCyan),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (player.rankedCurrentTier.isNotEmpty && fameInfo != null)
                  const SizedBox(width: 10),
                if (fameInfo != null)
                  Expanded(
                    child: StarrPressable(
                      borderRadius: 16,
                      onTap: () => _showFameSheet(player),
                      child: GlassCard(
                        borderRadius: 16,
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            StarrNetworkImage(
                              url: player.fameEmblemUrl.isNotEmpty
                                  ? player.fameEmblemUrl
                                  : fameInfo.emblemUrl,
                              width: 36,
                              height: 36,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(l10n.fameTitle,
                                      style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted)),
                                  LtrText(
                                    fameInfo.tierName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.matteGold),
                                  ),
                                  if (player.prestigeCount > 0)
                                    LtrText(
                                      'Prestige ${player.prestigeCount}',
                                      style: ObsidianTypography.mono(fontSize: 10, color: ObsidianColors.textSecondary),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 14),

            // Chart 1: Real Prestige Proximity to 1,000 Trophies
            if (topClosest.isNotEmpty)
              _ChartCard(
                title: l10n.chartPrestigeProx,
                onSendToCoach: () => state.openAiCoachWithPrompt(
                  prompt: state.isRtl
                      ? 'الان می‌خوام پرستیژ یک رو بزنم کدوم براولر سریع‌تر می‌رسه؟'
                      : 'Which brawler can reach Prestige 1 (1,000 trophies) fastest on my account?',
                ),
                child: SizedBox(
                  height: 155,
                  child: BarChart(
                    BarChartData(
                      maxY: 1000,
                      minY: 0,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 250,
                        getDrawingHorizontalLine: (_) => const FlLine(
                          color: ObsidianColors.borderSubtle,
                          strokeWidth: 0.8,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 34,
                            interval: 500,
                            getTitlesWidget: (v, _) => LtrText(
                              '${v.toInt()}',
                              style: ObsidianTypography.mono(fontSize: 9.5, color: ObsidianColors.textMuted),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final idx = v.toInt();
                              if (idx < 0 || idx >= topClosest.length) return const SizedBox.shrink();
                              final n = topClosest[idx].name;
                              return Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: LtrText(
                                  n.length > 6 ? n.substring(0, 6) : n,
                                  style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary)
                                      .copyWith(fontSize: 9.5),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => ObsidianColors.surfaceLevel2,
                          getTooltipItem: (group, _, rod, _) {
                            final b = topClosest[group.x.toInt()];
                            return BarTooltipItem(
                              '${b.name}\n${b.trophies} / 1000',
                              ObsidianTypography.mono(fontSize: 10.5, color: ObsidianColors.matteGold),
                            );
                          },
                        ),
                      ),
                      barGroups: List.generate(topClosest.length, (i) {
                        final b = topClosest[i];
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: b.trophies.toDouble(),
                              width: 18,
                              color: i == 0 ? ObsidianColors.matteGold : ObsidianColors.matteCyan,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 12),

            // Chart 2: Power Level Distribution
            _ChartCard(
              title: '${l10n.chartPowerDist}  (${player.ownedBrawlersCount}/${player.totalBrawlersInGame})',
              onSendToCoach: () => state.openAiCoachWithPrompt(
                prompt: state.isRtl
                    ? 'توزیع پاور اکانتم (${p11} پاور ۱۱، ${p10} پاور ۱۰، ${p9} پاور ۹ و ${pLow} زیر ۹) رو تحلیل کن.'
                    : 'Analyze my Power Level distribution ($p11 P11, $p10 P10, $p9 P9, $pLow <=P8).',
              ),
              child: SizedBox(
                height: 132,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    borderData: FlBorderData(show: false),
                    gridData: const FlGridData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, _) {
                            const labels = ['P11', 'P10', 'P9', '≤P8'];
                            final i = v.toInt();
                            if (i < 0 || i >= labels.length) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: LtrText(
                                labels[i],
                                style: ObsidianTypography.mono(fontSize: 10.5, color: ObsidianColors.textSecondary),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      _distBar(0, p11, ObsidianColors.matteGold),
                      _distBar(1, p10, ObsidianColors.matteCyan),
                      _distBar(2, p9, ObsidianColors.matteGreen),
                      _distBar(3, pLow, ObsidianColors.textMuted),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Chart 3: Trophy Trend Line (from local HistoryStore snapshots)
            _ChartCard(
              title: l10n.chartTrophyTrend,
              onSendToCoach: () => state.openAiCoachWithPrompt(
                prompt: state.isRtl
                    ? 'روند تغییر کاپ‌های اخیر اکانتم رو بررسی کن و بگو روی چی تمرکز کنم.'
                    : 'Analyze my recent trophy progression trend and suggest my next focus.',
              ),
              child: state.trophySnapshots.length >= 2
                  ? SizedBox(
                      height: 130,
                      child: LineChart(
                        LineChartData(
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          titlesData: const FlTitlesData(show: false),
                          lineBarsData: [
                            LineChartBarData(
                              isCurved: true,
                              color: ObsidianColors.matteGold,
                              barWidth: 2.5,
                              dotData: const FlDotData(show: true),
                              belowBarData: BarAreaData(
                                show: true,
                                color: ObsidianColors.matteGold.withValues(alpha: 0.12),
                              ),
                              spots: List.generate(
                                state.trophySnapshots.length,
                                (i) => FlSpot(
                                  i.toDouble(),
                                  state.trophySnapshots[i].trophies.toDouble(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        state.isRtl
                            ? 'با هر بار باز کردن یا رفرش اپ، نقاط واقعی روند کاپ اینجا ثبت می‌شوند.'
                            : 'Real trophy trend points are recorded automatically each time you refresh.',
                        style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted)
                            .copyWith(fontSize: 11.5),
                      ),
                    ),
            ),

            // Chart 4: Mode Win-Rate Breakdown (from real battlelog)
            if (state.historyStats.modeBreakdown.isNotEmpty) ...[
              const SizedBox(height: 12),
              _ChartCard(
                title: l10n.chartModeWinRate,
                onSendToCoach: () => state.openAiCoachWithPrompt(
                  prompt: state.isRtl ? l10n.chipBattleLog : l10n.chipBattleLog,
                ),
                child: Column(
                  children: state.historyStats.modeBreakdown.take(5).map((m) {
                    final color = m.winRate >= 60
                        ? ObsidianColors.matteGreen
                        : m.winRate >= 48
                            ? ObsidianColors.matteGold
                            : ObsidianColors.softRed;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 96,
                            child: LtrText(
                              m.mode,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary),
                            ),
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: (m.winRate / 100).clamp(0.0, 1.0),
                                minHeight: 7,
                                backgroundColor: ObsidianColors.surfaceLevel2,
                                valueColor: AlwaysStoppedAnimation<Color>(color),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 46,
                            child: LtrText(
                              '${m.winRate.toStringAsFixed(0)}%',
                              textAlign: TextAlign.end,
                              style: ObsidianTypography.mono(fontSize: 11, color: color),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],

            if (topUpgrade != null) ...[
              const SizedBox(height: 12),
              StarrPressable(
                borderRadius: 16,
                onTap: () => state.openAiCoachWithPrompt(
                  prompt: state.isRtl
                      ? 'آیا ${topUpgrade.name} بهترین گزینه بعدی من برای آپگرید به پاور ۱۱ است؟'
                      : 'Is ${topUpgrade.name} my best next Power 11 upgrade?',
                ),
                child: GlassCard(
                  borderRadius: 16,
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      StarrNetworkImage(
                        url: 'https://cdn.brawlify.com/brawlers/borderless/${topUpgrade.id}.png',
                        width: 44,
                        height: 44,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.nextUpgradeTitle,
                              style: ObsidianTypography.microBadge(locale, color: ObsidianColors.matteGold),
                            ),
                            LtrText(
                              '${topUpgrade.name} (P${topUpgrade.currentPower} -> 11)',
                              style: ObsidianTypography.titleMedium(locale).copyWith(fontSize: 14.5),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: ObsidianColors.textMuted),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  BarChartGroupData _distBar(int x, int value, Color color) => BarChartGroupData(
        x: x,
        barRods: [
          BarChartRodData(
            toY: value.toDouble(),
            width: 28,
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      );
}

class _MiniResChip extends StatelessWidget {
  const _MiniResChip({required this.asset, required this.value});
  final String asset;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        children: [
          SvgPicture.asset(asset, width: 15, height: 15),
          const SizedBox(width: 4),
          Text(
            value,
            style: ObsidianTypography.mono(fontSize: 11.5, color: ObsidianColors.textPrimary),
          ),
        ],
      );
}

class _CompactWinPill extends StatelessWidget {
  const _CompactWinPill({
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
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
      child: Column(
        children: [
          LtrText(value, style: ObsidianTypography.mono(fontSize: 13.5, color: color)),
          const SizedBox(height: 2),
          Text(label, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted)),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.onSendToCoach,
    required this.child,
  });

  final String title;
  final VoidCallback onSendToCoach;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textPrimary),
                ),
              ),
              StarrPressable(
                borderRadius: 8,
                onTap: onSendToCoach,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: ObsidianColors.surfaceLevel2,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: ObsidianColors.borderSubtle),
                  ),
                  child: SvgPicture.asset(
                    'assets/icons/starriq_coach.svg',
                    width: 14,
                    height: 14,
                    colorFilter: const ColorFilter.mode(
                      ObsidianColors.matteGold,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
