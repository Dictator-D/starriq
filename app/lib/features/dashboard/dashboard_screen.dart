import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/progression_data.dart';
import '../export_studio/export_studio_screen.dart';
import '../security/scam_shield_screen.dart';
import '../stats/stats_hub_screen.dart';
import 'fame_timeline_sheet.dart';
import 'resources_sheet.dart';
import 'trophy_road_sheet.dart';

/// Slim Executive Dashboard (v1.3.0): zero bulky charts on Home!
/// Hierarchy: Identity+Year+Resources -> Real Club -> Trophy/Victories Hero
/// -> Fixed Trophy Road -> Progression Trio (Fame | Ranked | Records & Prestige)
/// -> Action Hub (Stats Hub, Export Studio, Scam Shield) -> Smart ROI Upgrade Card.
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
      showTrophyRoadSheet(context, widget.appState, player);
    } else if (sheet == 'fame' && player != null) {
      showFameTimelineSheet(context, widget.appState, player);
    } else if (sheet == 'club' && player != null) {
      _showClubSheet(player);
    }
  }

  String _fmt(int n) => n.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );

  void _showClubSheet(PlayerProfileModel player) {
    final state = widget.appState;
    final club = state.clubDetails;
    final clubBasic = player.club;
    if (club == null && clubBasic == null) return;
    final isRtl = state.isRtl;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final locale = Localizations.localeOf(ctx);
        final isLight = Theme.of(ctx).brightness == Brightness.light;
        final surface = isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfaceElevated;
        final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
        final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderElevated;
        final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
        final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;

        return Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: border)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(99)),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    StarrNetworkImage(
                      url: club?.badgeUrl ?? clubBasic!.badgeUrl,
                      width: 48,
                      height: 48,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LtrText(
                            club?.name ?? clubBasic!.name,
                            style: ObsidianTypography.titleLarge(locale, color: primaryInk).copyWith(fontSize: 18),
                          ),
                          LtrText(
                            club?.tag ?? clubBasic!.tag,
                            style: ObsidianTypography.mono(fontSize: 11, color: ObsidianColors.royalSapphireSoft),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (club != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _MiniStatBox(
                        label: isRtl ? 'اعضا' : 'Members',
                        value: '${club.memberCount}/${club.maxMembers}',
                        color: ObsidianColors.royalSapphireSoft,
                      ),
                      const SizedBox(width: 8),
                      _MiniStatBox(
                        label: isRtl ? 'کاپ کلاب' : 'Trophies',
                        value: _fmt(club.trophies),
                        color: ObsidianColors.champagneGold,
                      ),
                      const SizedBox(width: 8),
                      _MiniStatBox(
                        label: isRtl ? 'حداقل' : 'Req',
                        value: _fmt(club.requiredTrophies),
                        color: ObsidianColors.tacticalTeal,
                      ),
                    ],
                  ),
                  if (club.description.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: inset,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        club.description,
                        style: ObsidianTypography.bodyMedium(locale, color: secondaryInk),
                      ),
                    ),
                  ],
                  if (club.topMembers.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      isRtl ? 'برترین اعضای کلاب' : 'Top Club Members',
                      style: ObsidianTypography.labelSmall(locale, color: secondaryInk),
                    ),
                    const SizedBox(height: 6),
                    ...club.topMembers.take(5).map(
                          (m) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                color: inset,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(color: border),
                              ),
                              child: Row(
                                children: [
                                  StarrNetworkImage(url: m.iconUrl, width: 28, height: 28, borderRadius: 7),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: LtrText(
                                      m.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                                    ),
                                  ),
                                  LtrText(
                                    _fmt(m.trophies),
                                    style: ObsidianTypography.mono(fontSize: 11.5, color: ObsidianColors.champagneGold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                  ],
                ],
                const SizedBox(height: 14),
                PrimaryGradientButton(
                  label: isRtl ? 'چیدمان تیم ۳نفره کلاب با مربی' : 'Build 3-Player Club Trio with Coach',
                  backgroundColor: ObsidianColors.royalSapphire,
                  textColor: Colors.white,
                  onTap: () {
                    Navigator.pop(ctx);
                    state.openAiCoachWithPrompt(
                      prompt: isRtl
                          ? 'برای کلاب ${club?.name ?? clubBasic!.name} و مپ‌های فعال الان، بهترین تیم ۳نفره هماهنگ با براولرهای مکس من چیه؟'
                          : 'Build the best 3-player club team synergy for active maps around my maxed roster.',
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;
    final player = state.player;
    final isRtl = state.isRtl;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final gold = isLight ? ObsidianColors.lightGold : ObsidianColors.champagneGold;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset;

    if (player == null) {
      return const Center(child: StarrShimmer(width: 240, height: 120));
    }

    final tr = ProgressionData.getWindowForTrophies(player.trophies);
    final fame = ProgressionData.resolveFameProgress(player.fameTier, player.famePoints);
    final prestige = ProgressionData.computePrestigeSummary(player);
    final roiPick = ProgressionData.pickBestRoiUpgrade(player, state.resources);
    final creationYear = state.cosmetics.accountCreationYear;
    final club = state.clubDetails;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: gold,
        backgroundColor: isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfacePrimary,
        onRefresh: state.refreshAccount,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 126),
          children: [
            // 1. Identity & Resources Top Bar
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: gold.withValues(alpha: 0.7), width: 1.5),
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
                        style: ObsidianTypography.titleMedium(locale, color: primaryInk),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          LtrText(
                            player.tag,
                            style: ObsidianTypography.mono(fontSize: 11, color: secondaryInk),
                          ),
                          GestureDetector(
                            onTap: () => showResourcesManagerSheet(context, state, initialTab: 1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: gold.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: gold.withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                creationYear != null
                                    ? (isRtl ? 'از $creationYear' : 'Since $creationYear')
                                    : (isRtl ? '+ سال ساخت' : '+ Year'),
                                style: ObsidianTypography.microBadge(locale, color: gold).copyWith(fontSize: 9.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                StarrPressable(
                  borderRadius: 99,
                  onTap: () => showResourcesManagerSheet(context, state, initialTab: 0),
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    decoration: BoxDecoration(
                      color: gold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: gold.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(AssetRegistry.coinSvg, width: 15, height: 15),
                        const SizedBox(width: 5),
                        Text(
                          l10n.resourcesButton,
                          style: ObsidianTypography.microBadge(locale, color: gold),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                StarrPressable(
                  borderRadius: 11,
                  onTap: state.isSyncing ? null : state.refreshAccount,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: inset,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: border),
                    ),
                    child: AnimatedRotation(
                      turns: state.isSyncing ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 650),
                      child: Icon(Icons.sync_rounded, size: 18, color: secondaryInk),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // 2. Real Club Card (Sapphire Tinted)
            if (player.club != null)
              StarrPressable(
                borderRadius: 18,
                onTap: () => _showClubSheet(player),
                child: GlassCard(
                  borderRadius: 18,
                  borderColor: ObsidianColors.royalSapphire.withValues(alpha: 0.34),
                  fillColor: isLight
                      ? ObsidianColors.lightSurfacePrimary
                      : const Color(0xFF0E1729),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  child: Row(
                    children: [
                      StarrNetworkImage(
                        url: club?.badgeUrl ?? player.club!.badgeUrl,
                        width: 38,
                        height: 38,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LtrText(
                              club?.name ?? player.club!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.titleMedium(locale, color: primaryInk).copyWith(fontSize: 14.5),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              club != null
                                  ? (isRtl
                                      ? '${club.memberCount} / ${club.maxMembers} عضو  •  ${_fmt(club.trophies)} کاپ'
                                      : '${club.memberCount}/${club.maxMembers} members • ${_fmt(club.trophies)} T')
                                  : player.club!.tag,
                              style: ObsidianTypography.microBadge(locale, color: ObsidianColors.royalSapphireSoft),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 18, color: ObsidianColors.royalSapphireSoft),
                    ],
                  ),
                ),
              )
            else
              GlassCard(
                borderRadius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Text(
                  isRtl ? 'عضو کلابی نیستید' : 'Not currently in a club',
                  style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                ),
              ),

            const SizedBox(height: 12),

            // 3. Trophy & Victories Hero Card
            GlassCard(
              borderRadius: 22,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      SvgPicture.asset(AssetRegistry.trophySvg, width: 32, height: 32),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LtrText(
                              _fmt(player.trophies),
                              style: ObsidianTypography.mono(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: gold,
                              ),
                            ),
                            LtrText(
                              isRtl
                                  ? 'Peak ${_fmt(player.highestTrophies)}'
                                  : 'Peak ${_fmt(player.highestTrophies)}',
                              style: ObsidianTypography.mono(fontSize: 11, color: secondaryInk),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: ObsidianColors.emeraldMint.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ObsidianColors.emeraldMint.withValues(alpha: 0.35)),
                        ),
                        child: LtrText(
                          '${player.power11Count}/${player.ownedBrawlersCount} P11',
                          style: ObsidianTypography.mono(fontSize: 11, color: ObsidianColors.emeraldMint),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _MiniStatBox(label: l10n.victories3v3, value: _fmt(player.threeVsThreeVictories), color: ObsidianColors.tacticalTeal),
                      const SizedBox(width: 8),
                      _MiniStatBox(label: l10n.victoriesSolo, value: _fmt(player.soloVictories), color: ObsidianColors.solarAmber),
                      const SizedBox(width: 8),
                      _MiniStatBox(label: l10n.victoriesDuo, value: _fmt(player.duoVictories), color: ObsidianColors.royalSapphireSoft),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 4. Fixed Trophy Road Card (Previous Received + Next Target + Gap)
            StarrPressable(
              borderRadius: 20,
              onTap: () => showTrophyRoadSheet(context, state, player),
              child: GlassCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.trophyRoadTitle,
                          style: ObsidianTypography.titleMedium(locale, color: primaryInk),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: gold.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: gold.withValues(alpha: 0.38)),
                          ),
                          child: LtrText(
                            '${l10n.trophyRoadNext}: ${_fmt(tr.next.trophies)}',
                            style: ObsidianTypography.microBadge(locale, color: gold).copyWith(fontSize: 10),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          l10n.trophyRoadLeft(_fmt(tr.remaining)),
                          style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: tr.progress,
                        minHeight: 9,
                        backgroundColor: inset,
                        valueColor: AlwaysStoppedAnimation(gold),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _RewardStripPill(
                            prefix: isRtl ? 'مرحله قبل (دریافت‌شده):' : 'Previous:',
                            rewardName: '${isRtl ? tr.previous.rewardLabelFa : tr.previous.rewardLabelEn} (${_fmt(tr.previous.trophies)})',
                            iconUrl: tr.previous.iconUrl,
                            accent: ObsidianColors.emeraldMint,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _RewardStripPill(
                            prefix: isRtl ? 'مرحله بعدی:' : 'Next Reward:',
                            rewardName: '${isRtl ? tr.next.rewardLabelFa : tr.next.rewardLabelEn} (${_fmt(tr.next.trophies)})',
                            iconUrl: tr.next.iconUrl,
                            accent: gold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 5. Progression Trio (Fame | Ranked + Records & Tiered Prestige)
            Row(
              children: [
                Expanded(
                  child: StarrPressable(
                    borderRadius: 18,
                    onTap: () => showFameTimelineSheet(context, state, player),
                    child: GlassCard(
                      borderRadius: 18,
                      padding: const EdgeInsets.all(13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              StarrNetworkImage(
                                url: AssetRegistry.fameIconForTier(player.fameTier),
                                width: 32,
                                height: 32,
                              ),
                              const Spacer(),
                              Icon(Icons.timeline_rounded, size: 16, color: gold),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(l10n.fameTitle, style: ObsidianTypography.microBadge(locale, color: secondaryInk)),
                          LtrText(
                            player.fameTier.isNotEmpty ? player.fameTier : '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                          ),
                          LtrText(
                            '${_fmt(player.famePoints)} pts • ${((fame.progress) * 100).round()}%',
                            style: ObsidianTypography.mono(fontSize: 10, color: gold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StarrPressable(
                    borderRadius: 18,
                    onTap: () => state.openAiCoachWithPrompt(
                      prompt: isRtl
                          ? 'برای بالا بردن رنکم (${player.rankedCurrentTier.isNotEmpty ? player.rankedCurrentTier : "رنکد"}) چه براولرهایی الان بهترین بازدهی رو دارند؟'
                          : 'Which brawlers give me the best Ranked climb right now?',
                    ),
                    child: GlassCard(
                      borderRadius: 18,
                      padding: const EdgeInsets.all(13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StarrNetworkImage(
                            url: player.rankedCurrentEmblemUrl.isNotEmpty
                                ? player.rankedCurrentEmblemUrl
                                : AssetRegistry.rankedEmblem(player.rankedCurrentTier),
                            width: 32,
                            height: 32,
                          ),
                          const SizedBox(height: 8),
                          Text(l10n.rankedTitle, style: ObsidianTypography.microBadge(locale, color: secondaryInk)),
                          LtrText(
                            player.rankedCurrentTier.isNotEmpty ? player.rankedCurrentTier : '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                          ),
                          LtrText(
                            player.rankedCurrentElo > 0 ? '${player.rankedCurrentElo} ELO' : 'Live Sync',
                            style: ObsidianTypography.mono(fontSize: 10, color: ObsidianColors.tacticalTeal),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Records & Tiered Prestige Card (P1 Silver-Sapphire | P2 Crimson | P3+ Gold!)
            GlassCard(
              borderRadius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  StarrNetworkImage(url: AssetRegistry.recordBadge(11), width: 34, height: 34),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.recordsTitle, style: ObsidianTypography.microBadge(locale, color: secondaryInk)),
                      LtrText(
                        '${prestige.totalPrestigeCount}',
                        style: ObsidianTypography.mono(fontSize: 19, fontWeight: FontWeight.w800, color: gold),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Row(
                      children: [
                        _PrestigeMiniPill(tier: 1, count: prestige.tier1Count),
                        const SizedBox(width: 6),
                        _PrestigeMiniPill(tier: 2, count: prestige.tier2Count),
                        const SizedBox(width: 6),
                        _PrestigeMiniPill(tier: 3, count: prestige.tier3PlusCount),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // 6. Primary Action Hub
            StarrPressable(
              borderRadius: 18,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => StatsHubScreen(appState: state)),
              ),
              child: GlassCard(
                borderRadius: 18,
                borderColor: ObsidianColors.tacticalTeal.withValues(alpha: 0.4),
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: ObsidianColors.tacticalTeal.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.query_stats_rounded, color: ObsidianColors.tacticalTeal, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.statsHubAction,
                            style: ObsidianTypography.titleMedium(locale, color: primaryInk).copyWith(fontSize: 15),
                          ),
                          Text(
                            isRtl
                                ? 'روند کاپ، پاور، وین‌ریت مودها و بالانس سیزن'
                                : 'Trend curve, power tiers, modes & balance shifts',
                            style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: ObsidianColors.tacticalTeal),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: StarrPressable(
                    borderRadius: 16,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => ExportStudioScreen(appState: state)),
                    ),
                    child: GlassCard(
                      borderRadius: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      child: Row(
                        children: [
                          const Icon(Icons.ios_share_rounded, color: ObsidianColors.champagneGold, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.exportStudioTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.microBadge(locale, color: primaryInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StarrPressable(
                    borderRadius: 16,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => ScamShieldScreen(appState: state)),
                    ),
                    child: GlassCard(
                      borderRadius: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      child: Row(
                        children: [
                          const Icon(Icons.shield_rounded, color: ObsidianColors.emeraldMint, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.scamShieldTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.microBadge(locale, color: primaryInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // 7. Smart ROI Upgrade Card
            if (roiPick != null) ...[
              const SizedBox(height: 12),
              StarrPressable(
                borderRadius: 18,
                onTap: () => state.openAiCoachWithPrompt(
                  brawler: roiPick.brawler,
                  prompt: isRtl
                      ? 'آیا ارتقای ${roiPick.brawler.name} از پاور ${roiPick.brawler.power} به ۱۱ با هزینه ${_fmt(roiPick.cost.coins)} سکه و ${_fmt(roiPick.cost.powerPoints)} پاورپوینت الان بهترین ROI رو داره؟'
                      : 'Is upgrading ${roiPick.brawler.name} from P${roiPick.brawler.power} to P11 (${_fmt(roiPick.cost.coins)}C + ${_fmt(roiPick.cost.powerPoints)}PP) my best ROI right now?',
                ),
                child: GlassCard(
                  borderRadius: 18,
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      StarrNetworkImage(
                        url: roiPick.brawler.portraitUrl,
                        width: 46,
                        height: 46,
                        borderRadius: 12,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.nextUpgradeTitle,
                              style: ObsidianTypography.microBadge(locale, color: gold),
                            ),
                            const SizedBox(height: 2),
                            LtrText(
                              '${roiPick.brawler.name}  (P${roiPick.brawler.power} -> P11)',
                              style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                            ),
                            LtrText(
                              '${_fmt(roiPick.cost.coins)} C  •  ${_fmt(roiPick.cost.powerPoints)} PP',
                              style: ObsidianTypography.mono(fontSize: 10.5, color: secondaryInk),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.bolt_rounded, color: ObsidianColors.champagneGold, size: 22),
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
}

class _MiniStatBox extends StatelessWidget {
  const _MiniStatBox({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset),
        ),
        child: Column(
          children: [
            LtrText(value, style: ObsidianTypography.mono(fontSize: 12.5, color: color)),
            const SizedBox(height: 2),
            Text(label, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

class _RewardStripPill extends StatelessWidget {
  const _RewardStripPill({
    required this.prefix,
    required this.rewardName,
    required this.iconUrl,
    required this.accent,
  });

  final String prefix;
  final String rewardName;
  final String iconUrl;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          StarrNetworkImage(url: iconUrl, width: 24, height: 24),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prefix,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ObsidianTypography.microBadge(locale, color: accent).copyWith(fontSize: 9),
                ),
                Text(
                  rewardName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ObsidianTypography.microBadge(
                    locale,
                    color: isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary,
                  ).copyWith(fontSize: 9.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrestigeMiniPill extends StatelessWidget {
  const _PrestigeMiniPill({required this.tier, required this.count});
  final int tier;
  final int count;

  @override
  Widget build(BuildContext context) {
    final label = tier >= 3 ? 'P3+' : 'P$tier';
    final color = tier >= 3
        ? ObsidianColors.champagneGold
        : tier == 2
            ? ObsidianColors.imperialCrimson
            : ObsidianColors.royalSapphireSoft;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            StarrNetworkImage(url: AssetRegistry.prestigeTierBadge(tier), width: 20, height: 20),
            const SizedBox(height: 2),
            LtrText(
              '$label: $count',
              style: ObsidianTypography.mono(fontSize: 9.5, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
