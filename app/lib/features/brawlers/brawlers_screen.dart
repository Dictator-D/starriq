import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/ask_coach_sheet.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/map_analysis_cache.dart';

class BrawlersScreen extends StatefulWidget {
  const BrawlersScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<BrawlersScreen> createState() => _BrawlersScreenState();
}

class _BrawlersScreenState extends State<BrawlersScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() => setState(() => _query = _searchCtrl.text.trim().toLowerCase()));
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPendingInspects());
  }

  @override
  void didUpdateWidget(covariant BrawlersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPendingInspects());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _checkPendingInspects() {
    if (!mounted) return;
    final state = widget.appState;
    final bId = state.pendingBrawlerInspectId;
    if (bId != null) {
      state.clearPendingBrawlerInspect();
      final match = state.player?.brawlers.where((b) => b.id == bId);
      if (match != null && match.isNotEmpty) {
        _openBrawlerSheet(match.first);
      }
    }
    final mId = state.pendingMapInspectId;
    if (mId != null) {
      state.clearPendingMapInspect();
      final match = state.activeEvents.where((e) => e.slotId == mId);
      if (match.isNotEmpty) {
        _openMapSheet(match.first);
      }
    }
  }

  void _openBrawlerSheet(BrawlerModel b) {
    final state = widget.appState;
    final isRtl = state.isRtl;
    final rarityColor = ObsidianColors.rarityColor(b.rarityName);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final locale = Localizations.localeOf(ctx);
        final l10n = AppLocalizations.of(ctx);
        final gap = (1000 - b.trophies).clamp(0, 1000);
        return Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
          decoration: const BoxDecoration(
            color: ObsidianColors.surfaceLevel1,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: ObsidianColors.borderHighlight)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ObsidianColors.borderHighlight,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: ObsidianColors.surfaceLevel2,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: rarityColor.withValues(alpha: 0.7), width: 1.5),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: StarrNetworkImage(url: b.portraitUrl, width: 74, height: 74, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LtrText(
                            b.name,
                            style: ObsidianTypography.titleLarge(locale),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _TagChip(text: b.rarityName, color: rarityColor),
                              _TagChip(
                                text: StarrFormatters.formatPowerLabel(b.power, isFa: isRtl),
                                color: ObsidianColors.matteGold,
                                isRtlAware: isRtl,
                              ),
                              if (b.hasHypercharge)
                                const _TagChip(text: 'HC', color: ObsidianColors.matteCyan),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              SvgPicture.asset('assets/icons/trophy.svg', width: 14, height: 14),
                              const SizedBox(width: 5),
                              LtrText(
                                '${b.trophies}  (Peak ${b.highestTrophies})',
                                style: ObsidianTypography.mono(
                                  fontSize: 12,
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
                const SizedBox(height: 14),
                if (b.trophies < 1000)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ObsidianColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.flag_rounded, size: 16, color: ObsidianColors.matteGold),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isRtl
                                ? 'فاصله تا پرستیژ ۱ (۱,۰۰۰ کاپ): ${StarrFormatters.formatInt(gap, isFa: true)} کاپ'
                                : 'Gap to Prestige 1 (1,000T): $gap trophies',
                            style: ObsidianTypography.labelSmall(
                              locale,
                              color: ObsidianColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                _EquipmentSection(title: l10n.equipmentStarPowers, items: b.starPowers),
                const SizedBox(height: 10),
                _EquipmentSection(title: l10n.equipmentGadgets, items: b.gadgets),
                if (b.gears.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _EquipmentSection(title: l10n.equipmentGears, items: b.gears),
                ],
                const SizedBox(height: 18),
                PrimaryGradientButton(
                  label: l10n.analyzeWithCoach,
                  backgroundColor: ObsidianColors.matteGold,
                  onTap: () {
                    Navigator.pop(ctx);
                    showAskCoachSheet(
                      context,
                      state,
                      CoachContextEntity(
                        kind: 'brawler',
                        title: b.name,
                        subtitle: isRtl
                            ? '${StarrFormatters.formatPowerLabel(b.power, isFa: true)} • ${StarrFormatters.formatInt(b.trophies, isFa: true)} کاپ'
                            : 'P${b.power} • ${b.trophies} trophies',
                        iconUrl: b.portraitUrl,
                        brawler: b,
                        accentColor: rarityColor,
                        suggestionsFa: [
                          'بهترین بیلد و گجت برای ${b.name} چیه؟',
                          'توی کدوم مپ‌های الان ${b.name} بهتره؟',
                          'چطور با ${b.name} سریع‌تر کاپ بزنم؟',
                        ],
                        suggestionsEn: [
                          'Best build & gadgets for ${b.name}?',
                          'Best active maps for ${b.name}?',
                          'How do I push ${b.name} faster?',
                        ],
                      ),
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

  void _openMapSheet(ActiveEventModel ev) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SmartMapAnalysisSheet(
        appState: widget.appState,
        event: ev,
        onOpenBrawler: (b) => _openBrawlerSheet(b),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;
    final subTab = state.hubSubTab;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // Top Segmented Switcher: Brawlers | Maps | Starr Road
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Container(
              height: 44,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: ObsidianColors.surfaceLevel1,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ObsidianColors.borderSubtle),
              ),
              child: Row(
                children: [
                  _SubTabButton(
                    label: l10n.navBrawlers,
                    active: subTab == 0,
                    onTap: () => state.setHubSubTab(0),
                  ),
                  _SubTabButton(
                    label: l10n.mapsTitle,
                    active: subTab == 1,
                    onTap: () => state.setHubSubTab(1),
                  ),
                  _SubTabButton(
                    label: l10n.starrRoadTitle,
                    active: subTab == 2,
                    onTap: () => state.setHubSubTab(2),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: subTab == 0
                ? _buildBrawlersTab(locale, l10n, state)
                : subTab == 1
                    ? _buildMapsTab(locale, l10n, state)
                    : _buildStarrRoadTab(locale, l10n, state),
          ),
        ],
      ),
    );
  }

  Widget _buildBrawlersTab(Locale locale, AppLocalizations l10n, StarrAppState state) {
    final player = state.player;
    if (player == null) return const SizedBox.shrink();

    final list = player.brawlers.where((b) {
      if (_query.isNotEmpty && !b.name.toLowerCase().contains(_query)) return false;
      return switch (_filter) {
        'p11' => b.power >= 11,
        'hc' => b.hasHypercharge,
        'upgrade' => b.power < 11,
        _ => true,
      };
    }).toList();

    if (_filter == 'upgrade') {
      list.sort((a, b) => b.power.compareTo(a.power) != 0
          ? b.power.compareTo(a.power)
          : b.trophies.compareTo(a.trophies));
    } else if (_filter == 'easy') {
      list.sort((a, b) => (1000 - a.trophies).compareTo(1000 - b.trophies));
    } else {
      list.sort((a, b) => b.trophies.compareTo(a.trophies));
    }

    final chips = [
      ('all', l10n.filterAll),
      ('p11', l10n.filterPower11),
      ('hc', l10n.filterHypercharged),
      ('upgrade', l10n.filterUpgradePriority),
      ('easy', l10n.filterEasyPush),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: ObsidianColors.surfaceLevel2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ObsidianColors.borderSubtle),
            ),
            child: Row(
              children: [
                const Icon(Icons.search_rounded, size: 18, color: ObsidianColors.textMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    style: ObsidianTypography.bodyMedium(locale),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: l10n.searchBrawlersHint,
                      hintStyle: ObsidianTypography.microBadge(
                        locale,
                        color: ObsidianColors.textMuted,
                      ).copyWith(fontSize: 12.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: chips.map((c) {
              final active = _filter == c.$1;
              return StarrPressable(
                borderRadius: 9,
                onTap: () => setState(() => _filter = c.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: active
                        ? ObsidianColors.matteGold.withValues(alpha: 0.16)
                        : ObsidianColors.surfaceLevel1,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: active ? ObsidianColors.matteGold : ObsidianColors.borderSubtle,
                    ),
                  ),
                  child: Text(
                    c.$2,
                    style: ObsidianTypography.microBadge(
                      locale,
                      color: active ? ObsidianColors.matteGold : ObsidianColors.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: GridView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 126),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 9,
              mainAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final b = list[i];
              final rc = ObsidianColors.rarityColor(b.rarityName);
              return StarrPressable(
                borderRadius: 18,
                onTap: () => _openBrawlerSheet(b),
                child: Container(
                  decoration: BoxDecoration(
                    color: ObsidianColors.surfaceLevel1,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: ObsidianColors.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: rc,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(6, 7, 6, 6),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(20),
                                    child: StarrNetworkImage(
                                      url: b.portraitUrl,
                                      width: 60,
                                      height: 60,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: -4,
                                    right: -6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: b.power >= 11
                                            ? ObsidianColors.matteGold
                                            : ObsidianColors.surfaceLevel2,
                                        borderRadius: BorderRadius.circular(7),
                                        border: Border.all(
                                          color: b.power >= 11
                                              ? ObsidianColors.canvasPrimary.withValues(alpha: 0.45)
                                              : ObsidianColors.borderHighlight,
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Text(
                                        StarrFormatters.toLocalizedDigits('${b.power}', isFa: state.isRtl),
                                        style: ObsidianTypography.mono(
                                          fontSize: 9.5,
                                          color: b.power >= 11
                                              ? ObsidianColors.canvasPrimary
                                              : ObsidianColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              LtrText(
                                b.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: ObsidianColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SvgPicture.asset('assets/icons/trophy.svg', width: 10, height: 10),
                                  const SizedBox(width: 3),
                                  LtrText(
                                    '${b.trophies}',
                                    style: ObsidianTypography.mono(
                                      fontSize: 10,
                                      color: ObsidianColors.matteGold,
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
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMapsTab(Locale locale, AppLocalizations l10n, StarrAppState state) {
    final events = state.activeEvents;
    final roster = state.player?.brawlers ?? const [];
    if (events.isEmpty) {
      return Center(
        child: Text(
          state.isRtl ? 'در حال دریافت مپ‌های فعال...' : 'Loading active maps...',
          style: ObsidianTypography.bodyMedium(locale, color: ObsidianColors.textMuted),
        ),
      );
    }
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 126),
      itemCount: events.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final ev = events[i];
        return StarrPressable(
          borderRadius: 15,
          onTap: () => _openMapSheet(ev),
          child: GlassCard(
            borderRadius: 15,
            padding: const EdgeInsets.all(11),
            child: Row(
              children: [
                ClipOval(
                  child: StarrNetworkImage(
                    url: ev.mapImageUrl,
                    width: 58,
                    height: 58,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (ev.modeIconUrl.isNotEmpty) ...[
                            StarrNetworkImage(url: ev.modeIconUrl, width: 15, height: 15),
                            const SizedBox(width: 5),
                          ],
                          LtrText(
                            ev.modeName,
                            style: ObsidianTypography.microBadge(
                              locale,
                              color: ObsidianColors.matteGold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      LtrText(
                        ev.mapName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ObsidianTypography.titleMedium(locale).copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: ev.topMetaBrawlers.take(3).map((m) {
                          final owned = roster.where((b) => b.id == m.id);
                          final isP11 = owned.isNotEmpty && owned.first.power >= 11;
                          return Container(
                            margin: const EdgeInsets.only(right: 5),
                            padding: const EdgeInsets.all(1.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isP11 ? ObsidianColors.matteGreen : ObsidianColors.borderSubtle,
                                width: 1.5,
                              ),
                            ),
                            child: ClipOval(
                              child: StarrNetworkImage(
                                url: m.portraitUrl,
                                width: 24,
                                height: 24,
                                fit: BoxFit.cover,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 18, color: ObsidianColors.textMuted),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStarrRoadTab(Locale locale, AppLocalizations l10n, StarrAppState state) {
    final showcase = state.season.brawlersShowcase;
    final ownedIds = (state.player?.brawlers ?? const []).map((b) => b.id).toSet();

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 126),
      itemCount: showcase.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final sb = showcase[i];
        final isOwned = ownedIds.contains(sb.id);
        final rc = ObsidianColors.rarityColor(sb.rarityName);
        final badgeLabel = sb.status == 'early_access'
            ? l10n.earlyAccessBadge
            : sb.status == 'upcoming'
                ? l10n.upcomingBadge
                : l10n.newBadge;
        return StarrPressable(
          borderRadius: 18,
          onTap: () => showAskCoachSheet(
            context,
            state,
            CoachContextEntity(
              kind: 'brawler_blast',
              title: sb.name,
              subtitle: '${sb.rarityName} • ${sb.className}',
              iconUrl: sb.portraitUrl,
              accentColor: rc,
              suggestionsFa: [
                'آیا ${sb.name} ارزش خرج کردن کردیت را دارد؟',
                'برای ${sb.name} باکس زودهنگام بخرم یا صبر کنم؟',
                'توی چه مودهایی ${sb.name} بیشترین کاربرد را دارد؟',
              ],
              suggestionsEn: [
                'Is ${sb.name} worth spending credits on?',
                'Should I open Early Access boxes or wait?',
                'Which modes suit ${sb.name} best?',
              ],
            ),
          ),
          child: GlassCard(
            borderRadius: 18,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: ObsidianColors.surfaceLevel2,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: rc.withValues(alpha: 0.6)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: StarrNetworkImage(
                      url: sb.portraitUrl,
                      width: 54,
                      height: 54,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          LtrText(
                            sb.name,
                            style: ObsidianTypography.titleMedium(locale).copyWith(fontSize: 15),
                          ),
                          _TagChip(
                            text: isOwned ? l10n.statusOwned : badgeLabel,
                            color: isOwned ? ObsidianColors.matteGreen : ObsidianColors.matteGold,
                            isRtlAware: state.isRtl,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        state.isRtl ? sb.summaryFa : sb.summaryEn,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ObsidianTypography.microBadge(
                          locale,
                          color: ObsidianColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          if (sb.boxImageUrl != null && sb.boxImageUrl!.isNotEmpty) ...[
                            StarrNetworkImage(url: sb.boxImageUrl!, width: 16, height: 16),
                            const SizedBox(width: 6),
                          ],
                          if (sb.creditCost != null) ...[
                            SvgPicture.asset('assets/icons/credits.svg', width: 14, height: 14),
                            const SizedBox(width: 4),
                            LtrText(
                              '${sb.creditCost}',
                              style: ObsidianTypography.mono(
                                fontSize: 11,
                                color: ObsidianColors.matteCyan,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SubTabButton extends StatelessWidget {
  const _SubTabButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: active ? ObsidianColors.surfaceLevel2 : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: active
                ? Border.all(color: ObsidianColors.matteGold.withValues(alpha: 0.45))
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ObsidianTypography.microBadge(
              locale,
              color: active ? ObsidianColors.matteGold : ObsidianColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.text,
    required this.color,
    this.isRtlAware = false,
  });
  final String text;
  final Color color;
  final bool isRtlAware;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: isRtlAware
          ? Text(
              text,
              style: ObsidianTypography.microBadge(locale, color: color).copyWith(fontSize: 9.5),
            )
          : LtrText(
              text,
              style: ObsidianTypography.mono(fontSize: 9.5, color: color),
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
    final locale = Localizations.localeOf(context);
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textSecondary),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            return Opacity(
              opacity: item.owned ? 1.0 : 0.4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: ObsidianColors.surfaceLevel2,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: item.owned
                        ? ObsidianColors.matteGreen.withValues(alpha: 0.4)
                        : ObsidianColors.borderSubtle,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StarrNetworkImage(url: item.imageUrl, width: 22, height: 22),
                    const SizedBox(width: 6),
                    LtrText(
                      item.name,
                      style: ObsidianTypography.microBadge(
                        locale,
                        color: ObsidianColors.textPrimary,
                      ),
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

class _SmartMapAnalysisSheet extends StatefulWidget {
  const _SmartMapAnalysisSheet({
    required this.appState,
    required this.event,
    required this.onOpenBrawler,
  });

  final StarrAppState appState;
  final ActiveEventModel event;
  final ValueChanged<BrawlerModel> onOpenBrawler;

  @override
  State<_SmartMapAnalysisSheet> createState() => _SmartMapAnalysisSheetState();
}

class _SmartMapAnalysisSheetState extends State<_SmartMapAnalysisSheet> {
  SmartMapAnalysisModel? _analysis;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalysis();
  }

  Future<void> _loadAnalysis() async {
    final state = widget.appState;
    final player = state.player;
    final ev = widget.event;
    if (player == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final rosterHash = MapAnalysisCache.computeRosterHash(player.brawlers);
    final cached = await state.mapAnalysisCache.get(ev.effectiveMapId, rosterHash);
    if (cached != null) {
      if (mounted) {
        setState(() {
          _analysis = cached;
          _loading = false;
        });
      }
      return;
    }

    final fetched = await state.repository.analyzeMap(
      playerTag: player.tag,
      event: ev,
      dislikedBrawlers: state.memory.dislikedBrawlers,
    );
    if (fetched != null) {
      await state.mapAnalysisCache.put(ev.effectiveMapId, rosterHash, fetched);
    }
    if (mounted) {
      setState(() {
        _analysis = fetched;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final isRtl = state.isRtl;
    final locale = Localizations.localeOf(context);
    final l10n = AppLocalizations.of(context);
    final ev = widget.event;
    final roster = state.player?.brawlers ?? const [];
    final data = _analysis;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.84),
      decoration: const BoxDecoration(
        color: ObsidianColors.surfaceElevated,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: ObsidianColors.borderElevated)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: ObsidianColors.borderElevated,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                ClipOval(
                  child: StarrNetworkImage(
                    url: ev.mapImageUrl,
                    width: 88,
                    height: 88,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (ev.modeIconUrl.isNotEmpty) ...[
                            StarrNetworkImage(url: ev.modeIconUrl, width: 18, height: 18),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: LtrText(
                              ev.modeName,
                              style: ObsidianTypography.microBadge(locale, color: ObsidianColors.champagneGold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LtrText(ev.mapName, style: ObsidianTypography.titleLarge(locale).copyWith(fontSize: 18)),
                      if (data != null) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: ObsidianColors.royalSapphire.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isRtl ? data.archetypeLabelFa : data.archetypeLabelEn,
                            style: ObsidianTypography.microBadge(locale, color: ObsidianColors.royalSapphireSoft),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_loading)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: ObsidianColors.surfaceInset,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ObsidianColors.tacticalTeal.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: ObsidianColors.tacticalTeal),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isRtl
                            ? 'در حال تحلیل مپ و تطبیق با براولرهای شما...'
                            : 'Analyzing map geometry against your roster...',
                        style: ObsidianTypography.microBadge(locale, color: ObsidianColors.tacticalTeal),
                      ),
                    ),
                  ],
                ),
              )
            else if (data != null && data.picks.isNotEmpty) ...[
              ...data.picks.take(5).map((p) {
                final owned = roster.where((b) => b.id == p.brawlerId);
                final isP11 = p.power >= 11;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: () {
                      if (owned.isNotEmpty) {
                        Navigator.pop(context);
                        widget.onOpenBrawler(owned.first);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ObsidianColors.surfaceInset,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isP11
                              ? ObsidianColors.emeraldMint.withValues(alpha: 0.45)
                              : ObsidianColors.borderInset,
                        ),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: StarrNetworkImage(url: p.portraitUrl, width: 40, height: 40, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isRtl
                                      ? '${p.name} (${StarrFormatters.formatPowerLabel(p.power, isFa: true)}${p.hasHypercharge ? " • HC" : ""})'
                                      : '${p.name}  (P${p.power}${p.hasHypercharge ? " • HC" : ""})',
                                  style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textPrimary),
                                ),
                                Text(
                                  isRtl ? p.reasonFa : p.reasonEn,
                                  style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          LtrText(
                            p.compositeScore.toStringAsFixed(0),
                            style: ObsidianTypography.mono(
                              fontSize: 13,
                              color: isP11 ? ObsidianColors.emeraldMint : ObsidianColors.champagneGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              if ((isRtl ? data.avoidTipFa : data.avoidTipEn).isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ObsidianColors.imperialCrimson.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: ObsidianColors.imperialCrimson.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    isRtl ? data.avoidTipFa : data.avoidTipEn,
                    style: ObsidianTypography.microBadge(locale, color: ObsidianColors.crimsonSoft),
                  ),
                ),
            ] else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ev.topMetaBrawlers.map((m) {
                  final owned = roster.where((b) => b.id == m.id);
                  final isP11 = owned.isNotEmpty && owned.first.power >= 11;
                  return Container(
                    width: 96,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceInset,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isP11 ? ObsidianColors.emeraldMint : ObsidianColors.borderInset,
                      ),
                    ),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: StarrNetworkImage(url: m.portraitUrl, width: 42, height: 42, fit: BoxFit.cover),
                        ),
                        const SizedBox(height: 4),
                        LtrText(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textPrimary)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 16),
            PrimaryGradientButton(
              label: l10n.sendToCoach,
              backgroundColor: ObsidianColors.tacticalTeal,
              onTap: () {
                final parentCtx = Navigator.of(context).context;
                Navigator.pop(context);
                showAskCoachSheet(
                  parentCtx,
                  state,
                  CoachContextEntity(
                    kind: 'map',
                    title: ev.mapName,
                    subtitle: ev.modeName,
                    iconUrl: ev.mapImageUrl,
                    isCircular: true,
                    accentColor: ObsidianColors.tacticalTeal,
                    suggestionsFa: [
                      'بهترین تیم با براولرهای لول ۱۱ من برای ${ev.mapName} چیه؟',
                      'لین‌بندی و استراتژی بردن در ${ev.mapName} رو بگو',
                      'از چه براولرهایی روی ${ev.mapName} دوری کنم؟',
                    ],
                    suggestionsEn: [
                      'Best team from my P11 roster for ${ev.mapName}?',
                      'Lane strategy and win condition on ${ev.mapName}?',
                      'Which brawlers should I avoid on ${ev.mapName}?',
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
