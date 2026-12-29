import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/ask_coach_sheet.dart';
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
                              ? 'تغییر کل ذخیره شده: ${appState.historyStats.sessionTrophyDelta >= 0 ? '+' : ''}${StarrFormatters.formatInt(appState.historyStats.sessionTrophyDelta, isFa: true)}'
                              : 'Stored Delta: ${appState.historyStats.sessionTrophyDelta >= 0 ? '+' : ''}${appState.historyStats.sessionTrophyDelta}')
                          : null,
                      onAskCoach: () => showAskCoachSheet(
                        context,
                        appState,
                        CoachContextEntity(
                          kind: 'chart_trophy',
                          title: l10n.chartTrophyTrend,
                          subtitle: isRtl
                              ? '${StarrFormatters.formatInt(player.trophies, isFa: true)} کاپ فعلی'
                              : '${player.trophies} current trophies',
                          iconData: Icons.show_chart_rounded,
                          accentColor: ObsidianColors.champagneGold,
                          suggestionsFa: const [
                            'چطور روند صعودم رو پایدارتر کنم؟',
                            'تغییرات کاپ اخیرم طبیعی بوده؟',
                            'هدف کاپ بعدی من چی باشه بهتره؟',
                          ],
                          suggestionsEn: const [
                            'How do I make my trophy climb steadier?',
                            'Are my recent swings healthy?',
                            'What realistic next trophy goal should I set?',
                          ],
                        ),
                      ),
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
                      onAskCoach: () => showAskCoachSheet(
                        context,
                        appState,
                        CoachContextEntity(
                          kind: 'chart_prestige',
                          title: l10n.chartPrestigeProx,
                          subtitle: topNearest.isNotEmpty
                              ? '${topNearest.first.name} (${StarrFormatters.formatInt(topNearest.first.trophies, isFa: isRtl)})'
                              : l10n.prestigeTitle,
                          iconUrl: topNearest.isNotEmpty ? topNearest.first.portraitUrl : null,
                          accentColor: ObsidianColors.champagneGold,
                          suggestionsFa: const [
                            'کدوم براولر من سریع‌تر به ۱,۰۰۰ کاپ می‌رسه؟',
                            'تیم مناسب برای پوش براولر اول لیست چیه؟',
                            'چطور ریسک تیلت نزدیک ۱,۰۰۰ رو کم کنم؟',
                          ],
                          suggestionsEn: const [
                            'Which brawler hits 1,000 trophies fastest?',
                            'Best team for the top candidate?',
                            'How do I reduce tilt risk near 1,000?',
                          ],
                        ),
                      ),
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
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: StarrNetworkImage(
                                          url: b.portraitUrl,
                                          width: 34,
                                          height: 34,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Flexible(
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      LtrText(
                                                        b.name,
                                                        style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                                        decoration: BoxDecoration(
                                                          color: (b.power >= 11
                                                                  ? ObsidianColors.emeraldMint
                                                                  : ObsidianColors.champagneGold)
                                                              .withValues(alpha: 0.14),
                                                          borderRadius: BorderRadius.circular(99),
                                                        ),
                                                        child: Text(
                                                          StarrFormatters.formatPowerLabel(b.power, isFa: isRtl),
                                                          style: ObsidianTypography.microBadge(
                                                            locale,
                                                            color: b.power >= 11
                                                                ? ObsidianColors.emeraldMint
                                                                : ObsidianColors.champagneGold,
                                                          ).copyWith(fontSize: 9.2),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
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
                                            const SizedBox(height: 5),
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

                    // 3. Power Level Distribution (Persian لول ۱۱/۱۰/۹/۸ و پایین‌تر!)
                    _ChartShell(
                      title: l10n.chartPowerDist,
                      onAskCoach: () => showAskCoachSheet(
                        context,
                        appState,
                        CoachContextEntity(
                          kind: 'chart_power',
                          title: l10n.chartPowerDist,
                          subtitle: isRtl
                              ? '${StarrFormatters.formatInt(p11, isFa: true)} در لول ۱۱ • ${StarrFormatters.formatInt(p10, isFa: true)} در لول ۱۰'
                              : '$p11 at P11 • $p10 at P10',
                          iconData: Icons.bar_chart_rounded,
                          accentColor: ObsidianColors.emeraldMint,
                          suggestionsFa: const [
                            'کدوم براولرهای لول ۱۰ رو اول برسونم لول ۱۱؟',
                            'توزیع فعلی راستر من برای رنکد کافیه؟',
                            'بودجه سکه و پاورپوینت رو چطور تقسیم کنم؟',
                          ],
                          suggestionsEn: const [
                            'Which P10 brawlers should I finish to P11 first?',
                            'Is my current roster depth enough for Ranked?',
                            'How should I split my Coins & Power Points?',
                          ],
                        ),
                      ),
                      child: Column(
                        children: [
                          _DistBar(label: StarrFormatters.formatPowerLabel(11, isFa: isRtl), count: p11, total: total, color: ObsidianColors.emeraldMint),
                          const SizedBox(height: 8),
                          _DistBar(label: StarrFormatters.formatPowerLabel(10, isFa: isRtl), count: p10, total: total, color: ObsidianColors.champagneGold),
                          const SizedBox(height: 8),
                          _DistBar(label: StarrFormatters.formatPowerLabel(9, isFa: isRtl), count: p9, total: total, color: ObsidianColors.royalSapphire),
                          const SizedBox(height: 8),
                          _DistBar(label: StarrFormatters.formatPowerLabel(8, isFa: isRtl, orLower: true), count: pLow, total: total, color: ObsidianColors.textMuted),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // 4. Mode Win Rates
                    _ChartShell(
                      title: l10n.chartModeWinRate,
                      onAskCoach: () => showAskCoachSheet(
                        context,
                        appState,
                        CoachContextEntity(
                          kind: 'chart_modes',
                          title: l10n.chartModeWinRate,
                          subtitle: modes.isNotEmpty
                              ? _localizeMode(modes.first.mode, isRtl)
                              : (isRtl ? 'آمار مودها' : 'Mode Stats'),
                          iconData: Icons.sports_esports_rounded,
                          accentColor: ObsidianColors.tacticalTeal,
                          suggestionsFa: const [
                            'روی کدوم مود تمرکز کنم وین‌ریتم بالاتر بره؟',
                            'کدوم مود بیشترین باخت رو برام داره؟',
                            'بهترین ترکیب ۳نفره برای مود قوی‌م چیه؟',
                          ],
                          suggestionsEn: const [
                            'Which mode gives me the highest win rate?',
                            'Which mode should I avoid right now?',
                            'Best trio for my strongest mode?',
                          ],
                        ),
                      ),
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

                    // 5. Season Balance Shifts (Diverging Buff vs Nerf + Soft Capsule Portraits + Unclipped Level 11 Dot)
                    _ChartShell(
                      title: l10n.chartBalanceShift,
                      subtitle: isRtl
                          ? 'نقطه طلایی = این براولر را در لول ۱۱ داری'
                          : 'Gold dot = Owned at Level 11',
                      onAskCoach: () => showAskCoachSheet(
                        context,
                        appState,
                        CoachContextEntity(
                          kind: 'chart_balance',
                          title: l10n.chartBalanceShift,
                          subtitle: isRtl ? 'تغییرات باف و نرف سیزن' : 'Season Buffs & Nerfs',
                          iconData: Icons.balance_rounded,
                          accentColor: ObsidianColors.champagneGold,
                          suggestionsFa: const [
                            'تغییرات بالانس این سیزن روی براولرهای لول ۱۱ من چه اثری داره؟',
                            'بعد از نرف‌های اخیر چه پیک‌هایی رو جایگزین کنم؟',
                            'کدوم براولر باف‌شده ارزش آپگرید داره؟',
                          ],
                          suggestionsEn: const [
                            'How do season balance shifts affect my Level 11 picks?',
                            'What replacements work for nerfed picks?',
                            'Which buffed brawler is worth upgrading?',
                          ],
                        ),
                      ),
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
                                SizedBox(
                                  width: 34,
                                  height: 34,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: StarrNetworkImage(
                                          url: AssetRegistry.brawlerPortrait(s.brawlerId),
                                          width: 32,
                                          height: 32,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      if (hasP11)
                                        Positioned(
                                          right: -1,
                                          bottom: -1,
                                          child: Container(
                                            width: 11,
                                            height: 11,
                                            decoration: BoxDecoration(
                                              color: ObsidianColors.champagneGold,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.black, width: 1.5),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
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

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (_, v, childWidget) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - v)),
          child: childWidget,
        ),
      ),
      child: GlassCard(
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
                Tooltip(
                  message: Localizations.localeOf(context).languageCode == 'fa'
                      ? 'پرسش از مربی StarrIQ'
                      : 'Ask StarrIQ Coach',
                  child: StarrPressable(
                    borderRadius: 99,
                    onTap: onAskCoach,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: ObsidianColors.tacticalTeal.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(color: ObsidianColors.tacticalTeal.withValues(alpha: 0.3)),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        size: 15,
                        color: ObsidianColors.tacticalTeal,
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
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final isFa = locale.languageCode == 'fa';
    return Row(
      children: [
        SizedBox(
          width: isFa ? 98 : 48,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: isFa
                ? ObsidianTypography.microBadge(locale, color: color).copyWith(fontSize: 10.5)
                : ObsidianTypography.mono(fontSize: 11.5, color: color),
          ),
        ),
        const SizedBox(width: 6),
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
          width: 40,
          child: Text(
            StarrFormatters.formatInt(count, isFa: isFa),
            textAlign: TextAlign.end,
            style: ObsidianTypography.mono(fontSize: 12, color: color),
          ),
        ),
      ],
    );
  }
}
