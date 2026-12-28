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
      if (mounted) setState(() => _now = DateTime.now().toUtc());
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
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: ObsidianColors.surfaceLevel1,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: ObsidianColors.borderSubtle)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: ObsidianColors.borderHighlight,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 14),
            StarrNetworkImage(url: item.modelUrl, width: 112, height: 112),
            const SizedBox(height: 10),
            LtrText(item.name, style: ObsidianTypography.titleLarge(locale)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: ObsidianColors.surfaceLevel2,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: rarityColor.withValues(alpha: 0.5)),
              ),
              child: LtrText(
                '${item.rarityName} • ${item.className}',
                style: ObsidianTypography.microBadge(locale, color: rarityColor),
              ),
            ),
            const SizedBox(height: 10),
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
              height: 46,
              label: AppLocalizations.of(context).askAiAboutBrawler,
              icon: Icons.auto_awesome_rounded,
              backgroundColor: ObsidianColors.matteCyan,
              onTap: () {
                Navigator.of(context).pop();
                widget.appState.openAiCoachWithPrompt(
                  prompt: isFa
                      ? 'نظرت درباره ${item.name} (${item.rarityName}) در متای الان چیه؟ آیا ارزش گرفتن یا مکس کردن داره؟'
                      : 'How strong is ${item.name} (${item.rarityName}) in the current meta? Is it worth maxing?',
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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Matte Active Season Banner
            Container(
              height: 164,
              decoration: BoxDecoration(
                color: ObsidianColors.surfaceLevel1,
                borderRadius: BorderRadius.circular(ObsidianRadii.majorCard),
                border: Border.all(color: ObsidianColors.borderSubtle),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(ObsidianRadii.majorCard),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Opacity(
                        opacity: 0.45,
                        child: StarrNetworkImage(
                          url: season.bannerUrl,
                          width: 210,
                          height: 164,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: ObsidianColors.matteGold,
                              borderRadius: BorderRadius.circular(7),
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
                                style: ObsidianTypography.titleLarge(locale),
                              ),
                              const SizedBox(height: 3),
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
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: ObsidianColors.canvasPrimary,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: ObsidianColors.borderHighlight,
                                  ),
                                ),
                                child: LtrText(
                                  _formatCountdown(remaining),
                                  style: ObsidianTypography.mono(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: ObsidianColors.matteGold,
                                    letterSpacing: 1.0,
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

            const SizedBox(height: 14),

            // 2. Newest & Upcoming Brawlers Carousel
            Text(
              l10n.newAndUpcomingTitle,
              style: ObsidianTypography.titleMedium(locale),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: season.brawlersShowcase.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, idx) {
                  final b = season.brawlersShowcase[idx];
                  final rarityColor = ObsidianColors.rarityColor(b.rarityName);
                  final isNew = b.status == 'new';
                  return StarrPressable(
                    borderRadius: 16,
                    onTap: () => _openShowcaseDetail(b),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 126,
                        decoration: BoxDecoration(
                          color: ObsidianColors.surfaceLevel1,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: ObsidianColors.borderSubtle),
                        ),
                        child: Column(
                          children: [
                            Container(height: 3, width: double.infinity, color: rarityColor),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Align(
                                      alignment: AlignmentDirectional.centerStart,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (isNew
                                                  ? ObsidianColors.matteGreen
                                                  : ObsidianColors.matteGold)
                                              .withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          state.isRtl
                                              ? b.releaseLabelFa
                                              : b.releaseLabelEn,
                                          style: ObsidianTypography.microBadge(
                                            locale,
                                            color: isNew
                                                ? ObsidianColors.matteGreen
                                                : ObsidianColors.matteGold,
                                          ),
                                        ),
                                      ),
                                    ),
                                    StarrNetworkImage(
                                      url: b.portraitUrl,
                                      width: 72,
                                      height: 72,
                                    ),
                                    Column(
                                      children: [
                                        LtrText(
                                          b.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: ObsidianTypography.labelSmall(
                                            locale,
                                            color: ObsidianColors.textPrimary,
                                          ),
                                        ),
                                        LtrText(
                                          b.rarityName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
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
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // 3. Denser Live Active Maps with Meta Win-Rate Badges
            Text(
              l10n.activeMapsMetaTitle,
              style: ObsidianTypography.titleMedium(locale),
            ),
            const SizedBox(height: 10),
            if (state.activeEvents.isEmpty)
              GlassCard(
                padding: const EdgeInsets.all(14),
                child: Text(
                  state.isRtl
                      ? 'در حال دریافت چرخش زنده مپ‌ها...'
                      : 'Loading live map rotation...',
                  style: ObsidianTypography.bodyMedium(
                    locale,
                    color: ObsidianColors.textSecondary,
                  ),
                ),
              )
            else
              ...state.activeEvents.map((event) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel1,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: ObsidianColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        StarrNetworkImage(
                          url: event.mapImageUrl,
                          width: 52,
                          height: 52,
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
                                  StarrNetworkImage(
                                    url: event.modeIconUrl,
                                    width: 16,
                                    height: 16,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: LtrText(
                                      event.modeName,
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
                              const SizedBox(height: 2),
                              LtrText(
                                event.mapName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ObsidianTypography.bodyMedium(locale)
                                    .copyWith(fontWeight: FontWeight.w700),
                              ),
                              LtrText(
                                _formatEventTimer(event.endTime),
                                style: ObsidianTypography.mono(
                                  fontSize: 10,
                                  color: ObsidianColors.matteGold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: event.topMetaBrawlers.take(3).map((mb) {
                            final isP11Owned = p11OwnedIds.contains(mb.id);
                            return Padding(
                              padding: const EdgeInsetsDirectional.only(start: 5),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    padding: const EdgeInsets.all(1.2),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isP11Owned
                                            ? ObsidianColors.matteGreen
                                            : ObsidianColors.borderHighlight,
                                        width: isP11Owned ? 1.8 : 1.0,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: StarrNetworkImage(
                                        url: mb.portraitUrl,
                                        width: 26,
                                        height: 26,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  LtrText(
                                    '${mb.winRate.round()}%',
                                    style: ObsidianTypography.mono(
                                      fontSize: 8.5,
                                      color: isP11Owned
                                          ? ObsidianColors.matteGreen
                                          : ObsidianColors.textMuted,
                                    ),
                                  ),
                                ],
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
