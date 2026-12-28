import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';

class SeasonScreen extends StatefulWidget {
  const SeasonScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<SeasonScreen> createState() => _SeasonScreenState();
}

class _SeasonScreenState extends State<SeasonScreen> {
  Timer? _ticker;
  DateTime _now = DateTime.now().toUtc();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now().toUtc());
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _formatCountdown(Duration d) {
    if (d.isNegative) return '00 : 00 : 00 : 00';
    final days = d.inDays.toString().padLeft(2, '0');
    final hours = (d.inHours % 24).toString().padLeft(2, '0');
    final mins = (d.inMinutes % 60).toString().padLeft(2, '0');
    final secs = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$days : $hours : $mins : $secs';
  }

  String _formatEventTimer(DateTime end) {
    final diff = end.toUtc().difference(_now);
    if (diff.isNegative) return '0m';
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    return '${h}h ${m}m';
  }

  void _openShowcaseDetail(SeasonShowcaseBrawler item) {
    final locale = Localizations.localeOf(context);
    final isFa = widget.appState.isRtl;
    final rarityColor = ObsidianColors.rarityColor(item.rarityName);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => GlassCard(
        borderRadius: 28,
        fillColor: ObsidianColors.surfaceLevel1,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 16),
            StarrNetworkImage(url: item.modelUrl, width: 128, height: 128),
            const SizedBox(height: 12),
            Text(
              item.name,
              textDirection: TextDirection.ltr,
              style: ObsidianTypography.titleLarge(locale),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: rarityColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: rarityColor.withValues(alpha: 0.45)),
              ),
              child: Text(
                '${item.rarityName} • ${item.className}',
                textDirection: TextDirection.ltr,
                style: ObsidianTypography.microBadge(locale, color: rarityColor),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isFa ? item.summaryFa : item.summaryEn,
              textAlign: TextAlign.center,
              style: ObsidianTypography.bodyMedium(
                locale,
                color: ObsidianColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            PrimaryGradientButton(
              height: 48,
              label: AppLocalizations.of(context).askAiAboutBrawler,
              icon: Icons.auto_awesome_rounded,
              onTap: () {
                Navigator.of(context).pop();
                widget.appState.openAiCoachWithPrompt(
                  prompt: isFa
                      ? 'نظرت درباره ${item.name} (${item.rarityName}) در متای سیزن ۵۷ چیه؟ آیا ارزش گرفتن یا مکس کردن داره؟'
                      : 'How strong is ${item.name} (${item.rarityName}) in Season 57? Is it worth unlocking and maxing?',
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;
    final season = state.season;
    final remaining = season.endsAtUtc.toUtc().difference(_now);
    final p11OwnedIds = (state.player?.brawlers ?? const [])
        .where((b) => b.power >= 11)
        .map((b) => b.id)
        .toSet();

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 114),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Active Season Hero Card (height 188, radius 24)
            Container(
              height: 196,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(ObsidianRadii.majorCard),
                border: Border.all(
                  color: ObsidianColors.solarGold.withValues(alpha: 0.4),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: ObsidianColors.solarGold.withValues(alpha: 0.16),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(ObsidianRadii.majorCard),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(color: ObsidianColors.surfaceLevel2),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Opacity(
                        opacity: 0.72,
                        child: StarrNetworkImage(
                          url: season.bannerUrl,
                          width: 240,
                          height: 196,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x3306080F),
                            Color(0xCC06080F),
                            ObsidianColors.canvasPrimary,
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              gradient: ObsidianColors.solarGoldGradient,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${l10n.activeSeasonBadge} • #${season.seasonNumber}',
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.canvasPrimary,
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.isRtl
                                    ? season.themeNameFa
                                    : season.themeNameEn,
                                style: ObsidianTypography.titleLarge(locale)
                                    .copyWith(fontSize: 24),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.seasonEndsIn,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: ObsidianColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: ObsidianColors.starrCyan
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  _formatCountdown(remaining),
                                  textDirection: TextDirection.ltr,
                                  style: ObsidianTypography.mono(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                    color: ObsidianColors.starrCyan,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Rewards Strip (height 64 chips)
            SizedBox(
              height: 68,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: season.rewards.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, idx) {
                  final rw = season.rewards[idx];
                  return GlassCard(
                    borderRadius: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StarrNetworkImage(url: rw.iconUrl, width: 38, height: 38),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rw.amount,
                              textDirection: TextDirection.ltr,
                              style: ObsidianTypography.mono(
                                fontSize: 13,
                                color: ObsidianColors.solarGold,
                              ),
                            ),
                            Text(
                              state.isRtl ? rw.titleFa : rw.titleEn,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            // 2. Newest & Upcoming Brawlers Carousel (height 214)
            Text(
              l10n.newAndUpcomingTitle,
              style: ObsidianTypography.titleMedium(locale),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 214,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: season.brawlersShowcase.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, idx) {
                  final b = season.brawlersShowcase[idx];
                  final rarityColor = ObsidianColors.rarityColor(b.rarityName);
                  final isNew = b.status == 'new';
                  return StarrPressable(
                    borderRadius: 20,
                    glowColor: rarityColor,
                    onTap: () => _openShowcaseDetail(b),
                    child: GlassCard(
                      width: 152,
                      height: 204,
                      borderRadius: 20,
                      padding: const EdgeInsets.all(12),
                      borderGradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          rarityColor.withValues(alpha: 0.55),
                          Colors.white.withValues(alpha: 0.05),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: (isNew
                                        ? ObsidianColors.gemGreen
                                        : ObsidianColors.solarGold)
                                    .withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                state.isRtl ? b.releaseLabelFa : b.releaseLabelEn,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: isNew
                                      ? ObsidianColors.gemGreen
                                      : ObsidianColors.solarGold,
                                ),
                              ),
                            ),
                          ),
                          StarrNetworkImage(
                            url: b.portraitUrl,
                            width: 96,
                            height: 96,
                          ),
                          Column(
                            children: [
                              Text(
                                b.name,
                                textDirection: TextDirection.ltr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ObsidianTypography.bodyMedium(locale)
                                    .copyWith(fontWeight: FontWeight.w800),
                              ),
                              Text(
                                b.rarityName,
                                textDirection: TextDirection.ltr,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: rarityColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            // 3. Live Active Maps & Meta Rotation
            Text(
              l10n.activeMapsMetaTitle,
              style: ObsidianTypography.titleMedium(locale),
            ),
            const SizedBox(height: 12),
            ...state.activeEvents.map((event) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  height: 92,
                  borderRadius: 18,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      StarrNetworkImage(
                        url: event.mapImageUrl,
                        width: 64,
                        height: 64,
                        borderRadius: 12,
                        fit: BoxFit.cover,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                StarrNetworkImage(
                                  url: event.modeIconUrl,
                                  width: 20,
                                  height: 20,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    event.modeName,
                                    textDirection: TextDirection.ltr,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ObsidianTypography.microBadge(
                                      locale,
                                      color: ObsidianColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              event.mapName,
                              textDirection: TextDirection.ltr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.bodyMedium(locale)
                                  .copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatEventTimer(event.endTime),
                              textDirection: TextDirection.ltr,
                              style: ObsidianTypography.mono(
                                fontSize: 10,
                                color: ObsidianColors.starrCyan,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Top 3 meta brawlers (28x28) — bright green ring if owned at Power 11
                      Row(
                        children: event.topMetaBrawlers.take(3).map((mb) {
                          final isP11Owned = p11OwnedIds.contains(mb.id);
                          return Padding(
                            padding: const EdgeInsetsDirectional.only(start: 6),
                            child: Tooltip(
                              message: isP11Owned
                                  ? '${mb.name} — ${l10n.brawlerOwnedP11}'
                                  : '${mb.name} (${mb.winRate}%)',
                              child: Container(
                                width: 32,
                                height: 32,
                                padding: const EdgeInsets.all(1.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isP11Owned
                                        ? ObsidianColors.gemGreen
                                        : Colors.white.withValues(alpha: 0.2),
                                    width: isP11Owned ? 2.0 : 1.0,
                                  ),
                                  boxShadow: isP11Owned
                                      ? [
                                          BoxShadow(
                                            color: ObsidianColors.gemGreen
                                                .withValues(alpha: 0.45),
                                            blurRadius: 8,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: ClipOval(
                                  child: StarrNetworkImage(
                                    url: mb.portraitUrl,
                                    width: 28,
                                    height: 28,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
