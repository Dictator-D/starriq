import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/ask_coach_sheet.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../core/widgets/visual_guides.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/progression_data.dart';
import '../dashboard/fame_timeline_sheet.dart';
import '../dashboard/records_prestige_sheets.dart';
import '../dashboard/resources_sheet.dart';
import '../export_studio/export_studio_screen.dart';

/// Player-owned Profile & Settings screen (v1.4.0):
/// Zero developer identity, full Dark/Light Porcelain adaptation,
/// authentic 2026 Fame/Ranked/Records/Prestige badges (split!),
/// responsive AI tone picker, Smart Alerts toggle, and custom SVG visual guides.
class SettingsAboutScreen extends StatefulWidget {
  const SettingsAboutScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<SettingsAboutScreen> createState() => _SettingsAboutScreenState();
}

class _SettingsAboutScreenState extends State<SettingsAboutScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPendingSheet());
  }

  @override
  void didUpdateWidget(covariant SettingsAboutScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPendingSheet());
  }

  void _checkPendingSheet() {
    if (!mounted) return;
    final pending = widget.appState.consumePendingProfileSheet();
    if (pending == 'memory') {
      _openMemoryEditor();
    }
  }

  void _openMemoryEditor() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MemoryEditorSheet(appState: widget.appState),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;
    final player = state.player;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final surface1 = isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfacePrimary;
    final surface2 = isLight ? ObsidianColors.lightSurfaceElevated : ObsidianColors.surfaceElevated;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final gold = isLight ? ObsidianColors.lightGold : ObsidianColors.champagneGold;
    final teal = isLight ? ObsidianColors.lightTeal : ObsidianColors.tacticalTeal;
    final green = isLight ? ObsidianColors.lightEmerald : ObsidianColors.emeraldMint;
    final sapphire = isLight ? ObsidianColors.lightSapphire : ObsidianColors.royalSapphireSoft;

    final prestige = player != null ? ProgressionData.computePrestigeSummary(player) : null;
    final topPrestigeTier = prestige == null
        ? 1
        : prestige.tier3PlusCount > 0
            ? 3
            : prestige.tier2Count > 0
                ? 2
                : 1;
    final rankedId = player == null
        ? null
        : (player.rankedCurrentRankId ??
            AssetRegistry.inferRankedRankId(player.rankedCurrentTier));

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 126),
        children: [
          Text(l10n.profileTitle, style: ObsidianTypography.titleLarge(locale, color: primaryInk)),
          const SizedBox(height: 12),

          if (player != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: surface1,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: gold.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: gold, width: 1.5),
                        ),
                        child: ClipOval(
                          child: StarrNetworkImage(
                            url: player.iconUrl,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LtrText(
                              player.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.titleMedium(locale, color: primaryInk)
                                  .copyWith(fontSize: 17),
                            ),
                            LtrText(
                              player.tag,
                              style: ObsidianTypography.mono(fontSize: 11.5, color: secondaryInk),
                            ),
                            if (player.club != null && player.club!.name.isNotEmpty)
                              LtrText(
                                player.club!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ObsidianTypography.microBadge(locale, color: gold),
                              ),
                          ],
                        ),
                      ),
                      SvgPicture.asset('assets/icons/starriq_logo.svg', width: 26, height: 26),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _ProfileStatBadge(
                          label: state.isRtl ? 'کاپ فعلی' : 'Trophies',
                          value: StarrFormatters.formatInt(player.trophies, isFa: state.isRtl),
                          color: gold,
                          isRtlAware: state.isRtl,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ProfileStatBadge(
                          label: state.isRtl ? 'اوج' : 'Peak',
                          value: StarrFormatters.formatInt(player.highestTrophies, isFa: state.isRtl),
                          color: teal,
                          isRtlAware: state.isRtl,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ProfileStatBadge(
                          label: StarrFormatters.formatPowerLabel(11, isFa: state.isRtl),
                          value: StarrFormatters.toLocalizedDigits(
                            '${player.power11Count}/${player.ownedBrawlersCount}',
                            isFa: state.isRtl,
                          ),
                          color: green,
                          isRtlAware: state.isRtl,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Separate official 2026 badges: Ranked | Fame | Records | Prestige
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (player.rankedCurrentTier.isNotEmpty)
                        _OfficialBadgePill(
                          leading: StarrNetworkImage(
                            url: AssetRegistry.rankedTieredEmblem(rankedId, player.rankedCurrentTier),
                            width: 18,
                            height: 18,
                          ),
                          label: '${player.rankedCurrentTier} (${player.rankedCurrentElo})',
                          color: teal,
                          onTap: () => showAskCoachSheet(
                            context,
                            state,
                            CoachContextEntity(
                              kind: 'ranked',
                              title: player.rankedCurrentTier,
                              subtitle: '${player.rankedCurrentElo} ELO',
                              iconUrl: AssetRegistry.rankedTieredEmblem(rankedId, player.rankedCurrentTier),
                              accentColor: teal,
                              suggestionsFa: [
                                'برای صعود در رنکد چه ترکیبی از لول ۱۱ها بسازم؟',
                                'نقطه ضعف درفت من برای رسیدن به رنک بالاتر چیه؟',
                                'کدوم مپ‌های رنکد به نفع اکانتم هست؟',
                              ],
                              suggestionsEn: [
                                'Best Level 11 Ranked pool to climb higher?',
                                'What draft gap holds me back in Ranked?',
                                'Which Ranked maps favor my roster?',
                              ],
                            ),
                          ),
                        ),
                      if (player.fameTier.isNotEmpty)
                        _OfficialBadgePill(
                          leading: AssetRegistry.fameEmblemWidget(player.fameTier, size: 18),
                          label: player.fameTier,
                          color: gold,
                          onTap: () => showFameTimelineSheet(context, state, player),
                        ),
                      _OfficialBadgePill(
                        leading: StarrNetworkImage(
                          url: AssetRegistry.recordBadge(state.records.level),
                          width: 18,
                          height: 18,
                        ),
                        label: state.isRtl
                            ? 'رکوردها: سطح ${StarrFormatters.toLocalizedDigits('${state.records.level}', isFa: true)}'
                            : 'Records Lv.${state.records.level}',
                        color: sapphire,
                        isRtlAware: state.isRtl,
                        onTap: () => showRecordsSheet(context, state, player),
                      ),
                      _OfficialBadgePill(
                        leading: StarrNetworkImage(
                          url: AssetRegistry.prestigeTierBadge(topPrestigeTier),
                          width: 18,
                          height: 18,
                        ),
                        label: state.isRtl
                            ? 'پرستیژ: ${StarrFormatters.toLocalizedDigits('${prestige?.totalPrestigeCount ?? player.prestigeCount}', isFa: true)}'
                            : 'Prestige ${prestige?.totalPrestigeCount ?? player.prestigeCount}',
                        color: green,
                        isRtlAware: state.isRtl,
                        onTap: () => showPrestigeSheet(context, state, player),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StarrPressable(
                  borderRadius: 12,
                  onTap: () => Navigator.of(context).push(
                    PageRouteBuilder<void>(
                      transitionDuration: const Duration(milliseconds: 240),
                      pageBuilder: (_, _, _) => ExportStudioScreen(appState: state),
                      transitionsBuilder: (_, anim, _, child) => FadeTransition(
                        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.04),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: surface2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.ios_share_rounded, size: 17, color: gold),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            l10n.shareStatCard,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ObsidianTypography.microBadge(locale, color: primaryInk),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StarrPressable(
                borderRadius: 12,
                onTap: () => showResourcesManagerSheet(context, state),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: surface2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      SvgPicture.asset('assets/icons/coin.svg', width: 16, height: 16),
                      const SizedBox(width: 6),
                      Text(
                        l10n.resourcesButton,
                        style: ObsidianTypography.microBadge(locale, color: primaryInk),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Personal Memory Card
          StarrPressable(
            borderRadius: 16,
            onTap: _openMemoryEditor,
            child: GlassCard(
              borderRadius: 16,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: gold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(Icons.bookmark_rounded, size: 20, color: gold),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.memoryTitle,
                          style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          state.memory.pushGoal.isNotEmpty
                              ? state.memory.pushGoal
                              : l10n.memorySubtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: secondaryInk),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Visual Guides Section (Player Tag & Xiaomi/Poco Battery Reliability)
          GlassCard(
            borderRadius: 16,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
                  child: Text(
                    state.isRtl ? 'راهنماهای تصویری' : 'Visual Guides',
                    style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                  ),
                ),
                InkWell(
                  onTap: () => showPlayerTagGuideSheet(context, isRtl: state.isRtl),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                    child: Row(
                      children: [
                        guideIconBadge(size: 20),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            state.isRtl
                                ? 'راهنمای پیدا کردن پلیر آیدی'
                                : 'Where to Find Player Tag',
                            style: ObsidianTypography.bodyMedium(locale, color: primaryInk),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, size: 18, color: secondaryInk),
                      ],
                    ),
                  ),
                ),
                Divider(color: border, height: 1),
                InkWell(
                  onTap: () => showXiaomiBatteryGuideSheet(context, isRtl: state.isRtl),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                    child: Row(
                      children: [
                        guideIconBadge(isBattery: true, size: 20),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.isRtl
                                    ? 'راهنمای باتری و اعلان Xiaomi / Poco'
                                    : 'Xiaomi / Poco Battery & Alerts',
                                style: ObsidianTypography.bodyMedium(locale, color: primaryInk),
                              ),
                              if (state.isXiaomiDevice)
                                Text(
                                  state.isRtl
                                      ? 'پیشنهادی برای دستگاه شما'
                                      : 'Recommended for your device',
                                  style: ObsidianTypography.microBadge(locale, color: teal)
                                      .copyWith(fontSize: 10),
                                ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, size: 18, color: secondaryInk),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Preferences group
          GlassCard(
            borderRadius: 16,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            child: Column(
              children: [
                _PrefRow(
                  icon: Icons.language_rounded,
                  title: l10n.languageSetting,
                  trailing: StarrPressable(
                    borderRadius: 9,
                    onTap: state.toggleLocale,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: surface2,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: border),
                      ),
                      child: LtrText(
                        state.isRtl ? 'FA / EN' : 'EN / FA',
                        style: ObsidianTypography.mono(fontSize: 11, color: gold),
                      ),
                    ),
                  ),
                ),
                Divider(color: border, height: 1),
                _PrefRow(
                  icon: state.isLightMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  title: l10n.themeSetting,
                  trailing: Switch.adaptive(
                    value: state.isLightMode,
                    activeTrackColor: gold,
                    onChanged: state.setLightMode,
                  ),
                ),
                Divider(color: border, height: 1),
                _PrefRow(
                  icon: Icons.notifications_active_outlined,
                  title: state.isRtl ? 'اعلان‌های هوشمند اخبار و رویدادها' : 'Smart News & Event Alerts',
                  trailing: Switch.adaptive(
                    value: state.notificationsEnabled,
                    activeTrackColor: teal,
                    onChanged: state.setNotificationsEnabled,
                  ),
                ),
                Divider(color: border, height: 1),
                // Responsive AI Tone selector (never cramps or overflows on narrow screens)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.record_voice_over_rounded, size: 19, color: secondaryInk),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              l10n.aiToneSetting,
                              style: ObsidianTypography.bodyMedium(locale, color: primaryInk),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          for (final (idx, t) in [
                            ('bro', state.isRtl ? 'رفیقی' : 'Bro'),
                            ('balanced', state.isRtl ? 'متعادل' : 'Balanced'),
                            ('concise', state.isRtl ? 'کوتاه' : 'Short'),
                          ].indexed)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsetsDirectional.only(end: idx == 2 ? 0 : 6),
                                child: StarrPressable(
                                  borderRadius: 9,
                                  onTap: () => state.savePersonalMemory(
                                    state.memory.copyWith(aiTone: t.$1),
                                  ),
                                  child: Container(
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: state.memory.aiTone == t.$1
                                          ? gold.withValues(alpha: 0.16)
                                          : inset,
                                      borderRadius: BorderRadius.circular(9),
                                      border: Border.all(
                                        color: state.memory.aiTone == t.$1 ? gold : border,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      t.$2,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ObsidianTypography.microBadge(
                                        locale,
                                        color: state.memory.aiTone == t.$1 ? gold : secondaryInk,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(color: border, height: 1),
                _PrefRow(
                  icon: Icons.vibration_rounded,
                  title: l10n.hapticsSetting,
                  trailing: Switch.adaptive(
                    value: state.hapticsEnabled,
                    activeTrackColor: gold,
                    onChanged: state.setHapticsEnabled,
                  ),
                ),
                Divider(color: border, height: 1),
                _PrefRow(
                  icon: Icons.swap_horiz_rounded,
                  title: l10n.switchTag,
                  onTap: state.disconnectToOnboarding,
                ),
                Divider(color: border, height: 1),
                _PrefRow(
                  icon: Icons.cleaning_services_rounded,
                  title: l10n.clearCache,
                  onTap: () async {
                    await state.clearAllCache();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: ObsidianColors.surfaceElevated,
                          content: Text(
                            l10n.cacheCleared,
                            style: const TextStyle(color: ObsidianColors.textPrimary),
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Center(
            child: LtrText(
              'StarrIQ  •  ${l10n.versionLabel}',
              style: ObsidianTypography.mono(fontSize: 11, color: secondaryInk),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStatBadge extends StatelessWidget {
  const _ProfileStatBadge({
    required this.label,
    required this.value,
    required this.color,
    this.isRtlAware = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool isRtlAware;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: isLight ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle,
        ),
      ),
      child: Column(
        children: [
          isRtlAware
              ? Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ObsidianTypography.mono(fontSize: 13.5, color: color),
                )
              : LtrText(value, style: ObsidianTypography.mono(fontSize: 13.5, color: color)),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ObsidianTypography.microBadge(
              locale,
              color: isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _OfficialBadgePill extends StatelessWidget {
  const _OfficialBadgePill({
    required this.leading,
    required this.label,
    required this.color,
    required this.onTap,
    this.isRtlAware = false,
  });

  final Widget leading;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool isRtlAware;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return StarrPressable(
      borderRadius: 10,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            leading,
            const SizedBox(width: 6),
            isRtlAware
                ? Text(
                    label,
                    style: ObsidianTypography.microBadge(locale, color: color).copyWith(fontSize: 10.5),
                  )
                : LtrText(label, style: ObsidianTypography.mono(fontSize: 10.2, color: color)),
          ],
        ),
      ),
    );
  }
}

class _PrefRow extends StatelessWidget {
  const _PrefRow({
    required this.icon,
    required this.title,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 19, color: secondaryInk),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                title,
                style: ObsidianTypography.bodyMedium(locale, color: primaryInk),
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              Icon(Icons.chevron_right_rounded, size: 18, color: secondaryInk),
          ],
        ),
      ),
    );
  }
}

class _MemoryEditorSheet extends StatefulWidget {
  const _MemoryEditorSheet({required this.appState});
  final StarrAppState appState;

  @override
  State<_MemoryEditorSheet> createState() => _MemoryEditorSheetState();
}

class _MemoryEditorSheetState extends State<_MemoryEditorSheet> {
  late final TextEditingController _goalCtrl;
  late final TextEditingController _modesCtrl;
  late final TextEditingController _favsCtrl;
  late final TextEditingController _dislikedCtrl;
  late final TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    final m = widget.appState.memory;
    _goalCtrl = TextEditingController(text: m.pushGoal);
    _modesCtrl = TextEditingController(text: m.preferredModes.join(', '));
    _favsCtrl = TextEditingController(text: m.favoriteBrawlers.join(', '));
    _dislikedCtrl = TextEditingController(text: m.dislikedBrawlers.join(', '));
    _notesCtrl = TextEditingController(text: m.notes);
  }

  @override
  void dispose() {
    _goalCtrl.dispose();
    _modesCtrl.dispose();
    _favsCtrl.dispose();
    _dislikedCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    List<String> split(TextEditingController c) =>
        c.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    await widget.appState.savePersonalMemory(
      PersonalMemoryModel(
        pushGoal: _goalCtrl.text.trim(),
        preferredModes: split(_modesCtrl),
        favoriteBrawlers: split(_favsCtrl),
        dislikedBrawlers: split(_dislikedCtrl),
        notes: _notesCtrl.text.trim(),
        aiTone: widget.appState.memory.aiTone,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final surface = isLight ? ObsidianColors.lightSurfaceElevated : ObsidianColors.surfaceElevated;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderElevated;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final inset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: border)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(l10n.memoryTitle, style: ObsidianTypography.titleMedium(locale, color: primaryInk)),
              const SizedBox(height: 10),
              _MemField(label: l10n.memoryGoalLabel, controller: _goalCtrl),
              const SizedBox(height: 8),
              _MemField(label: l10n.memoryModesLabel, controller: _modesCtrl),
              const SizedBox(height: 8),
              _MemField(label: l10n.memoryBrawlersLabel, controller: _favsCtrl),
              const SizedBox(height: 8),
              _MemField(label: l10n.memoryDislikedLabel, controller: _dislikedCtrl),
              const SizedBox(height: 8),
              _MemField(label: l10n.memoryNotesLabel, controller: _notesCtrl, maxLines: 3),
              const SizedBox(height: 14),
              PrimaryGradientButton(
                label: l10n.memorySave,
                backgroundColor: ObsidianColors.champagneGold,
                onTap: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemField extends StatelessWidget {
  const _MemField({
    required this.label,
    required this.controller,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLight ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ObsidianTypography.microBadge(locale, color: secondaryInk)),
          TextField(
            controller: controller,
            maxLines: maxLines,
            style: ObsidianTypography.bodyMedium(locale, color: primaryInk),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.only(top: 5, bottom: 2),
            ),
          ),
        ],
      ),
    );
  }
}
