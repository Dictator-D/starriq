import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/repositories/progression_data.dart';

/// Dedicated Esports Telemetry & Charts Hub containing all 5 real-data visualizations.
class StatsHubScreen extends StatelessWidget {
  const StatsHubScreen({super.key, required this.appState});

  final StarrAppState appState;

  String _localizeMode(String raw, bool isFa) {
    if (!isFa) return raw;
    return switch (raw.toLowerCase().trim()) {
      'gemgrab' || 'gem grab' => 'جم گرب',
      'brawlball' || 'brawl ball' => 'براول بال',
      'knockout' => 'ناک‌اوت',
      'bounty' => 'بانتی',
      'heist' => 'هایست',
      'hotzone' || 'hot zone' => 'هات‌زون',
      'soloshowdown' || 'solo showdown' => 'سولو شودان',
      'duoshowdown' || 'duo showdown' => 'دوئو شودان',
      'wipeout' => 'وایپ‌اوت',
      'duels' => 'دوئل',
      _ => raw,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final isRtl = appState.isRtl;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final player = appState.player;

    if (player == null) {
      return Scaffold(
        body: ObsidianCanvas(
          child: Center(
            child: Text(isRtl ? 'اکانتی متصل نیست.' : 'No account connected.'),
          ),
        ),
      );
    }

    // Nearest to 1,000 (excluding >= 1,000)
    final nearest = player.brawlers.where((b) => b.trophies < 1000).toList()
      ..sort((a, b) => b.trophies.compareTo(a.trophies));
    final topNearest = nearest.take(6).toList();

    // Power distribution
    final p11 = player.brawlers.where((b) => b.power >= 11).length;
    final p10 = player.brawlers.where((b) => b.power == 10).length;
    final p9 = player.brawlers.where((b) => b.power == 9).length;
    final pLow = player.brawlers.where((b) => b.power <= 8).length;
    final total = math.max(1, player.brawlers.length);

    final ownedP11Names = player.brawlers
        .where((b) => b.power >= 11)
        .map((b) => b.name.toLowerCase())
        .toSet();

    // Mode breakdown
    final modes = appState.historyStats.modeBreakdown.take(6).toList();
    final snapshots = appState.trophySnapshots;

    return Scaffold(
      body: ObsidianCanvas(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: primaryInk),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text(
                        l10n.statsHubTitle,
                        style: ObsidianTypography.titleLarge(locale, color: primaryInk),
                      ),
                    ),
                    if (appState.forensics != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: ObsidianColors.tacticalTeal.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: ObsidianColors.tacticalTeal.withValues(alpha: 0.35)),
                        ),
                        child: LtrText(
                          '${appState.forensics!.winRate.toStringAsFixed(0)}% WR',
                          style: ObsidianTypography.mono(fontSize: 11.5, color: ObsidianColors.tacticalTeal),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                  children: [
                    // 1. Trophy Trend Area Chart
                    _ChartShell(
                      title: l10n.chartTrophyTrend,
                      subtitle: snapshots.length >= 2
                          ? (isRtl
                              ? 'تغییر کل ذخیره شده: ${appState.historyStats.sessionTrophyDelta >= 0 ? '+' : ''}${appState.historyStats.sessionTrophyDelta}'
                              : 'Stored Delta: ${appState.historyStats.sessionTrophyDelta >= 0 ? '+' : ''}${appState.historyStats.sessionTrophyDelta}')
                          : null,
                      onAskCoach: () {
                        Navigator.pop(context);
                        appState.openAiCoachWithPrompt(
                          prompt: isRtl
                              ? 'روند کاپ اخیر اکانت منو بررسی کن و بگو چطور صعود پایدارتری داشته باشم.'
                              : 'Analyze my recent trophy trend and give me a steady climbing plan.',
                        );
                      },
                      child: snapshots.length < 2
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              child: Text(
                                isRtl
                                    ? 'برای رسم نمودار روند کاپ حداقل ۲ اسنپ‌شات زنده لازم است. با هر بار رفرش، تاریخچه واقعی ذخیره می‌شود.'
                                    : 'At least 2 live snapshots are required to render the trend curve. Pull to refresh regularly to build your history.',
                                textAlign: TextAlign.center,
                                style: ObsidianTypography.bodyMedium(locale, color: secondaryInk),
                              ),
                            )
                          : SizedBox(
                              height: 170,
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: LineChart(
                                  LineChartData(
                                    gridData: FlGridData(
                                      show: true,
                                      drawVerticalLine: false,
                                      getDrawingHorizontalLine: (_) => FlLine(
                                        color: (isLight ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle),
                                        strokeWidth: 1,
                                      ),
                                    ),
                                    titlesData: const FlTitlesData(show: false),
                                    borderData: FlBorderData(show: false),
                                    lineTouchData: LineTouchData(
                                      touchTooltipData: LineTouchTooltipData(
                                        getTooltipColor: (_) => ObsidianColors.surfaceElevated,
                                        getTooltipItems: (spots) => spots
                                            .map(
                                              (s) => LineTooltipItem(
                                                '${s.y.toInt()}',
                                                ObsidianTypography.mono(
                                                  fontSize: 12,
                                                  color: ObsidianColors.champagneGold,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ),
                                    lineBarsData: [
                                      LineChartBarData(
                                        isCurved: true,
                                        color: ObsidianColors.champagneGold,
                                        barWidth: 2.8,
                                        dotData: const FlDotData(show: false),
                                        belowBarData: BarAreaData(
                                          show: true,
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              ObsidianColors.champagneGold.withValues(alpha: 0.28),
                                              ObsidianColors.champagneGold.withValues(alpha: 0.0),
                                            ],
                                          ),
                                        ),
                                        spots: [
                                          for (var i = 0; i < snapshots.length; i++)
                                            FlSpot(i.toDouble(), snapshots[i].trophies.toDouble()),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),

                    const SizedBox(height: 14),

                    // 2. Nearest to 1,000 / Prestige 1
                    _ChartShell(
                      title: l10n.chartPrestigeProx,
                      onAskCoach: () {
                        Navigator.pop(context);
                        appState.openAiCoachWithPrompt(
                          prompt: isRtl
                              ? 'کدوم براولر من سریع‌تر به ۱,۰۰۰ کاپ و پرستیژ ۱ می‌رسه؟'
                              : 'Which of my brawlers reaches 1,000 trophies / Prestige 1 fastest?',
                        );
                      },
                      child: topNearest.isEmpty
                          ? Text(
                              isRtl
                                  ? 'همه براولرهای تو بالای ۱,۰۰۰ کاپ هستند!'
                                  : 'All owned brawlers are already at 1,000+ trophies!',
                              style: ObsidianTypography.bodyMedium(locale, color: ObsidianColors.emeraldMint),
                            )
                          : Column(
                              children: topNearest.map((b) {
                                final gap = 1000 - b.trophies;
                                final pct = (b.trophies / 1000).clamp(0.0, 1.0);
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    children: [
                                      StarrNetworkImage(
                                        url: b.portraitUrl,
                                        width: 30,
                                        height: 30,
                                        borderRadius: 8,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                LtrText(
                                                  b.name,
                                                  style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                                                ),
                                                LtrText(
                                                  '${b.trophies}  (-$gap)',
                                                  style: ObsidianTypography.mono(
                                                    fontSize: 11,
                                                    color: ObsidianColors.champagneGold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(99),
                                              child: LinearProgressIndicator(
                                                value: pct,
                                                minHeight: 7,
                                                backgroundColor: isLight
                                                    ? ObsidianColors.lightSurfaceInset
                                                    : ObsidianColors.surfaceInset,
                                                valueColor: AlwaysStoppedAnimation(
                                                  b.power >= 11
                                                      ? ObsidianColors.emeraldMint
                                                      : ObsidianColors.champagneGold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                    ),

                    const SizedBox(height: 14),

                    // 3. Power Level Distribution
                    _ChartShell(
                      title: l10n.chartPowerDist,
                      onAskCoach: () {
                        Navigator.pop(context);
                        appState.openAiCoachWithPrompt(
                          prompt: isRtl
                              ? 'توزیع لول براولرهامو بررسی کن و بگو کدوم لول‌ها اولویت آپگرید دارند.'
                              : 'Review my brawler power distribution and suggest upgrade priorities.',
                        );
                      },
                      child: Column(
                        children: [
                          _DistBar(label: 'P11', count: p11, total: total, color: ObsidianColors.emeraldMint),
                          const SizedBox(height: 8),
                          _DistBar(label: 'P10', count: p10, total: total, color: ObsidianColors.champagneGold),
                          const SizedBox(height: 8),
                          _DistBar(label: 'P9', count: p9, total: total, color: ObsidianColors.royalSapphire),
                          const SizedBox(height: 8),
                          _DistBar(label: '≤ P8', count: pLow, total: total, color: ObsidianColors.textMuted),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // 4. Mode Win Rates
                    _ChartShell(
                      title: l10n.chartModeWinRate,
                      onAskCoach: () {
                        Navigator.pop(context);
                        appState.openAiCoachWithPrompt(
                          prompt: isRtl
                              ? 'وین‌ریت من توی مودهای مختلف چطوره و کدوم مود رو کمتر بازی کنم؟'
                              : 'Analyze my win rate across game modes and tell me which mode to focus on.',
                        );
                      },
                      child: modes.isEmpty
                          ? Text(
                              isRtl
                                  ? 'با ثبت مسابقات بتل‌لاگ، آمار وین‌ریت مودها نمایش داده می‌شود.'
                                  : 'Play or refresh battlelog data to unlock mode win-rate charts.',
                              style: ObsidianTypography.bodyMedium(locale, color: secondaryInk),
                            )
                          : Column(
                              children: modes.map((m) {
                                final color = m.winRate >= 60
                                    ? ObsidianColors.emeraldMint
                                    : m.winRate >= 48
                                        ? ObsidianColors.solarAmber
                                        : ObsidianColors.imperialCrimson;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 9),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 92,
                                        child: Text(
                                          _localizeMode(m.mode, isRtl),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: ObsidianTypography.microBadge(locale, color: primaryInk),
                                        ),
                                      ),
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(99),
                                          child: LinearProgressIndicator(
                                            value: (m.winRate / 100).clamp(0.0, 1.0),
                                            minHeight: 8,
                                            backgroundColor: isLight
                                                ? ObsidianColors.lightSurfaceInset
                                                : ObsidianColors.surfaceInset,
                                            valueColor: AlwaysStoppedAnimation(color),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        width: 44,
                                        child: LtrText(
                                          '${m.winRate.toStringAsFixed(0)}%',
                                          textAlign: TextAlign.end,
                                          style: ObsidianTypography.mono(fontSize: 11.5, color: color),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                    ),

                    const SizedBox(height: 14),

                    // 5. Season Balance Shifts (Diverging Buff vs Nerf + Gold P11 dot!)
                    _ChartShell(
                      title: l10n.chartBalanceShift,
                      subtitle: isRtl
                          ? 'نقطه طلایی = این براولر را در پاور ۱۱ داری'
                          : 'Gold dot = Owned at Power 11',
                      onAskCoach: () {
                        Navigator.pop(context);
                        appState.openAiCoachWithPrompt(
                          prompt: isRtl
                              ? 'تغییرات بالانس این سیزن روی کدوم براولرهای مکس من بیشترین تاثیر رو داره؟'
                              : 'How do this season’s balance changes affect my maxed brawlers?',
                        );
                      },
                      child: Column(
                        children: ProgressionData.seasonBalanceShifts.map((s) {
                          final isBuff = s.impactPct >= 0;
                          final color = isBuff ? ObsidianColors.emeraldMint : ObsidianColors.imperialCrimson;
                          final hasP11 = ownedP11Names.contains(s.brawlerName.toLowerCase());
                          final frac = (s.impactPct.abs() / 20.0).clamp(0.08, 1.0);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    StarrNetworkImage(
                                      url: AssetRegistry.brawlerPortrait(s.brawlerId),
                                      width: 28,
                                      height: 28,
                                      borderRadius: 7,
                                    ),
                                    if (hasP11)
                                      Positioned(
                                        right: -2,
                                        bottom: -2,
                                        child: Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: ObsidianColors.champagneGold,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.black, width: 1.4),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 62,
                                  child: LtrText(
                                    s.brawlerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ObsidianTypography.microBadge(locale, color: primaryInk),
                                  ),
                                ),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: isBuff
                                              ? const SizedBox.shrink()
                                              : FractionallySizedBox(
                                                  widthFactor: frac,
                                                  child: Container(
                                                    height: 8,
                                                    decoration: BoxDecoration(
                                                      color: color,
                                                      borderRadius: BorderRadius.circular(99),
                                                    ),
                                                  ),
                                                ),
                                        ),
                                      ),
                                      Container(
                                        width: 1.5,
                                        height: 14,
                                        margin: const EdgeInsets.symmetric(horizontal: 3),
                                        color: ObsidianColors.textMuted.withValues(alpha: 0.4),
                                      ),
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: !isBuff
                                              ? const SizedBox.shrink()
                                              : FractionallySizedBox(
                                                  widthFactor: frac,
                                                  child: Container(
                                                    height: 8,
                                                    decoration: BoxDecoration(
                                                      color: color,
                                                      borderRadius: BorderRadius.circular(99),
                                                    ),
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                SizedBox(
                                  width: 38,
                                  child: LtrText(
                                    '${isBuff ? '+' : ''}${s.impactPct.toInt()}%',
                                    textAlign: TextAlign.end,
                                    style: ObsidianTypography.mono(fontSize: 10.5, color: color),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChartShell extends StatelessWidget {
  const _ChartShell({
    required this.title,
    this.subtitle,
    required this.onAskCoach,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onAskCoach;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;

    return GlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: ObsidianTypography.titleMedium(locale, color: primaryInk)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: ObsidianTypography.microBadge(locale, color: secondaryInk)),
                    ],
                  ],
                ),
              ),
              StarrPressable(
                borderRadius: 9,
                onTap: onAskCoach,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: ObsidianColors.tacticalTeal.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: ObsidianColors.tacticalTeal.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.auto_graph_rounded, size: 13, color: ObsidianColors.tacticalTeal),
                      const SizedBox(width: 4),
                      Text(
                        Localizations.localeOf(context).languageCode == 'fa' ? 'تحلیل' : 'Coach',
                        style: ObsidianTypography.microBadge(locale, color: ObsidianColors.tacticalTeal),
                      ),
                    ],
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

class _DistBar extends StatelessWidget {
  const _DistBar({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  final String label;
  final int count;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Row(
      children: [
        SizedBox(
          width: 40,
          child: LtrText(label, style: ObsidianTypography.mono(fontSize: 11.5, color: color)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (count / total).clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 42,
          child: LtrText(
            '$count',
            textAlign: TextAlign.end,
            style: ObsidianTypography.mono(fontSize: 12, color: color),
          ),
        ),
      ],
    );
  }
}
