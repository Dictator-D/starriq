import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';
import '../dashboard/resources_sheet.dart';
import '../export_studio/export_studio_screen.dart';

/// Player-owned Profile & Settings screen (zero developer identity, balanced vertical density).
class SettingsAboutScreen extends StatefulWidget {
  const SettingsAboutScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<SettingsAboutScreen> createState() => _SettingsAboutScreenState();
}

class _SettingsAboutScreenState extends State<SettingsAboutScreen> {
  final GlobalKey _shareCardKey = GlobalKey();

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

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 126),
        children: [
          Text(l10n.profileTitle, style: ObsidianTypography.titleLarge(locale)),
          const SizedBox(height: 12),

          // Shareable Obsidian & Matte Gold Stat Card
          if (player != null)
            RepaintBoundary(
              key: _shareCardKey,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ObsidianColors.surfaceLevel1,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: ObsidianColors.matteGold.withValues(alpha: 0.45)),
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
                            border: Border.all(color: ObsidianColors.matteGold, width: 1.5),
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
                                style: ObsidianTypography.titleMedium(locale).copyWith(fontSize: 17),
                              ),
                              LtrText(
                                player.tag,
                                style: ObsidianTypography.mono(
                                  fontSize: 11.5,
                                  color: ObsidianColors.textSecondary,
                                ),
                              ),
                              if (player.club != null && player.club!.name.isNotEmpty)
                                LtrText(
                                  player.club!.name,
                                  style: ObsidianTypography.microBadge(
                                    locale,
                                    color: ObsidianColors.matteGold,
                                  ),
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
                            value: '${player.trophies}',
                            color: ObsidianColors.matteGold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ProfileStatBadge(
                            label: state.isRtl ? 'اوج' : 'Peak',
                            value: '${player.highestTrophies}',
                            color: ObsidianColors.matteCyan,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ProfileStatBadge(
                            label: 'P11',
                            value: '${player.power11Count}/${player.ownedBrawlersCount}',
                            color: ObsidianColors.matteGreen,
                          ),
                        ),
                      ],
                    ),
                    if (player.rankedCurrentTier.isNotEmpty || player.fameTier.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (player.rankedCurrentTier.isNotEmpty)
                            _MetaPill(
                              text: '${player.rankedCurrentTier} (${player.rankedCurrentElo})',
                              color: ObsidianColors.matteCyan,
                            ),
                          if (player.fameTier.isNotEmpty)
                            _MetaPill(
                              text: player.fameTier,
                              color: ObsidianColors.matteGold,
                            ),
                          if (player.prestigeCount > 0)
                            _MetaPill(
                              text: 'Prestige ${player.prestigeCount}',
                              color: ObsidianColors.matteGreen,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StarrPressable(
                  borderRadius: 12,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ExportStudioScreen(appState: state),
                    ),
                  ),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: ObsidianColors.surfaceLevel2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ObsidianColors.borderSubtle),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.ios_share_rounded, size: 17, color: ObsidianColors.matteGold),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            l10n.shareStatCard,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ObsidianTypography.microBadge(
                              locale,
                              color: ObsidianColors.textPrimary,
                            ),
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
                    color: ObsidianColors.surfaceLevel2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ObsidianColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      SvgPicture.asset('assets/icons/coin.svg', width: 16, height: 16),
                      const SizedBox(width: 6),
                      Text(
                        l10n.resourcesButton,
                        style: ObsidianTypography.microBadge(
                          locale,
                          color: ObsidianColors.textPrimary,
                        ),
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
                      color: ObsidianColors.matteGold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.bookmark_rounded, size: 20, color: ObsidianColors.matteGold),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.memoryTitle,
                          style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          state.memory.pushGoal.isNotEmpty
                              ? state.memory.pushGoal
                              : l10n.memorySubtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 18, color: ObsidianColors.textMuted),
                ],
              ),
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
                        color: ObsidianColors.surfaceLevel2,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: ObsidianColors.borderHighlight),
                      ),
                      child: LtrText(
                        state.isRtl ? 'FA / EN' : 'EN / FA',
                        style: ObsidianTypography.mono(
                          fontSize: 11,
                          color: ObsidianColors.matteGold,
                        ),
                      ),
                    ),
                  ),
                ),
                const Divider(color: ObsidianColors.borderSubtle, height: 1),
                _PrefRow(
                  icon: state.isLightMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  title: l10n.themeSetting,
                  trailing: Switch.adaptive(
                    value: state.isLightMode,
                    activeTrackColor: ObsidianColors.champagneGold,
                    onChanged: state.setLightMode,
                  ),
                ),
                const Divider(color: ObsidianColors.borderSubtle, height: 1),
                _PrefRow(
                  icon: Icons.record_voice_over_rounded,
                  title: l10n.aiToneSetting,
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      for (final t in [
                        ('bro', state.isRtl ? 'رفیقی' : 'Bro'),
                        ('balanced', state.isRtl ? 'متعادل' : 'Balanced'),
                        ('concise', state.isRtl ? 'کوتاه' : 'Short'),
                      ])
                        GestureDetector(
                          onTap: () => state.savePersonalMemory(state.memory.copyWith(aiTone: t.$1)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                            decoration: BoxDecoration(
                              color: state.memory.aiTone == t.$1
                                  ? ObsidianColors.champagneGold.withValues(alpha: 0.18)
                                  : ObsidianColors.surfaceInset,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: state.memory.aiTone == t.$1
                                    ? ObsidianColors.champagneGold
                                    : ObsidianColors.borderInset,
                              ),
                            ),
                            child: Text(
                              t.$2,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: state.memory.aiTone == t.$1
                                    ? ObsidianColors.champagneGold
                                    : ObsidianColors.textSecondary,
                              ).copyWith(fontSize: 10),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(color: ObsidianColors.borderSubtle, height: 1),
                _PrefRow(
                  icon: Icons.vibration_rounded,
                  title: l10n.hapticsSetting,
                  trailing: Switch.adaptive(
                    value: state.hapticsEnabled,
                    activeTrackColor: ObsidianColors.champagneGold,
                    onChanged: state.setHapticsEnabled,
                  ),
                ),
                const Divider(color: ObsidianColors.borderSubtle, height: 1),
                _PrefRow(
                  icon: Icons.swap_horiz_rounded,
                  title: l10n.switchTag,
                  onTap: state.disconnectToOnboarding,
                ),
                const Divider(color: ObsidianColors.borderSubtle, height: 1),
                _PrefRow(
                  icon: Icons.cleaning_services_rounded,
                  title: l10n.clearCache,
                  onTap: () async {
                    await state.clearAllCache();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: ObsidianColors.surfaceLevel2,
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
              style: ObsidianTypography.mono(
                fontSize: 11,
                color: ObsidianColors.textMuted,
              ),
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
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
      child: Column(
        children: [
          LtrText(value, style: ObsidianTypography.mono(fontSize: 13.5, color: color)),
          const SizedBox(height: 2),
          Text(label, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted)),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(7),
        ),
        child: LtrText(text, style: ObsidianTypography.mono(fontSize: 10.5, color: color)),
      );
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 19, color: ObsidianColors.textSecondary),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                title,
                style: ObsidianTypography.bodyMedium(locale, color: ObsidianColors.textPrimary),
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              const Icon(Icons.chevron_right_rounded, size: 18, color: ObsidianColors.textMuted),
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
    final inset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: Container(
        decoration: const BoxDecoration(
          color: ObsidianColors.surfaceElevated,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: ObsidianColors.borderElevated)),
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
                    color: ObsidianColors.borderElevated,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(l10n.memoryTitle, style: ObsidianTypography.titleMedium(locale)),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted)),
          TextField(
            controller: controller,
            maxLines: maxLines,
            style: ObsidianTypography.bodyMedium(locale),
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
