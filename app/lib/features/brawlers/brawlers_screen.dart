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
                ? 'درباره ${brawler.name} (پاور ${brawler.power} با ${brawler.trophies} کاپ) بهترین بیلد استار پاور، گجت و برنامه پوش کاپ رو بهم بگو.'
                : 'Give me the best Star Power, Gadget, Gears build and trophy push plan for ${brawler.name} (Power ${brawler.power}, ${brawler.trophies} trophies).',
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
                Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: ObsidianColors.surfaceLevel2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ObsidianColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, size: 19, color: ObsidianColors.textMuted),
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
                          child: const Icon(Icons.close_rounded,
                              size: 17, color: ObsidianColors.textSecondary),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: filterSpecs.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final spec = filterSpecs[idx];
                      final active = _filter == spec.$1;
                      return StarrPressable(
                        borderRadius: 10,
                        hapticStyle: 'light',
                        onTap: () => setState(() => _filter = spec.$1),
                        child: Container(
                          height: 34,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: active
                                ? ObsidianColors.matteGold.withValues(alpha: 0.14)
                                : ObsidianColors.surfaceLevel1,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active
                                  ? ObsidianColors.matteGold
                                  : ObsidianColors.borderSubtle,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            spec.$2,
                            style: ObsidianTypography.microBadge(
                              locale,
                              color: active
                                  ? ObsidianColors.matteGold
                                  : ObsidianColors.textSecondary,
                            ).copyWith(fontSize: 11.5),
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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 118),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 9,
                mainAxisSpacing: 10,
                childAspectRatio: 0.77,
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
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ObsidianRadii.card),
        child: Container(
          decoration: BoxDecoration(
            color: ObsidianColors.surfaceLevel1,
            borderRadius: BorderRadius.circular(ObsidianRadii.card),
            border: Border.all(color: ObsidianColors.borderSubtle, width: 1.0),
          ),
          child: Column(
            children: [
              // Clean thin top accent strip matching true in-game Rarity color
              Container(
                height: 3,
                width: double.infinity,
                color: rarityColor,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 7),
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
                                width: 66,
                                height: 66,
                              ),
                            ),
                            PositionedDirectional(
                              top: 0,
                              end: 0,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: ObsidianColors.canvasPrimary,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isMax
                                        ? ObsidianColors.matteGold
                                        : ObsidianColors.borderSubtle,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: LtrText(
                                  '${brawler.power}',
                                  style: ObsidianTypography.mono(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: isMax
                                        ? ObsidianColors.matteGold
                                        : ObsidianColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      LtrText(
                        brawler.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ObsidianTypography.microBadge(
                          locale,
                          color: ObsidianColors.textPrimary,
                        ).copyWith(fontSize: 11.5),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset('assets/icons/trophy.svg', width: 10, height: 10),
                          const SizedBox(width: 3),
                          LtrText(
                            '${brawler.trophies}',
                            style: ObsidianTypography.mono(
                              fontSize: 10,
                              color: ObsidianColors.matteGold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 15,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (brawler.starPowers.isNotEmpty)
                              Opacity(
                                opacity: brawler.ownedStarPowersCount > 0 ? 1.0 : 0.22,
                                child: StarrNetworkImage(
                                  url: brawler.starPowers.first.imageUrl,
                                  width: 13,
                                  height: 13,
                                ),
                              ),
                            const SizedBox(width: 4),
                            if (brawler.gadgets.isNotEmpty)
                              Opacity(
                                opacity: brawler.ownedGadgetsCount > 0 ? 1.0 : 0.22,
                                child: StarrNetworkImage(
                                  url: brawler.gadgets.first.imageUrl,
                                  width: 13,
                                  height: 13,
                                ),
                              ),
                            const SizedBox(width: 4),
                            Opacity(
                              opacity: brawler.gears.isNotEmpty ? 1.0 : 0.22,
                              child: StarrNetworkImage(
                                url: brawler.gears.isNotEmpty
                                    ? brawler.gears.first.imageUrl
                                    : 'https://cdn.brawlify.com/gears/regular/62000000.png',
                                width: 13,
                                height: 13,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Opacity(
                              opacity: brawler.hasHypercharge ? 1.0 : 0.22,
                              child: SvgPicture.asset(
                                'assets/icons/hypercharge.svg',
                                width: 13,
                                height: 13,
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
    final maxH = MediaQuery.of(context).size.height * 0.86;

    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: const BoxDecoration(
        color: ObsidianColors.surfaceLevel1,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: ObsidianColors.borderSubtle)),
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ObsidianColors.borderHighlight,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Hero(
                  tag: 'brawler_${brawler.id}',
                  child: Container(
                    width: 86,
                    height: 86,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel2,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: rarityColor.withValues(alpha: 0.65)),
                    ),
                    child: StarrNetworkImage(
                      url: brawler.portraitUrl,
                      width: 74,
                      height: 74,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LtrText(
                        brawler.name,
                        style: ObsidianTypography.titleLarge(locale),
                      ),
                      const SizedBox(height: 4),
                      LtrText(
                        '${brawler.rarityName} • ${brawler.className}',
                        style: ObsidianTypography.microBadge(locale, color: rarityColor),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          _BadgeChip(
                            text: 'P${brawler.power}',
                            color: brawler.power >= 11
                                ? ObsidianColors.matteGold
                                : ObsidianColors.textSecondary,
                          ),
                          _BadgeChip(
                            text: '${brawler.trophies} / ${brawler.highestTrophies} 🏆',
                            color: ObsidianColors.matteGold,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (brawler.starPowers.isNotEmpty) ...[
              Text(l10n.starPowersLabel, style: ObsidianTypography.labelSmall(locale)),
              const SizedBox(height: 6),
              ...brawler.starPowers.map(
                (sp) => _EquipmentRow(item: sp, ownedLabel: l10n.ownedLabel, missingLabel: l10n.missingLabel),
              ),
              const SizedBox(height: 12),
            ],
            if (brawler.gadgets.isNotEmpty) ...[
              Text(l10n.gadgetsLabel, style: ObsidianTypography.labelSmall(locale)),
              const SizedBox(height: 6),
              ...brawler.gadgets.map(
                (gd) => _EquipmentRow(item: gd, ownedLabel: l10n.ownedLabel, missingLabel: l10n.missingLabel),
              ),
              const SizedBox(height: 12),
            ],
            if (brawler.gears.isNotEmpty) ...[
              Text(l10n.gearsLabel, style: ObsidianTypography.labelSmall(locale)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: brawler.gears
                    .map(
                      (g) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                        decoration: BoxDecoration(
                          color: ObsidianColors.surfaceLevel2,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ObsidianColors.borderSubtle),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StarrNetworkImage(url: g.imageUrl, width: 18, height: 18),
                            const SizedBox(width: 6),
                            LtrText(
                              g.name,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
            ],
            if (upgradeInfo != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ObsidianColors.surfaceLevel2,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ObsidianColors.borderSubtle),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.costToPower11,
                      style: ObsidianTypography.microBadge(
                        locale,
                        color: ObsidianColors.textSecondary,
                      ),
                    ),
                    LtrText(
                      '${upgradeInfo!.coinsNeeded} Coins • ${upgradeInfo!.ppNeeded} PP',
                      style: ObsidianTypography.mono(
                        fontSize: 11,
                        color: ObsidianColors.matteGold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            PrimaryGradientButton(
              height: 48,
              label: l10n.askAiAboutBrawler,
              icon: Icons.auto_awesome_rounded,
              backgroundColor: ObsidianColors.matteCyan,
              onTap: onAskAi,
            ),
          ],
        ),
      ),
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
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
      child: LtrText(
        text,
        style: ObsidianTypography.mono(fontSize: 11, color: color),
      ),
    );
  }
}

class _EquipmentRow extends StatelessWidget {
  const _EquipmentRow({
    required this.item,
    required this.ownedLabel,
    required this.missingLabel,
  });

  final EquipmentItem item;
  final String ownedLabel;
  final String missingLabel;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
      child: Row(
        children: [
          Opacity(
            opacity: item.owned ? 1.0 : 0.3,
            child: StarrNetworkImage(url: item.imageUrl, width: 28, height: 28),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: LtrText(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ObsidianTypography.labelSmall(
                locale,
                color: item.owned
                    ? ObsidianColors.textPrimary
                    : ObsidianColors.textMuted,
              ),
            ),
          ),
          Text(
            item.owned ? ownedLabel : missingLabel,
            style: ObsidianTypography.microBadge(
              locale,
              color: item.owned ? ObsidianColors.matteGreen : ObsidianColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
