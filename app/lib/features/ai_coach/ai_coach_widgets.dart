import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';

/// Renders all 11 native Generative UI interactive cards inside StarrIQ chat bubbles.
class GenerativeChatWidgetCard extends StatelessWidget {
  const GenerativeChatWidgetCard({
    super.key,
    required this.widgetModel,
    required this.isFa,
    this.onOpenBrawler,
    this.onOpenMap,
    this.onApplyMutation,
    this.onOpenExportStudio,
  });

  final ChatWidgetModel widgetModel;
  final bool isFa;
  final ValueChanged<int>? onOpenBrawler;
  final ValueChanged<String>? onOpenMap;
  final ValueChanged<StateMutationChatWidget>? onApplyMutation;
  final VoidCallback? onOpenExportStudio;

  @override
  Widget build(BuildContext context) {
    final model = widgetModel;
    return switch (model) {
      BrawlerCardChatWidget() => _BrawlerCardView(
          data: model,
          isFa: isFa,
          onTap: onOpenBrawler != null && model.brawlerId > 0
              ? () => onOpenBrawler!(model.brawlerId)
              : null,
        ),
      BrawlerCompareChatWidget() => _BrawlerCompareView(data: model, isFa: isFa),
      MapDraftChatWidget() => GestureDetector(
          onTap: onOpenMap != null ? () => onOpenMap!(model.mapName) : null,
          child: _MapDraftView(data: model, isFa: isFa),
        ),
      BattleStatsChatWidget() => _BattleStatsView(data: model, isFa: isFa),
      RoadmapChatWidget() => _RoadmapCardView(data: model, isFa: isFa),
      DraftChatWidget() => _DraftCardView(data: model, isFa: isFa, onOpenBrawler: onOpenBrawler),
      DailyGrindChatWidget() => _DailyGrindView(data: model, isFa: isFa, onOpenMap: onOpenMap),
      DailyRecapChatWidget() => _DailyRecapView(data: model, isFa: isFa, onExport: onOpenExportStudio),
      ShopVerdictChatWidget() => _ShopVerdictView(data: model, isFa: isFa),
      BattlelogRoastChatWidget() => _BattlelogRoastView(data: model, isFa: isFa),
      StateMutationChatWidget() => _StateMutationView(
          data: model,
          isFa: isFa,
          onConfirm: onApplyMutation != null && !model.applied
              ? () => onApplyMutation!(model)
              : null,
        ),
    };
  }
}

class _CardFrame extends StatelessWidget {
  const _CardFrame({required this.child, this.borderColor});
  final Widget child;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor ?? ObsidianColors.borderSubtle),
      ),
      child: child,
    );
  }
}

// 1. State Mutation Confirmation Card (NEVER auto-applies silently)
class _StateMutationView extends StatelessWidget {
  const _StateMutationView({
    required this.data,
    required this.isFa,
    this.onConfirm,
  });

  final StateMutationChatWidget data;
  final bool isFa;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final accent = data.applied ? ObsidianColors.emeraldMint : ObsidianColors.champagneGold;
    return _CardFrame(
      borderColor: accent.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                data.applied ? Icons.check_circle_rounded : Icons.tune_rounded,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  data.title.isNotEmpty
                      ? data.title
                      : (isFa ? 'پیشنهاد به‌روزرسانی تنظیمات' : 'Proposed State Update'),
                  style: ObsidianTypography.labelSmall(locale, color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...data.mutations.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: ObsidianColors.surfaceInset,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: ObsidianColors.borderInset),
                ),
                child: Row(
                  children: [
                    LtrText(
                      m.domain.toUpperCase(),
                      style: ObsidianTypography.mono(fontSize: 9, color: ObsidianColors.tacticalTeal),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        m.label.isNotEmpty ? m.label : '${m.key} → ${m.value}',
                        style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (data.applied)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_rounded, size: 15, color: ObsidianColors.emeraldMint),
                const SizedBox(width: 5),
                Text(
                  isFa ? 'تغییرات اعمال و ذخیره شدند.' : 'Changes applied & saved.',
                  style: ObsidianTypography.microBadge(locale, color: ObsidianColors.emeraldMint),
                ),
              ],
            )
          else
            PrimaryGradientButton(
              height: 40,
              label: isFa ? 'تأیید و اعمال تغییرات' : 'Confirm & Apply',
              icon: Icons.check_rounded,
              backgroundColor: ObsidianColors.champagneGold,
              onTap: onConfirm,
            ),
        ],
      ),
    );
  }
}

// 2. Ranked Draft Counter Card
class _DraftCardView extends StatelessWidget {
  const _DraftCardView({required this.data, required this.isFa, this.onOpenBrawler});
  final DraftChatWidget data;
  final bool isFa;
  final ValueChanged<int>? onOpenBrawler;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return _CardFrame(
      borderColor: ObsidianColors.royalSapphire.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.sports_esports_rounded, size: 16, color: ObsidianColors.royalSapphireSoft),
              const SizedBox(width: 6),
              Expanded(
                child: LtrText(
                  'DRAFT • ${data.mapName}',
                  style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.royalSapphireSoft),
                ),
              ),
            ],
          ),
          if (data.enemies.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 5,
              children: data.enemies
                  .map(
                    (e) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: ObsidianColors.imperialCrimson.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: LtrText('VS $e', style: ObsidianTypography.mono(fontSize: 9.5, color: ObsidianColors.crimsonSoft)),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 8),
          ...data.counters.map(
            (c) => GestureDetector(
              onTap: onOpenBrawler != null && c.brawlerId > 0 ? () => onOpenBrawler!(c.brawlerId) : null,
              child: Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ObsidianColors.surfaceInset,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ObsidianColors.emeraldMint.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: StarrNetworkImage(url: c.portraitUrl, width: 32, height: 32, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isFa
                                ? '${c.name} (${StarrFormatters.formatPowerLabel(c.power, isFa: true)}${c.hasHypercharge ? " • HC" : ""})'
                                : '${c.name}  (P${c.power}${c.hasHypercharge ? " • HC" : ""})',
                            style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.emeraldMint),
                          ),
                          if (c.reason.isNotEmpty)
                            Text(c.reason, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (data.trapName.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: ObsidianColors.imperialCrimson.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: ObsidianColors.imperialCrimson.withValues(alpha: 0.35)),
              ),
              child: Text(
                isFa
                    ? 'هشدار تله (${data.trapName}): ${data.trapReason}'
                    : 'Trap Warning (${data.trapName}): ${data.trapReason}',
                style: ObsidianTypography.microBadge(locale, color: ObsidianColors.crimsonSoft),
              ),
            ),
        ],
      ),
    );
  }
}

// 3. Daily Grind Card
class _DailyGrindView extends StatelessWidget {
  const _DailyGrindView({required this.data, required this.isFa, this.onOpenMap});
  final DailyGrindChatWidget data;
  final bool isFa;
  final ValueChanged<String>? onOpenMap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return _CardFrame(
      borderColor: ObsidianColors.champagneGold.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: StarrNetworkImage(url: data.targetPortraitUrl, width: 38, height: 38, fit: BoxFit.cover),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LtrText(
                      '${data.targetName}  •  ${data.winsNeeded} ${isFa ? "برد" : "Wins"}',
                      style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.champagneGold),
                    ),
                    Text(data.targetNote, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onOpenMap != null ? () => onOpenMap!(data.bestMapName) : null,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: ObsidianColors.emeraldMint.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ObsidianColors.emeraldMint.withValues(alpha: 0.3)),
              ),
              child: Text(
                '${data.bestMapName} (${data.bestModeName}) — ${data.bestMapReason}',
                style: ObsidianTypography.microBadge(locale, color: ObsidianColors.emeraldMint),
              ),
            ),
          ),
          if (data.avoidModeName.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              isFa
                  ? 'دوری از ${data.avoidModeName}: ${data.avoidModeReason}'
                  : 'Avoid ${data.avoidModeName}: ${data.avoidModeReason}',
              style: ObsidianTypography.microBadge(locale, color: ObsidianColors.crimsonSoft),
            ),
          ],
        ],
      ),
    );
  }
}

// 4. 24-Hour Daily Recap Card + Export Studio Shortcut
class _DailyRecapView extends StatelessWidget {
  const _DailyRecapView({required this.data, required this.isFa, this.onExport});
  final DailyRecapChatWidget data;
  final bool isFa;
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final pos = data.trophyDelta24h >= 0;
    final dColor = pos ? ObsidianColors.emeraldMint : ObsidianColors.imperialCrimson;
    return _CardFrame(
      borderColor: ObsidianColors.tacticalTeal.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt_rounded, size: 16, color: ObsidianColors.tacticalTeal),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isFa ? 'خلاصه ۲۴ ساعت اخیر' : '24-Hour Recap',
                  style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.tacticalTeal),
                ),
              ),
              LtrText(
                '${pos ? '+' : ''}${data.trophyDelta24h} T',
                style: ObsidianTypography.mono(fontSize: 13, color: dColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _TinyMetric(label: isFa ? 'بازی' : 'Games', val: '${data.matches24h}'),
              const SizedBox(width: 6),
              _TinyMetric(label: 'WR', val: '${data.winRate24h.toStringAsFixed(0)}%'),
              const SizedBox(width: 6),
              _TinyMetric(label: 'Star', val: '${data.starPlayerCount}'),
            ],
          ),
          if (data.bestMap.isNotEmpty || data.peakHourLabel.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${data.bestMap}  •  ${data.peakHourLabel}',
              style: ObsidianTypography.microBadge(locale, color: ObsidianColors.champagneGold),
            ),
          ],
          if (data.verdict.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(data.verdict, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary)),
          ],
          if (onExport != null) ...[
            const SizedBox(height: 9),
            StarrPressable(
              borderRadius: 10,
              onTap: onExport,
              child: Container(
                height: 36,
                decoration: BoxDecoration(
                  color: ObsidianColors.surfaceInset,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ObsidianColors.champagneGold.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.ios_share_rounded, size: 15, color: ObsidianColors.champagneGold),
                    const SizedBox(width: 6),
                    Text(
                      isFa ? 'خروجی عکس / اشتراک' : 'Export / Share Image',
                      style: ObsidianTypography.microBadge(locale, color: ObsidianColors.champagneGold),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// 5. Shop Gem ROI Verdict Card
class _ShopVerdictView extends StatelessWidget {
  const _ShopVerdictView({required this.data, required this.isFa});
  final ShopVerdictChatWidget data;
  final bool isFa;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final color = data.verdictCode == 'GREAT_VALUE'
        ? ObsidianColors.emeraldMint
        : data.verdictCode == 'FAIR_VALUE'
            ? ObsidianColors.solarAmber
            : ObsidianColors.imperialCrimson;
    return _CardFrame(
      borderColor: color.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SvgPicture.asset(AssetRegistry.gemSvg, width: 24, height: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  data.verdictLabel,
                  style: ObsidianTypography.labelSmall(locale, color: color),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: LtrText(
                  '${data.multiplier.toStringAsFixed(2)}x',
                  style: ObsidianTypography.mono(fontSize: 11.5, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LtrText(
            '${data.estimatedGemValue.toStringAsFixed(1)}G value  vs  ${data.priceGems.toStringAsFixed(0)}G price',
            style: ObsidianTypography.mono(fontSize: 11, color: ObsidianColors.textSecondary),
          ),
          if (data.itemsSummary.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              data.itemsSummary.join(' • '),
              style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary),
            ),
          ],
        ],
      ),
    );
  }
}

// 6. Battle Log Forensic Roast Card
class _BattlelogRoastView extends StatelessWidget {
  const _BattlelogRoastView({required this.data, required this.isFa});
  final BattlelogRoastChatWidget data;
  final bool isFa;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final wrColor = data.winRate >= 60
        ? ObsidianColors.emeraldMint
        : data.winRate >= 48
            ? ObsidianColors.solarAmber
            : ObsidianColors.imperialCrimson;
    return _CardFrame(
      borderColor: wrColor.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.local_fire_department_rounded, size: 17, color: ObsidianColors.champagneGold),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isFa ? 'کالبدشکافی بتل‌لاگ' : 'Battle Log Forensics',
                  style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.champagneGold),
                ),
              ),
              LtrText(
                '${data.winRate.toStringAsFixed(0)}% WR',
                style: ObsidianTypography.mono(fontSize: 12.5, color: wrColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _TinyMetric(label: isFa ? 'استریک' : 'Streak', val: '${data.streak}'),
              const SizedBox(width: 6),
              _TinyMetric(label: 'Star%', val: '${data.starPlayerRate.toStringAsFixed(0)}%'),
              const SizedBox(width: 6),
              _TinyMetric(label: 'ΔPwr', val: data.avgPowerDiff.toStringAsFixed(1)),
            ],
          ),
          const SizedBox(height: 7),
          if (data.peakWindow.isNotEmpty || data.bleedingMode.isNotEmpty)
            Text(
              '${isFa ? "اوج" : "Peak"}: ${data.peakWindow}  •  ${isFa ? "ضعف" : "Drop"}: ${data.bleedingMode}',
              style: ObsidianTypography.microBadge(locale, color: ObsidianColors.tacticalTeal),
            ),
          if (data.roastLine.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(data.roastLine, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary)),
          ],
        ],
      ),
    );
  }
}

class _TinyMetric extends StatelessWidget {
  const _TinyMetric({required this.label, required this.val});
  final String label;
  final String val;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: ObsidianColors.surfaceInset,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ObsidianColors.borderInset),
        ),
        child: Column(
          children: [
            LtrText(val, style: ObsidianTypography.mono(fontSize: 12, color: ObsidianColors.textPrimary)),
            Text(label, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted).copyWith(fontSize: 9.5)),
          ],
        ),
      ),
    );
  }
}

// Existing 5 v1.2.0 Cards (upgraded to v1.3.0 composite palette)
class _RoadmapCardView extends StatelessWidget {
  const _RoadmapCardView({required this.data, required this.isFa});
  final RoadmapChatWidget data;
  final bool isFa;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return _CardFrame(
      borderColor: ObsidianColors.champagneGold.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.route_rounded, size: 16, color: ObsidianColors.champagneGold),
              const SizedBox(width: 6),
              Expanded(child: Text(data.headline, style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.champagneGold))),
            ],
          ),
          const SizedBox(height: 8),
          ...data.steps.asMap().entries.map((entry) {
            final idx = entry.key;
            final step = entry.value;
            return Container(
              margin: EdgeInsets.only(top: idx == 0 ? 0 : 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: ObsidianColors.surfaceInset,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ObsidianColors.borderInset),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: ObsidianColors.champagneGold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: LtrText('${idx + 1}', style: ObsidianTypography.mono(fontSize: 11, color: ObsidianColors.champagneGold)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(step.title, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary).copyWith(fontSize: 12))),
                            if (step.target.isNotEmpty)
                              LtrText(step.target, style: ObsidianTypography.mono(fontSize: 10, color: ObsidianColors.tacticalTeal)),
                          ],
                        ),
                        if (step.detail.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(step.detail, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary).copyWith(fontSize: 11, height: 1.4)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _BrawlerCardView extends StatelessWidget {
  const _BrawlerCardView({required this.data, required this.isFa, this.onTap});
  final BrawlerCardChatWidget data;
  final bool isFa;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return GestureDetector(
      onTap: onTap,
      child: _CardFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: ObsidianColors.surfaceInset,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: ObsidianColors.borderInset),
                  ),
                  padding: const EdgeInsets.all(3),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: StarrNetworkImage(url: data.portraitUrl, width: 44, height: 44, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          LtrText(data.name, style: ObsidianTypography.titleMedium(locale).copyWith(fontSize: 15)),
                          if (data.priorityBadge.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: ObsidianColors.champagneGold.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: ObsidianColors.champagneGold.withValues(alpha: 0.4)),
                              ),
                              child: Text(
                                data.priorityBadge,
                                style: ObsidianTypography.microBadge(locale, color: ObsidianColors.champagneGold).copyWith(fontSize: 10),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          SvgPicture.asset(AssetRegistry.trophySvg, width: 12, height: 12),
                          const SizedBox(width: 4),
                          Text(
                            isFa
                                ? '${StarrFormatters.formatInt(data.trophies, isFa: true)} • ${StarrFormatters.formatPowerLabel(data.power, isFa: true)}'
                                : '${data.trophies}  •  P${data.power}',
                            style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary).copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: ObsidianColors.surfaceInset,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ObsidianColors.borderInset),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _BuildRow(label: isFa ? 'استار پاور' : 'Star Power', value: data.starPower),
                  const SizedBox(height: 4),
                  _BuildRow(label: isFa ? 'گجت' : 'Gadget', value: data.gadget),
                  if (data.gears.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    _BuildRow(label: isFa ? 'گیرها' : 'Gears', value: data.gears.join('  •  ')),
                  ],
                ],
              ),
            ),
            if (data.reason.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(data.reason, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary).copyWith(fontSize: 11.5, height: 1.45)),
            ],
          ],
        ),
      ),
    );
  }
}

class _BuildRow extends StatelessWidget {
  const _BuildRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: ObsidianColors.surfaceElevated,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(label, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted).copyWith(fontSize: 9.5)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: LtrText(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary)),
        ),
      ],
    );
  }
}

class _BrawlerCompareView extends StatelessWidget {
  const _BrawlerCompareView({required this.data, required this.isFa});
  final BrawlerCompareChatWidget data;
  final bool isFa;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return _CardFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _CompareSide(
                  name: data.leftName,
                  portraitUrl: data.leftPortraitUrl,
                  power: data.leftPower,
                  trophies: data.leftTrophies,
                  tier: data.leftTier,
                  isFa: isFa,
                  isWinner: data.winnerName.toLowerCase() == data.leftName.toLowerCase(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: LtrText('VS', style: ObsidianTypography.mono(fontSize: 11, fontWeight: FontWeight.w800, color: ObsidianColors.textMuted)),
              ),
              Expanded(
                child: _CompareSide(
                  name: data.rightName,
                  portraitUrl: data.rightPortraitUrl,
                  power: data.rightPower,
                  trophies: data.rightTrophies,
                  tier: data.rightTier,
                  isFa: isFa,
                  isWinner: data.winnerName.toLowerCase() == data.rightName.toLowerCase(),
                ),
              ),
            ],
          ),
          if (data.recommendation.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: ObsidianColors.champagneGold.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ObsidianColors.champagneGold.withValues(alpha: 0.25)),
              ),
              child: Text(data.recommendation, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary).copyWith(fontSize: 11.5, height: 1.45)),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompareSide extends StatelessWidget {
  const _CompareSide({
    required this.name,
    required this.portraitUrl,
    required this.power,
    required this.trophies,
    required this.tier,
    required this.isFa,
    required this.isWinner,
  });

  final String name;
  final String portraitUrl;
  final int power;
  final int trophies;
  final String tier;
  final bool isFa;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceInset,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isWinner ? ObsidianColors.champagneGold : ObsidianColors.borderInset),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: StarrNetworkImage(url: portraitUrl, width: 42, height: 42, fit: BoxFit.cover),
          ),
          const SizedBox(height: 4),
          LtrText(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textPrimary)),
          const SizedBox(height: 2),
          Text(
            isFa
                ? '${StarrFormatters.formatPowerLabel(power, isFa: true)} • ${StarrFormatters.formatInt(trophies, isFa: true)}'
                : 'P$power • $trophies',
            style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary).copyWith(fontSize: 10),
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: (isWinner ? ObsidianColors.champagneGold : ObsidianColors.borderSubtle).withValues(alpha: isWinner ? 0.18 : 0.6),
              borderRadius: BorderRadius.circular(5),
            ),
            child: LtrText('Tier $tier', style: ObsidianTypography.mono(fontSize: 9.5, color: isWinner ? ObsidianColors.champagneGold : ObsidianColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _MapDraftView extends StatelessWidget {
  const _MapDraftView({required this.data, required this.isFa});
  final MapDraftChatWidget data;
  final bool isFa;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return _CardFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipOval(
                child: StarrNetworkImage(url: data.mapImageUrl, width: 52, height: 52, fit: BoxFit.cover),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LtrText(data.modeName, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.champagneGold)),
                    LtrText(data.mapName, maxLines: 1, overflow: TextOverflow.ellipsis, style: ObsidianTypography.titleMedium(locale).copyWith(fontSize: 14.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: data.team.map((m) {
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: ObsidianColors.surfaceInset,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: m.ownedP11 ? ObsidianColors.emeraldMint : ObsidianColors.borderInset),
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: StarrNetworkImage(url: m.portraitUrl, width: 34, height: 34, fit: BoxFit.cover),
                      ),
                      const SizedBox(height: 3),
                      LtrText(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary).copyWith(fontSize: 10)),
                      Text(
                        StarrFormatters.formatPowerLabel(m.userPower, isFa: isFa),
                        style: ObsidianTypography.microBadge(locale, color: m.ownedP11 ? ObsidianColors.emeraldMint : ObsidianColors.textMuted).copyWith(fontSize: 9.5),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          if (data.tacticalCallout.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(data.tacticalCallout, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary)),
          ],
        ],
      ),
    );
  }
}

class _BattleStatsView extends StatelessWidget {
  const _BattleStatsView({required this.data, required this.isFa});
  final BattleStatsChatWidget data;
  final bool isFa;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final pos = data.netTrophyDelta >= 0;
    return _CardFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LtrText('${data.winRate.toStringAsFixed(0)}% WR  (${data.matchesAnalyzed})', style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.tacticalTeal)),
              LtrText('${pos ? '+' : ''}${data.netTrophyDelta} T', style: ObsidianTypography.mono(fontSize: 12, color: pos ? ObsidianColors.emeraldMint : ObsidianColors.imperialCrimson)),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: data.recentResults.map((r) {
              final c = r == 'W'
                  ? ObsidianColors.emeraldMint
                  : r == 'D'
                      ? ObsidianColors.solarAmber
                      : ObsidianColors.imperialCrimson;
              return Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(5)),
              );
            }).toList(),
          ),
          if (data.nemesisName != null && data.nemesisName!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (data.nemesisPortraitUrl != null && data.nemesisPortraitUrl!.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: StarrNetworkImage(url: data.nemesisPortraitUrl!, width: 22, height: 22, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  isFa ? 'نِمِسیس اصلی: ${data.nemesisName}' : 'Top Nemesis: ${data.nemesisName}',
                  style: ObsidianTypography.microBadge(locale, color: ObsidianColors.crimsonSoft),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
