import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';

/// Renders native Generative UI interactive cards inside StarrIQ chat bubbles.
class GenerativeChatWidgetCard extends StatelessWidget {
  const GenerativeChatWidgetCard({
    super.key,
    required this.widgetModel,
    required this.isFa,
    this.onOpenBrawler,
    this.onOpenMap,
  });

  final ChatWidgetModel widgetModel;
  final bool isFa;
  final ValueChanged<int>? onOpenBrawler;
  final ValueChanged<String>? onOpenMap;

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
    };
  }
}

class _RoadmapCardView extends StatelessWidget {
  const _RoadmapCardView({required this.data, required this.isFa});

  final RoadmapChatWidget data;
  final bool isFa;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ObsidianColors.matteGold.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.route_rounded, size: 16, color: ObsidianColors.matteGold),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  data.headline,
                  style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.matteGold),
                ),
              ),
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
                color: ObsidianColors.canvasPrimary,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ObsidianColors.borderSubtle),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: ObsidianColors.matteGold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: LtrText(
                      '${idx + 1}',
                      style: ObsidianTypography.mono(
                        fontSize: 11,
                        color: ObsidianColors.matteGold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                step.title,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: ObsidianColors.textPrimary,
                                ).copyWith(fontSize: 12),
                              ),
                            ),
                            if (step.target.isNotEmpty)
                              LtrText(
                                step.target,
                                style: ObsidianTypography.mono(
                                  fontSize: 10,
                                  color: ObsidianColors.matteCyan,
                                ),
                              ),
                          ],
                        ),
                        if (step.detail.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            step.detail,
                            style: ObsidianTypography.microBadge(
                              locale,
                              color: ObsidianColors.textSecondary,
                            ).copyWith(fontSize: 11, height: 1.4),
                          ),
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
  const _BrawlerCardView({
    required this.data,
    required this.isFa,
    this.onTap,
  });

  final BrawlerCardChatWidget data;
  final bool isFa;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ObsidianColors.surfaceLevel2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ObsidianColors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: ObsidianColors.canvasPrimary,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ObsidianColors.borderSubtle),
                  ),
                  padding: const EdgeInsets.all(3),
                  child: StarrNetworkImage(
                    url: data.portraitUrl,
                    width: 44,
                    height: 44,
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
                          LtrText(
                            data.name,
                            style: ObsidianTypography.titleMedium(locale).copyWith(fontSize: 15),
                          ),
                          if (data.priorityBadge.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: ObsidianColors.matteGold.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: ObsidianColors.matteGold.withValues(alpha: 0.4),
                                ),
                              ),
                              child: LtrText(
                                data.priorityBadge,
                                style: ObsidianTypography.mono(
                                  fontSize: 10,
                                  color: ObsidianColors.matteGold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          SvgPicture.asset('assets/icons/trophy.svg', width: 12, height: 12),
                          const SizedBox(width: 4),
                          LtrText(
                            '${data.trophies}  •  P${data.power}',
                            style: ObsidianTypography.mono(
                              fontSize: 11,
                              color: ObsidianColors.textSecondary,
                            ),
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
                color: ObsidianColors.canvasPrimary,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ObsidianColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _BuildRow(label: isFa ? 'استار پاور:' : 'Star Power:', value: data.starPower),
                  const SizedBox(height: 3),
                  _BuildRow(label: isFa ? 'گجت:' : 'Gadget:', value: data.gadget),
                  if (data.gears.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    _BuildRow(label: isFa ? 'گیر:' : 'Gears:', value: data.gears.join(' / ')),
                  ],
                ],
              ),
            ),
            if (data.reason.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                data.reason,
                style: ObsidianTypography.microBadge(
                  locale,
                  color: ObsidianColors.textSecondary,
                ).copyWith(fontSize: 11.5, height: 1.45),
              ),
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
        Text(
          label,
          style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: LtrText(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary),
          ),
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
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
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
                  isWinner: data.winnerName.toLowerCase() == data.leftName.toLowerCase(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: LtrText(
                  'VS',
                  style: ObsidianTypography.mono(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: ObsidianColors.textMuted,
                  ),
                ),
              ),
              Expanded(
                child: _CompareSide(
                  name: data.rightName,
                  portraitUrl: data.rightPortraitUrl,
                  power: data.rightPower,
                  trophies: data.rightTrophies,
                  tier: data.rightTier,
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
                color: ObsidianColors.matteGold.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ObsidianColors.matteGold.withValues(alpha: 0.25)),
              ),
              child: Text(
                data.recommendation,
                style: ObsidianTypography.microBadge(
                  locale,
                  color: ObsidianColors.textPrimary,
                ).copyWith(fontSize: 11.5, height: 1.45),
              ),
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
    required this.isWinner,
  });

  final String name;
  final String portraitUrl;
  final int power;
  final int trophies;
  final String tier;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: ObsidianColors.canvasPrimary,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isWinner ? ObsidianColors.matteGold : ObsidianColors.borderSubtle,
        ),
      ),
      child: Column(
        children: [
          StarrNetworkImage(url: portraitUrl, width: 42, height: 42),
          const SizedBox(height: 4),
          LtrText(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textPrimary),
          ),
          const SizedBox(height: 2),
          LtrText(
            'P$power • $trophies',
            style: ObsidianTypography.mono(fontSize: 10, color: ObsidianColors.textSecondary),
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: (isWinner ? ObsidianColors.matteGold : ObsidianColors.borderSubtle)
                  .withValues(alpha: isWinner ? 0.18 : 0.6),
              borderRadius: BorderRadius.circular(5),
            ),
            child: LtrText(
              'Tier $tier',
              style: ObsidianTypography.mono(
                fontSize: 9.5,
                color: isWinner ? ObsidianColors.matteGold : ObsidianColors.textSecondary,
              ),
            ),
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
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StarrNetworkImage(
                url: data.mapImageUrl,
                width: 48,
                height: 48,
                borderRadius: 10,
                fit: BoxFit.cover,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (data.modeIconUrl.isNotEmpty) ...[
                          StarrNetworkImage(url: data.modeIconUrl, width: 16, height: 16),
                          const SizedBox(width: 5),
                        ],
                        Flexible(
                          child: LtrText(
                            data.modeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ObsidianTypography.microBadge(
                              locale,
                              color: ObsidianColors.matteGold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    LtrText(
                      data.mapName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ObsidianTypography.titleMedium(locale).copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: data.team.take(3).map((m) {
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                  decoration: BoxDecoration(
                    color: ObsidianColors.canvasPrimary,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: m.ownedP11 ? ObsidianColors.matteGreen : ObsidianColors.borderSubtle,
                    ),
                  ),
                  child: Column(
                    children: [
                      StarrNetworkImage(url: m.portraitUrl, width: 34, height: 34),
                      const SizedBox(height: 3),
                      LtrText(
                        m.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ObsidianTypography.microBadge(
                          locale,
                          color: ObsidianColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      LtrText(
                        m.ownedP11
                            ? 'P11'
                            : (m.userPower > 0 ? 'P${m.userPower}' : '-'),
                        style: ObsidianTypography.mono(
                          fontSize: 9.5,
                          color: m.ownedP11
                              ? ObsidianColors.matteGreen
                              : ObsidianColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          if (data.tacticalCallout.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              data.tacticalCallout,
              style: ObsidianTypography.microBadge(
                locale,
                color: ObsidianColors.textSecondary,
              ).copyWith(fontSize: 11.5, height: 1.45),
            ),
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
    final isPositive = data.netTrophyDelta >= 0;
    final tiltColor = switch (data.tiltStatus) {
      'LOCKED_IN' => ObsidianColors.matteGreen,
      'STABLE' => ObsidianColors.matteCyan,
      'TILT_WARNING' => ObsidianColors.matteGold,
      _ => ObsidianColors.softRed,
    };
    final tiltLabel = switch (data.tiltStatus) {
      'LOCKED_IN' => isFa ? 'آماده' : 'Locked In',
      'STABLE' => isFa ? 'متعادل' : 'Stable',
      'TILT_WARNING' => isFa ? 'هشدار افت' : 'Tilt Warning',
      _ => isFa ? 'ریسک تیلت' : 'High Tilt',
    };

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                isFa
                    ? 'عملکرد ${data.matchesAnalyzed} بازی اخیر'
                    : 'Last ${data.matchesAnalyzed} Matches',
                style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textPrimary),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: tiltColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  tiltLabel,
                  style: ObsidianTypography.microBadge(locale, color: tiltColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          // W/L Dot Bar (Green/Red) from real battlelog
          Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(
              spacing: 5,
              runSpacing: 5,
              children: data.recentResults.map((r) {
                final c = r == 'W'
                    ? ObsidianColors.matteGreen
                    : r == 'D'
                        ? ObsidianColors.textMuted
                        : ObsidianColors.softRed;
                return Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: c.withValues(alpha: 0.65), width: 1),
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
                child: _MiniStatCell(
                  label: isFa ? 'وین‌ریت' : 'Win Rate',
                  value: '${data.winRate.toStringAsFixed(1)}%',
                  color: ObsidianColors.matteGold,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MiniStatCell(
                  label: isFa ? 'تغییر کاپ' : 'Net Delta',
                  value: '${isPositive ? '+' : ''}${data.netTrophyDelta}',
                  color: isPositive ? ObsidianColors.matteGreen : ObsidianColors.softRed,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MiniStatCell(
                  label: isFa ? 'استریک' : 'Streak',
                  value: data.currentStreak > 0
                      ? '+${data.currentStreak}W'
                      : data.currentStreak < 0
                          ? '${data.currentStreak.abs()}L'
                          : '0',
                  color: data.currentStreak >= 0
                      ? ObsidianColors.matteGreen
                      : ObsidianColors.softRed,
                ),
              ),
            ],
          ),
          if (data.nemesisName != null && data.nemesisName!.isNotEmpty) ...[
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: ObsidianColors.canvasPrimary,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: ObsidianColors.borderSubtle),
              ),
              child: Row(
                children: [
                  if (data.nemesisPortraitUrl != null &&
                      data.nemesisPortraitUrl!.isNotEmpty) ...[
                    StarrNetworkImage(
                      url: data.nemesisPortraitUrl!,
                      width: 24,
                      height: 24,
                    ),
                    const SizedBox(width: 7),
                  ],
                  Text(
                    isFa ? 'سخت‌ترین حریف:' : 'Top Nemesis:',
                    style: ObsidianTypography.microBadge(
                      locale,
                      color: ObsidianColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  LtrText(
                    data.nemesisName!,
                    style: ObsidianTypography.microBadge(
                      locale,
                      color: ObsidianColors.softRed,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniStatCell extends StatelessWidget {
  const _MiniStatCell({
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
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
      decoration: BoxDecoration(
        color: ObsidianColors.canvasPrimary,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
      child: Column(
        children: [
          LtrText(
            value,
            style: ObsidianTypography.mono(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted),
          ),
        ],
      ),
    );
  }
}
