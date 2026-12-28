import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/native/starr_native_bridge.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';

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
      duration: const Duration(milliseconds: 700),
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

  Future<void> _openVaultSyncSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _VaultSyncBottomSheet(appState: widget.appState),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;
    final player = state.player;
    final analysis = state.analysis;

    if (player == null || analysis == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            StarrShimmer(width: double.infinity, height: 60, borderRadius: 16),
            SizedBox(height: 20),
            StarrShimmer(width: double.infinity, height: 196, borderRadius: 24),
            SizedBox(height: 20),
            StarrShimmer(width: double.infinity, height: 132, borderRadius: 20),
          ],
        ),
      );
    }

    final nextGoal = analysis.milestones.nextRewardTier;
    final goal100k = analysis.milestones.majorLandmarks
        .where((g) => g.targetTrophies == 100000)
        .firstOrNull;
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
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 114),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Top App Bar (60px)
            SizedBox(
              height: 60,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: ObsidianColors.hyperGradient,
                      boxShadow: [
                        BoxShadow(
                          color: ObsidianColors.starrCyan.withValues(alpha: 0.25),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: StarrNetworkImage(
                        url: player.iconUrl,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          player.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ObsidianTypography.titleMedium(locale).copyWith(
                            color: _parseHex(player.nameColor, ObsidianColors.textPrimary),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: ObsidianColors.surfaceLevel2,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                player.tag,
                                textDirection: TextDirection.ltr,
                                style: ObsidianTypography.mono(
                                  fontSize: 11,
                                  color: ObsidianColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: (player.isDemo
                                        ? ObsidianColors.solarGold
                                        : ObsidianColors.gemGreen)
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                player.isDemo ? l10n.demoDataBadge : l10n.liveApiBadge,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: player.isDemo
                                      ? ObsidianColors.solarGold
                                      : ObsidianColors.gemGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  StarrPressable(
                    borderRadius: 999,
                    onTap: _handleRefresh,
                    child: GlassCard(
                      width: 38,
                      height: 38,
                      borderRadius: 999,
                      padding: EdgeInsets.zero,
                      child: RotationTransition(
                        turns: _refreshSpinController,
                        child: const Icon(
                          Icons.refresh_rounded,
                          size: 19,
                          color: ObsidianColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StarrPressable(
                    borderRadius: 12,
                    onTap: () => state.toggleLocale(),
                    child: GlassCard(
                      width: 52,
                      height: 34,
                      borderRadius: 12,
                      padding: EdgeInsets.zero,
                      child: Center(
                        child: Text(
                          state.isRtl ? 'EN' : 'FA',
                          textDirection: TextDirection.ltr,
                          style: ObsidianTypography.mono(
                            fontSize: 12,
                            color: ObsidianColors.starrCyan,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 2. Interactive In-Game Battle Card Mirror (height 196, radius 24)
            _BattleCardMirror(
              player: player,
              onEditTap: _openVaultSyncSheet,
            ),

            const SizedBox(height: 20),

            // 3. Trophy Road & Next Reward Progress Card (height 132, radius 20)
            GlassCard(
              borderRadius: ObsidianRadii.trophyCard,
              height: 132,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      SvgPicture.asset('assets/icons/trophy.svg', width: 30, height: 30),
                      const SizedBox(width: 10),
                      StarrAnimatedCounter(
                        value: player.trophies,
                        style: ObsidianTypography.mono(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: ObsidianColors.solarGold,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: ObsidianColors.solarGold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: ObsidianColors.solarGold.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${l10n.highestTrophies}: ',
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.solarGold,
                              ),
                            ),
                            Text(
                              StarrAnimatedCounter.formatComma(player.highestTrophies),
                              textDirection: TextDirection.ltr,
                              style: ObsidianTypography.mono(
                                fontSize: 11,
                                color: ObsidianColors.solarGold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Stack(
                      children: [
                        Container(
                          height: 10,
                          width: double.infinity,
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                        FractionallySizedBox(
                          widthFactor: (nextGoal.progressPercent / 100).clamp(0.04, 1.0),
                          child: Container(
                            height: 10,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [ObsidianColors.solarGold, ObsidianColors.starrCyan],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.trophiesToNextReward(
                                StarrAnimatedCounter.formatComma(nextGoal.remaining),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.labelSmall(
                                locale,
                                color: ObsidianColors.textPrimary,
                              ),
                            ),
                            if (goal100k != null)
                              Text(
                                l10n.trophiesTo100k(
                                  StarrAnimatedCounter.formatComma(goal100k.remaining),
                                ),
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: ObsidianColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const StarrNetworkImage(
                        url: 'https://cdn.brawlify.com/boxes/regular/5.png',
                        width: 36,
                        height: 36,
                        fallbackAsset: 'assets/icons/trophy.svg',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 4. Ranked & Prestige Dual Cards (height 144, gap 12)
            Row(
              children: [
                Expanded(
                  child: GlassCard(
                    height: 144,
                    borderRadius: ObsidianRadii.trophyCard,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        StarrNetworkImage(
                          url: player.rankedCurrentEmblemUrl,
                          width: 56,
                          height: 56,
                        ),
                        Text(
                          player.rankedCurrentTier,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ObsidianTypography.bodyMedium(locale).copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${player.rankedCurrentElo} ELO',
                              textDirection: TextDirection.ltr,
                              style: ObsidianTypography.mono(
                                fontSize: 10,
                                color: ObsidianColors.starrCyan,
                              ),
                            ),
                            const SizedBox(width: 6),
                            StarrNetworkImage(
                              url: player.rankedHighestEmblemUrl,
                              width: 18,
                              height: 18,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                player.rankedHighestTier.split(' ').first,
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
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassCard(
                    height: 144,
                    borderRadius: ObsidianRadii.trophyCard,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            StarrNetworkImage(
                              url: player.prestigeEmblemUrl,
                              width: 44,
                              height: 44,
                            ),
                            PowerRingGauge(
                              score: analysis.powerIndex.overallScore,
                              size: 46,
                            ),
                          ],
                        ),
                        Text(
                          '${l10n.powerIndexLabel}: ${analysis.powerIndex.grade}',
                          style: ObsidianTypography.labelSmall(
                            locale,
                            color: ObsidianColors.solarGold,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _MiniWinStat(
                              iconUrl: 'https://cdn.brawlify.com/game-modes/regular/48000000.png',
                              label: l10n.wins3v3,
                              value: player.threeVsThreeVictories,
                            ),
                            _MiniWinStat(
                              iconUrl: 'https://cdn.brawlify.com/game-modes/regular/48000006.png',
                              label: l10n.winsSolo,
                              value: player.soloVictories,
                            ),
                            _MiniWinStat(
                              iconUrl: 'https://cdn.brawlify.com/game-modes/regular/48000009.png',
                              label: l10n.winsDuo,
                              value: player.duoVictories,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 5. Gems & Economy Vault Strip (height 86)
            GlassCard(
              height: 86,
              borderRadius: ObsidianRadii.trophyCard,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: _VaultItem(
                      asset: 'assets/icons/gem.svg',
                      label: l10n.gemsLabel,
                      value: state.resources.gems,
                      color: ObsidianColors.gemGreen,
                    ),
                  ),
                  Expanded(
                    child: _VaultItem(
                      asset: 'assets/icons/coin.svg',
                      label: l10n.coinsLabel,
                      value: state.resources.coins,
                      color: ObsidianColors.solarGold,
                    ),
                  ),
                  Expanded(
                    child: _VaultItem(
                      asset: 'assets/icons/power_point.svg',
                      label: l10n.powerPointsLabel,
                      value: state.resources.powerPoints,
                      color: ObsidianColors.powerPointPink,
                    ),
                  ),
                  Expanded(
                    child: _VaultItem(
                      asset: 'assets/icons/bling.svg',
                      label: l10n.blingLabel,
                      value: state.resources.bling,
                      color: ObsidianColors.blingCyan,
                    ),
                  ),
                  const SizedBox(width: 6),
                  StarrPressable(
                    borderRadius: 12,
                    glowColor: ObsidianColors.gemGreen,
                    onTap: _openVaultSyncSheet,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: ObsidianColors.gemGreen.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: ObsidianColors.gemGreen.withValues(alpha: 0.45),
                        ),
                      ),
                      child: const Icon(
                        Icons.add_a_photo_rounded,
                        size: 18,
                        color: ObsidianColors.gemGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 6. Rust + AI Executive Insight Card
            GlassCard(
              borderRadius: ObsidianRadii.trophyCard,
              padding: EdgeInsets.zero,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 3.5,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            ObsidianColors.starrCyan,
                            ObsidianColors.hyperPurple,
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.memory_rounded,
                                  size: 16,
                                  color: ObsidianColors.starrCyan,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.rustAiInsightTitle,
                                  style: ObsidianTypography.labelSmall(
                                    locale,
                                    color: ObsidianColors.starrCyan,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (topUpgrade != null)
                              Text(
                                '${l10n.topUpgradeLabel}: ${topUpgrade.name} (P${topUpgrade.currentPower} -> 11 • ${StarrAnimatedCounter.formatComma(topUpgrade.coinsNeeded)} Coins)',
                                style: ObsidianTypography.bodyMedium(locale).copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            if (easyPush != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                '${l10n.easyPushLabel}: ${easyPush.name} (+${easyPush.gainPotential} 🏆)',
                                style: ObsidianTypography.labelSmall(
                                  locale,
                                  color: ObsidianColors.gemGreen,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            StarrPressable(
                              borderRadius: 12,
                              hapticStyle: 'medium',
                              onTap: () => state.openAiCoachWithPrompt(
                                prompt: state.isRtl
                                    ? 'یک تحلیل سنگین و عددی از کل اکانتم انجام بده و اولویت‌های ارتقا و جم را بگو.'
                                    : 'Run a deep numerical audit of my entire account with upgrade and gem priorities.',
                              ),
                              child: Container(
                                height: 36,
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  color: ObsidianColors.starrCyan.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: ObsidianColors.starrCyan.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 16,
                                      color: ObsidianColors.starrCyan,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      l10n.openFullAiAnalysis,
                                      style: ObsidianTypography.labelSmall(
                                        locale,
                                        color: ObsidianColors.starrCyan,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 7. Python Deep Intelligence Card (radius 22, Python Blue #3776AB -> Gold #FFD43B border)
            _PythonDeepIntelligenceCard(
              intel: state.deepIntelligence,
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => _DeepIntelligenceBottomSheet(
                  intel: state.deepIntelligence,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _parseHex(String hex, Color fallback) {
    final cleaned = hex.replaceAll('#', '');
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    }
    return fallback;
  }
}

class _BattleCardMirror extends StatelessWidget {
  const _BattleCardMirror({
    required this.player,
    required this.onEditTap,
  });

  final PlayerProfileModel player;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      height: 196,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ObsidianRadii.majorCard),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1A2246),
            Color(0xFF111830),
            Color(0xFF28183A),
          ],
        ),
        border: Border.all(
          color: ObsidianColors.solarGold.withValues(alpha: 0.38),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: ObsidianColors.hyperPurple.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ObsidianRadii.majorCard),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _HalftonePainter()),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        // Favorite Brawler full portrait (112x112)
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 108,
                              height: 108,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    ObsidianColors.solarGold.withValues(alpha: 0.35),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                            StarrNetworkImage(
                              url: player.battleCard.favoriteBrawlerUrl,
                              width: 112,
                              height: 112,
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        // Right/End grid: 2 icons + 1 pin + Fame + Prestige
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _CardSlot(url: player.battleCard.iconSlot1Url, size: 38),
                                  _CardSlot(url: player.battleCard.iconSlot2Url, size: 38),
                                  _CardSlot(url: player.battleCard.pinUrl, size: 38),
                                  StarrNetworkImage(
                                    url: player.fameEmblemUrl,
                                    width: 40,
                                    height: 40,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  StarrNetworkImage(
                                    url: player.prestigeEmblemUrl,
                                    width: 36,
                                    height: 36,
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Prestige ${player.prestigeCount}',
                                        textDirection: TextDirection.ltr,
                                        style: ObsidianTypography.mono(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: ObsidianColors.solarGold,
                                        ),
                                      ),
                                      Text(
                                        player.fameTier,
                                        style: ObsidianTypography.microBadge(
                                          locale,
                                          color: ObsidianColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Bottom equipped title ribbon (height 30, metallic gold gradient)
                  Container(
                    height: 30,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: ObsidianColors.solarGold.withValues(alpha: 0.3),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: ShaderMask(
                      shaderCallback: (bounds) =>
                          ObsidianColors.solarGoldGradient.createShader(bounds),
                      child: Text(
                        player.battleCard.title,
                        textDirection: TextDirection.ltr,
                        style: ObsidianTypography.bodyMedium(locale, color: Colors.white)
                            .copyWith(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Top corner camera/edit button (28x28)
            PositionedDirectional(
              top: 10,
              end: 10,
              child: StarrPressable(
                borderRadius: 999,
                onTap: onEditTap,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.48),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    size: 14,
                    color: ObsidianColors.starrCyan,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardSlot extends StatelessWidget {
  const _CardSlot({required this.url, required this.size});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel1,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.32),
          width: 1.5,
        ),
      ),
      child: StarrNetworkImage(
        url: url,
        width: size - 4,
        height: size - 4,
        borderRadius: 8,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _HalftonePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.035);
    const step = 18.0;
    for (double x = 8; x < size.width; x += step) {
      for (double y = 8; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.4, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MiniWinStat extends StatelessWidget {
  const _MiniWinStat({
    required this.iconUrl,
    required this.label,
    required this.value,
  });

  final String iconUrl;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StarrNetworkImage(url: iconUrl, width: 14, height: 14),
            const SizedBox(width: 2),
            Text(
              value >= 1000
                  ? '${(value / 1000).toStringAsFixed(1)}k'
                  : '$value',
              textDirection: TextDirection.ltr,
              style: ObsidianTypography.mono(fontSize: 10),
            ),
          ],
        ),
        Text(
          label,
          style: TextStyle(
            fontFamily:
                ObsidianTypography.fontForLocale(Localizations.localeOf(context)),
            fontSize: 9,
            color: ObsidianColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _VaultItem extends StatelessWidget {
  const _VaultItem({
    required this.asset,
    required this.label,
    required this.value,
    required this.color,
  });

  final String asset;
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SvgPicture.asset(asset, width: 22, height: 22),
        const SizedBox(height: 4),
        Text(
          StarrAnimatedCounter.formatComma(value),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ObsidianTypography.mono(fontSize: 12, color: color),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted),
        ),
      ],
    );
  }
}

class _VaultSyncBottomSheet extends StatefulWidget {
  const _VaultSyncBottomSheet({required this.appState});

  final StarrAppState appState;

  @override
  State<_VaultSyncBottomSheet> createState() => _VaultSyncBottomSheetState();
}

class _VaultSyncBottomSheetState extends State<_VaultSyncBottomSheet> {
  late final TextEditingController _gems;
  late final TextEditingController _coins;
  late final TextEditingController _pp;
  late final TextEditingController _bling;
  bool _scanning = false;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    final r = widget.appState.resources;
    _gems = TextEditingController(text: '${r.gems}');
    _coins = TextEditingController(text: '${r.coins}');
    _pp = TextEditingController(text: '${r.powerPoints}');
    _bling = TextEditingController(text: '${r.bling}');
  }

  @override
  void dispose() {
    _gems.dispose();
    _coins.dispose();
    _pp.dispose();
    _bling.dispose();
    super.dispose();
  }

  Future<void> _scanScreenshot() async {
    final l10n = AppLocalizations.of(context);
    final shot = await StarrNativeBridge.instance.pickAndOptimizeScreenshot();
    if (shot == null) return;
    setState(() {
      _scanning = true;
      _statusMsg = l10n.visionAnalyzing;
    });
    try {
      final res = await widget.appState.repository.syncScreenshotWithVision(
        base64Image: shot.base64,
        mimeType: shot.mimeType,
        locale: widget.appState.locale.languageCode,
      );
      if (res.gems != null) _gems.text = '${res.gems}';
      if (res.coins != null) _coins.text = '${res.coins}';
      if (res.powerPoints != null) _pp.text = '${res.powerPoints}';
      if (res.bling != null) _bling.text = '${res.bling}';
      await widget.appState.updateResources(
        gems: res.gems,
        coins: res.coins,
        powerPoints: res.powerPoints,
        bling: res.bling,
        rankedTier: res.rankedTier,
        fameTier: res.fameTier,
        prestigeCount: res.prestigeCount,
        battleCardTitle: res.battleCardTitle,
      );
      setState(() => _statusMsg = res.notes.isNotEmpty ? res.notes : 'Synced!');
    } catch (_) {
      setState(() => _statusMsg = widget.appState.isRtl
          ? 'برای اسکن خودکار اسکرین‌شات، API_BASE_URL ورکر را تنظیم کنید؛ فعلاً می‌توانید اعداد را دستی وارد کنید.'
          : 'Configure API_BASE_URL on your Worker to enable automatic Vision scanning.');
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _save() async {
    await widget.appState.updateResources(
      gems: int.tryParse(_gems.text) ?? widget.appState.resources.gems,
      coins: int.tryParse(_coins.text) ?? widget.appState.resources.coins,
      powerPoints: int.tryParse(_pp.text) ?? widget.appState.resources.powerPoints,
      bling: int.tryParse(_bling.text) ?? widget.appState.resources.bling,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: GlassCard(
        borderRadius: 28,
        fillColor: ObsidianColors.surfaceLevel1,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n.syncVaultTitle, style: ObsidianTypography.titleLarge(locale)),
            const SizedBox(height: 6),
            Text(
              l10n.syncVaultDesc,
              style: ObsidianTypography.bodyMedium(locale, color: ObsidianColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _numField(l10n.gemsLabel, _gems, ObsidianColors.gemGreen)),
                const SizedBox(width: 10),
                Expanded(child: _numField(l10n.coinsLabel, _coins, ObsidianColors.solarGold)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _numField(l10n.powerPointsLabel, _pp, ObsidianColors.powerPointPink)),
                const SizedBox(width: 10),
                Expanded(child: _numField(l10n.blingLabel, _bling, ObsidianColors.blingCyan)),
              ],
            ),
            if (_statusMsg != null) ...[
              const SizedBox(height: 10),
              Text(
                _statusMsg!,
                style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.starrCyan),
              ),
            ],
            const SizedBox(height: 16),
            PrimaryGradientButton(
              label: l10n.scanScreenshot,
              icon: Icons.document_scanner_rounded,
              gradient: ObsidianColors.hyperGradient,
              glowColor: ObsidianColors.hyperPurple,
              textColor: Colors.white,
              isLoading: _scanning,
              onTap: _scanScreenshot,
            ),
            const SizedBox(height: 10),
            PrimaryGradientButton(
              label: l10n.saveResources,
              icon: Icons.check_rounded,
              onTap: _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _numField(String label, TextEditingController ctrl, Color accent) {
    final locale = Localizations.localeOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: ObsidianColors.inputGlassFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ObsidianTypography.microBadge(locale, color: accent)),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            style: ObsidianTypography.mono(fontSize: 16),
            decoration: const InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 4),
            ),
          ),
        ],
      ),
    );
  }
}

class _PythonDeepIntelligenceCard extends StatelessWidget {
  const _PythonDeepIntelligenceCard({
    required this.intel,
    required this.onTap,
  });

  final DeepIntelligenceModel intel;
  final VoidCallback onTap;

  Color _tiltColor(String status) => switch (status) {
        'LOCKED_IN' => ObsidianColors.gemGreen,
        'STABLE' => ObsidianColors.starrCyan,
        'TILT_WARNING' => ObsidianColors.solarGold,
        _ => ObsidianColors.dangerRed,
      };

  String _tiltLabel(AppLocalizations l10n, String status) => switch (status) {
        'LOCKED_IN' => l10n.pyTiltLockedIn,
        'STABLE' => l10n.pyTiltStable,
        'TILT_WARNING' => l10n.pyTiltWarning,
        _ => l10n.pyTiltHigh,
      };

  String _sourceLabel(AppLocalizations l10n) => switch (intel.engineSource) {
        'python_live' => l10n.pySourceLive,
        'python_kv_pipeline' => l10n.pySourceKv,
        _ => l10n.pySourceFallback,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final psych = intel.battlePsychology;
    final tiltCol = _tiltColor(psych.tiltStatus);
    final topNemesis = intel.nemesisReport.isNotEmpty ? intel.nemesisReport.first : null;
    final topCounter = (topNemesis != null && topNemesis.recommendedCounters.isNotEmpty)
        ? topNemesis.recommendedCounters.first
        : null;
    final forecast = intel.pushForecast;

    const pyBlue = Color(0xFF3776AB);
    const pyGold = Color(0xFFFFD43B);

    return StarrPressable(
      borderRadius: 22,
      glowColor: pyBlue,
      showBorderBoost: true,
      onTap: onTap,
      child: GlassCard(
        borderRadius: 22,
        padding: const EdgeInsets.all(15),
        borderGradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [pyBlue, pyGold],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header row + engine status dot (8x8px)
            Row(
              children: [
                const Icon(Icons.insights_rounded, size: 17, color: pyGold),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    l10n.pyIntelTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textPrimary),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: pyBlue.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: pyBlue.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: intel.engineSource == 'python_live'
                              ? ObsidianColors.gemGreen
                              : pyGold,
                          boxShadow: [
                            BoxShadow(
                              color: (intel.engineSource == 'python_live'
                                      ? ObsidianColors.gemGreen
                                      : pyGold)
                                  .withValues(alpha: 0.7),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _sourceLabel(l10n),
                        textDirection: TextDirection.ltr,
                        style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Battle Psychology Strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: ObsidianColors.surfaceLevel2.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.pyRecentWr, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted)),
                        Text(
                          '${psych.recentWinRate.toStringAsFixed(0)}%',
                          textDirection: TextDirection.ltr,
                          style: ObsidianTypography.mono(fontSize: 15, color: ObsidianColors.starrCyan),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.pyStreakLabel, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted)),
                        Text(
                          psych.currentStreak >= 0
                              ? '+${psych.currentStreak}W'
                              : '${psych.currentStreak}L',
                          textDirection: TextDirection.ltr,
                          style: ObsidianTypography.mono(
                            fontSize: 15,
                            color: psych.currentStreak >= 0
                                ? ObsidianColors.gemGreen
                                : ObsidianColors.dangerRed,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: tiltCol.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: tiltCol.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      _tiltLabel(l10n, psych.tiltStatus),
                      textDirection: TextDirection.ltr,
                      style: ObsidianTypography.microBadge(locale, color: tiltCol),
                    ),
                  ),
                ],
              ),
            ),

            if (topNemesis != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  StarrNetworkImage(url: topNemesis.portraitUrl, width: 28, height: 28, borderRadius: 8),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${l10n.pyNemesisAlert}: ${topNemesis.name} (${topNemesis.lossRate.round()}%L)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ObsidianTypography.microBadge(locale, color: ObsidianColors.dangerRed),
                    ),
                  ),
                  if (topCounter != null) ...[
                    const Icon(Icons.arrow_forward_rounded, size: 14, color: ObsidianColors.textMuted),
                    const SizedBox(width: 6),
                    StarrNetworkImage(url: topCounter.portraitUrl, width: 28, height: 28, borderRadius: 8),
                    const SizedBox(width: 4),
                    Text(
                      topCounter.name,
                      textDirection: TextDirection.ltr,
                      style: ObsidianTypography.microBadge(locale, color: ObsidianColors.gemGreen),
                    ),
                  ],
                ],
              ),
            ],

            if (forecast != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Stack(
                  children: [
                    Container(height: 6, width: double.infinity, color: Colors.white.withValues(alpha: 0.08)),
                    FractionallySizedBox(
                      widthFactor: (forecast.currentTrophies /
                              (forecast.targetTrophies == 0 ? 1 : forecast.targetTrophies))
                          .clamp(0.08, 1.0),
                      child: Container(
                        height: 6,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [pyBlue, pyGold]),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Text(
                l10n.pyPushForecastLabel(
                  '${forecast.p50Matches}',
                  StarrAnimatedCounter.formatComma(forecast.targetTrophies),
                  '${forecast.estimatedHoursP50}',
                ),
                style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DeepIntelligenceBottomSheet extends StatelessWidget {
  const _DeepIntelligenceBottomSheet({required this.intel});

  final DeepIntelligenceModel intel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final maxH = MediaQuery.of(context).size.height * 0.86;
    const pyBlue = Color(0xFF3776AB);
    const pyGold = Color(0xFFFFD43B);

    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: const BoxDecoration(
        color: ObsidianColors.surfaceLevel1,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: pyBlue, width: 1.5)),
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n.pySheetTitle, style: ObsidianTypography.titleLarge(locale)),
            const SizedBox(height: 16),

            // Mode Mastery horizontal animated bars
            Text(l10n.pyModeMasteryTitle, style: ObsidianTypography.labelSmall(locale, color: pyGold)),
            const SizedBox(height: 8),
            ...intel.modeMastery.map((m) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    borderRadius: 14,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${m.mode} • ${m.strongestBrawler}',
                                textDirection: TextDirection.ltr,
                                style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textPrimary),
                              ),
                            ),
                            Text(
                              '${m.winRate.toStringAsFixed(1)}% (${m.wins}/${m.matches})',
                              textDirection: TextDirection.ltr,
                              style: ObsidianTypography.mono(fontSize: 11, color: ObsidianColors.starrCyan),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: (m.winRate / 100).clamp(0.05, 1.0)),
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeOutQuart,
                            builder: (_, v, __) => Stack(
                              children: [
                                Container(height: 7, color: Colors.white.withValues(alpha: 0.08)),
                                FractionallySizedBox(
                                  widthFactor: v,
                                  child: Container(
                                    height: 7,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: m.winRate >= 55
                                            ? const [pyBlue, ObsidianColors.gemGreen]
                                            : const [ObsidianColors.solarGold, ObsidianColors.dangerRed],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )),

            const SizedBox(height: 12),
            Text(l10n.pyTopNemesisTitle, style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.dangerRed)),
            const SizedBox(height: 8),
            ...intel.nemesisReport.take(5).map((n) {
              final counter = n.recommendedCounters.isNotEmpty ? n.recommendedCounters.first : null;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  borderRadius: 14,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      StarrNetworkImage(url: n.portraitUrl, width: 34, height: 34, borderRadius: 10),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.name, textDirection: TextDirection.ltr, style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textPrimary)),
                            Text('${n.lossesAgainst}L / ${n.encounters}G (${n.lossRate}%)', textDirection: TextDirection.ltr, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.dangerRed)),
                          ],
                        ),
                      ),
                      if (counter != null) ...[
                        StarrNetworkImage(url: counter.portraitUrl, width: 30, height: 30, borderRadius: 8),
                        const SizedBox(width: 6),
                        Text(counter.name, textDirection: TextDirection.ltr, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.gemGreen)),
                      ],
                    ],
                  ),
                ),
              );
            }),

            if (intel.pushForecast != null && intel.pushForecast!.topVelocityBrawlers.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(l10n.pyHighVelocityTitle, style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.starrCyan)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: intel.pushForecast!.topVelocityBrawlers.take(6).map((b) {
                  return GlassCard(
                    borderRadius: 14,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StarrNetworkImage(url: b.portraitUrl, width: 30, height: 30, borderRadius: 8),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${b.name} (P${b.power})', textDirection: TextDirection.ltr, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary)),
                            Text('+${b.expectedGainPerMatch}/G • ${b.trophies}', textDirection: TextDirection.ltr, style: ObsidianTypography.mono(fontSize: 10, color: ObsidianColors.solarGold)),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
