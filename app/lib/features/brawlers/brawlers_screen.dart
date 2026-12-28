import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/rust/starriq_engine_bridge.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/demo_fixtures.dart';

enum _BrawlerFilter { all, power11, hypercharged, upgradePriority, highestTrophies, easyPush }

class BrawlersScreen extends StatefulWidget {
  const BrawlersScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<BrawlersScreen> createState() => _BrawlersScreenState();
}

class _BrawlersScreenState extends State<BrawlersScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  _BrawlerFilter _filter = _BrawlerFilter.all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => _query = _searchCtrl.text.trim().toLowerCase());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPendingInspect());
  }

  void _checkPendingInspect() {
    final targetId = widget.appState.pendingBrawlerInspectId;
    if (targetId == null || widget.appState.player == null) return;
    widget.appState.clearPendingBrawlerInspect();
    final match = widget.appState.player!.brawlers
        .where((b) => b.id == targetId)
        .firstOrNull;
    if (match != null && mounted) {
      _openInspector(match);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<BrawlerModel> _filteredList() {
    final player = widget.appState.player;
    final analysis = widget.appState.analysis;
    if (player == null) return [];

    var list = List<BrawlerModel>.from(player.brawlers);

    // Search supporting both Persian aliases and English names
    if (_query.isNotEmpty) {
      final aliased = DemoFixtures.persianAliases[_query] ?? _query;
      list = list.where((b) {
        final lower = b.name.toLowerCase();
        return lower.contains(_query) ||
            lower.contains(aliased) ||
            b.rarityName.toLowerCase().contains(_query);
      }).toList();
    }

    switch (_filter) {
      case _BrawlerFilter.all:
        break;
      case _BrawlerFilter.power11:
        list = list.where((b) => b.power >= 11).toList();
      case _BrawlerFilter.hypercharged:
        list = list.where((b) => b.hasHypercharge).toList();
      case _BrawlerFilter.upgradePriority:
        final order = <int, int>{};
        if (analysis != null) {
          for (var i = 0; i < analysis.upgradePriorities.length; i++) {
            order[analysis.upgradePriorities[i].id] = i;
          }
        }
        list = list.where((b) => b.power < 11).toList()
          ..sort((a, b) => (order[a.id] ?? 999).compareTo(order[b.id] ?? 999));
      case _BrawlerFilter.highestTrophies:
        list.sort((a, b) => b.trophies.compareTo(a.trophies));
      case _BrawlerFilter.easyPush:
        final order = <int, int>{};
        if (analysis != null) {
          for (var i = 0; i < analysis.milestones.easyPushBrawlers.length; i++) {
            order[analysis.milestones.easyPushBrawlers[i].id] = i;
          }
        }
        list = list.where((b) => b.power >= 9 && b.trophies < 1000).toList()
          ..sort((a, b) => (order[a.id] ?? 999).compareTo(order[b.id] ?? 999));
    }

    return list;
  }

  void _openInspector(BrawlerModel brawler) {
    final analysis = widget.appState.analysis;
    final upgradeInfo = analysis?.upgradePriorities
        .where((u) => u.id == brawler.id)
        .firstOrNull;
    final pushInfo = analysis?.milestones.easyPushBrawlers
        .where((e) => e.id == brawler.id)
        .firstOrNull;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BrawlerInspectorSheet(
        brawler: brawler,
        upgradeInfo: upgradeInfo,
        pushInfo: pushInfo,
        onAskAi: () {
          Navigator.of(context).pop();
          widget.appState.openAiCoachWithPrompt(
            brawler: brawler,
            prompt: widget.appState.isRtl
                ? 'درباره ${brawler.name} (پاور ${brawler.power} با ${brawler.trophies} کاپ) بهترین بیلد استار پاور/گجت و برنامه پوش کاپ رو بهم بگو.'
                : 'Give me the best Star Power/Gadget build and push plan for ${brawler.name} (Power ${brawler.power}, ${brawler.trophies} trophies).',
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final items = _filteredList();

    final filterSpecs = [
      (_BrawlerFilter.all, l10n.filterAll),
      (_BrawlerFilter.power11, l10n.filterPower11),
      (_BrawlerFilter.hypercharged, l10n.filterHypercharged),
      (_BrawlerFilter.upgradePriority, l10n.filterUpgradePriority),
      (_BrawlerFilter.highestTrophies, l10n.filterHighestTrophies),
      (_BrawlerFilter.easyPush, l10n.filterEasyPush),
    ];

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              children: [
                // Glass Search Input (height 48, radius 14)
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: ObsidianColors.inputGlassFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, size: 20, color: ObsidianColors.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          style: ObsidianTypography.bodyMedium(locale),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            hintText: l10n.searchBrawlersHint,
                            hintStyle: ObsidianTypography.bodyMedium(
                              locale,
                              color: ObsidianColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      if (_query.isNotEmpty)
                        StarrPressable(
                          borderRadius: 99,
                          onTap: () => _searchCtrl.clear(),
                          child: const Icon(Icons.close_rounded, size: 18, color: ObsidianColors.textSecondary),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // Horizontal filter chips (height 36, radius 12)
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: filterSpecs.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final spec = filterSpecs[idx];
                      final active = _filter == spec.$1;
                      return StarrPressable(
                        borderRadius: 12,
                        hapticStyle: 'light',
                        onTap: () => setState(() => _filter = spec.$1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: active
                                ? ObsidianColors.starrCyan.withValues(alpha: 0.2)
                                : ObsidianColors.surfaceLevel1,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active
                                  ? ObsidianColors.starrCyan
                                  : Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            spec.$2,
                            style: ObsidianTypography.labelSmall(
                              locale,
                              color: active
                                  ? ObsidianColors.starrCyan
                                  : ObsidianColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 114),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 12,
                childAspectRatio: 0.76,
              ),
              itemCount: items.length,
              itemBuilder: (_, index) {
                final b = items[index];
                return _BrawlerTile(
                  brawler: b,
                  onTap: () => _openInspector(b),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BrawlerTile extends StatelessWidget {
  const _BrawlerTile({
    required this.brawler,
    required this.onTap,
  });

  final BrawlerModel brawler;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final rarityColor = ObsidianColors.rarityColor(brawler.rarityName);
    final isMax = brawler.power >= 11;

    return StarrPressable(
      borderRadius: ObsidianRadii.card,
      glowColor: rarityColor,
      showBorderBoost: true,
      onTap: onTap,
      child: GlassCard(
        borderRadius: ObsidianRadii.card,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            Container(
              height: 3,
              width: double.infinity,
              color: rarityColor,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Hero(
                            tag: 'brawler_${brawler.id}',
                            child: StarrNetworkImage(
                              url: brawler.portraitUrl,
                              width: 72,
                              height: 72,
                            ),
                          ),
                          PositionedDirectional(
                            top: 0,
                            end: 0,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: ObsidianColors.surfaceLevel1,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isMax
                                      ? ObsidianColors.hyperPurple
                                      : Colors.white.withValues(alpha: 0.25),
                                  width: isMax ? 1.5 : 1,
                                ),
                                boxShadow: isMax
                                    ? [
                                        BoxShadow(
                                          color: ObsidianColors.hyperPurple
                                              .withValues(alpha: 0.55),
                                          blurRadius: 8,
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${brawler.power}',
                                textDirection: TextDirection.ltr,
                                style: ObsidianTypography.mono(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: isMax
                                      ? ObsidianColors.hyperPink
                                      : ObsidianColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      brawler.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: ObsidianTypography.labelSmall(
                        locale,
                        color: ObsidianColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: ObsidianColors.solarGold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset('assets/icons/trophy.svg', width: 11, height: 11),
                          const SizedBox(width: 3),
                          Text(
                            '${brawler.trophies}',
                            textDirection: TextDirection.ltr,
                            style: ObsidianTypography.mono(
                              fontSize: 10,
                              color: ObsidianColors.solarGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Bottom equipment micro-bar (14x14 real icons, 25% opacity if locked)
                    SizedBox(
                      height: 18,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (brawler.starPowers.isNotEmpty)
                            Opacity(
                              opacity: brawler.ownedStarPowersCount > 0 ? 1.0 : 0.25,
                              child: StarrNetworkImage(
                                url: brawler.starPowers.first.imageUrl,
                                width: 14,
                                height: 14,
                              ),
                            ),
                          const SizedBox(width: 4),
                          if (brawler.gadgets.isNotEmpty)
                            Opacity(
                              opacity: brawler.ownedGadgetsCount > 0 ? 1.0 : 0.25,
                              child: StarrNetworkImage(
                                url: brawler.gadgets.first.imageUrl,
                                width: 14,
                                height: 14,
                              ),
                            ),
                          const SizedBox(width: 4),
                          Opacity(
                            opacity: brawler.gears.isNotEmpty ? 1.0 : 0.25,
                            child: StarrNetworkImage(
                              url: brawler.gears.isNotEmpty
                                  ? brawler.gears.first.imageUrl
                                  : 'https://cdn.brawlify.com/gears/regular/62000000.png',
                              width: 14,
                              height: 14,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Opacity(
                            opacity: brawler.hasHypercharge ? 1.0 : 0.25,
                            child: SvgPicture.asset(
                              'assets/icons/hypercharge.svg',
                              width: 15,
                              height: 15,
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
      ),
    );
  }
}

class _BrawlerInspectorSheet extends StatelessWidget {
  const _BrawlerInspectorSheet({
    required this.brawler,
    required this.upgradeInfo,
    required this.pushInfo,
    required this.onAskAi,
  });

  final BrawlerModel brawler;
  final UpgradeRecommendation? upgradeInfo;
  final EasyPushCandidate? pushInfo;
  final VoidCallback onAskAi;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final rarityColor = ObsidianColors.rarityColor(brawler.rarityName);
    final maxH = MediaQuery.of(context).size.height * 0.88;

    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: const BoxDecoration(
        color: ObsidianColors.surfaceLevel1,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: ObsidianColors.borderHighlightTopLeft, width: 1.2),
        ),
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
            // Header
            Row(
              children: [
                Hero(
                  tag: 'brawler_${brawler.id}',
                  child: Container(
                    width: 118,
                    height: 118,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      color: rarityColor.withValues(alpha: 0.12),
                      border: Border.all(color: rarityColor.withValues(alpha: 0.5)),
                    ),
                    child: StarrNetworkImage(
                      url: brawler.portraitUrl,
                      width: 106,
                      height: 106,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        brawler.name,
                        textDirection: TextDirection.ltr,
                        style: ObsidianTypography.titleLarge(locale).copyWith(fontSize: 26),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _BadgeChip(text: brawler.rarityName, color: rarityColor),
                          _BadgeChip(text: brawler.className, color: ObsidianColors.starrCyan),
                          _BadgeChip(
                            text: 'Power ${brawler.power}',
                            color: brawler.power >= 11
                                ? ObsidianColors.hyperPink
                                : ObsidianColors.textSecondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          SvgPicture.asset('assets/icons/trophy.svg', width: 18, height: 18),
                          const SizedBox(width: 6),
                          Text(
                            '${brawler.trophies} / ${brawler.highestTrophies}',
                            textDirection: TextDirection.ltr,
                            style: ObsidianTypography.mono(
                              fontSize: 14,
                              color: ObsidianColors.solarGold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Meta Win Rate: ${brawler.metaWinRate}%',
                        textDirection: TextDirection.ltr,
                        style: ObsidianTypography.mono(
                          fontSize: 11,
                          color: ObsidianColors.gemGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Rust Upgrade Score Card
            GlassCard(
              borderRadius: 18,
              fillColor: ObsidianColors.surfaceLevel2,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  PowerRingGauge(
                    score: upgradeInfo?.priorityScore ??
                        (brawler.power >= 11 ? 95.0 : 58.0),
                    size: 52,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.rustUpgradeScore,
                          style: ObsidianTypography.labelSmall(
                            locale,
                            color: ObsidianColors.starrCyan,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (upgradeInfo != null)
                          Text(
                            '${l10n.costToPower11}: ${StarrAnimatedCounter.formatComma(upgradeInfo!.coinsNeeded)} Coins • ${StarrAnimatedCounter.formatComma(upgradeInfo!.ppNeeded)} PP',
                            style: ObsidianTypography.mono(fontSize: 11),
                          )
                        else
                          Text(
                            l10n.filterPower11,
                            style: ObsidianTypography.labelSmall(
                              locale,
                              color: ObsidianColors.gemGreen,
                            ),
                          ),
                        if (pushInfo != null)
                          Text(
                            '${l10n.pushPotential}: +${pushInfo!.gainPotential} (${pushInfo!.difficultyLabel})',
                            style: ObsidianTypography.microBadge(
                              locale,
                              color: ObsidianColors.solarGold,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _EquipmentSection(title: l10n.starPowersLabel, items: brawler.starPowers),
            const SizedBox(height: 12),
            _EquipmentSection(title: l10n.gadgetsLabel, items: brawler.gadgets),
            if (brawler.gears.isNotEmpty) ...[
              const SizedBox(height: 12),
              _EquipmentSection(title: l10n.gearsLabel, items: brawler.gears),
            ],
            const SizedBox(height: 12),
            GlassCard(
              borderRadius: 14,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  SvgPicture.asset('assets/icons/hypercharge.svg', width: 28, height: 28),
                  const SizedBox(width: 10),
                  Text(
                    l10n.hyperchargeLabel,
                    style: ObsidianTypography.bodyMedium(locale),
                  ),
                  const Spacer(),
                  Icon(
                    brawler.hasHypercharge
                        ? Icons.check_circle_rounded
                        : Icons.lock_outline_rounded,
                    color: brawler.hasHypercharge
                        ? ObsidianColors.gemGreen
                        : ObsidianColors.textMuted,
                    size: 20,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            PrimaryGradientButton(
              height: 50,
              label: l10n.askAiAboutBrawler,
              icon: Icons.auto_awesome_rounded,
              onTap: onAskAi,
            ),
          ],
        ),
      ),
    );
  }
}

class _EquipmentSection extends StatelessWidget {
  const _EquipmentSection({required this.title, required this.items});

  final String title;
  final List<EquipmentItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textSecondary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            return Opacity(
              opacity: item.owned ? 1.0 : 0.45,
              child: GlassCard(
                borderRadius: 14,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StarrNetworkImage(url: item.imageUrl, width: 34, height: 34),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          textDirection: TextDirection.ltr,
                          style: ObsidianTypography.labelSmall(
                            locale,
                            color: ObsidianColors.textPrimary,
                          ),
                        ),
                        Text(
                          item.owned ? l10n.ownedLabel : l10n.missingLabel,
                          style: ObsidianTypography.microBadge(
                            locale,
                            color: item.owned
                                ? ObsidianColors.gemGreen
                                : ObsidianColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        textDirection: TextDirection.ltr,
        style: ObsidianTypography.microBadge(
          Localizations.localeOf(context),
          color: color,
        ),
      ),
    );
  }
}
