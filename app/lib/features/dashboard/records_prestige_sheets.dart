import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/ask_coach_sheet.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/cosmetics_store.dart';
import '../../data/repositories/progression_data.dart';

/// Independent Records Battle Card Progression Sheet (Levels 0–12 & Points).
/// NOTE: Official Supercell API does not expose Record Level/Points; values are
/// honestly user-synced alongside live Battle Card wins & max win streak.
Future<void> showRecordsSheet(
  BuildContext context,
  StarrAppState state,
  PlayerProfileModel player,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RecordsBottomSheet(appState: state, player: player),
  );
}

class _RecordsBottomSheet extends StatefulWidget {
  const _RecordsBottomSheet({required this.appState, required this.player});

  final StarrAppState appState;
  final PlayerProfileModel player;

  @override
  State<_RecordsBottomSheet> createState() => _RecordsBottomSheetState();
}

class _RecordsBottomSheetState extends State<_RecordsBottomSheet> {
  late int _selectedLevel;
  late TextEditingController _pointsCtrl;

  @override
  void initState() {
    super.initState();
    _selectedLevel = widget.appState.records.level;
    _pointsCtrl = TextEditingController(
      text: widget.appState.records.points > 0 ? '${widget.appState.records.points}' : '',
    );
  }

  @override
  void dispose() {
    _pointsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final pts = int.tryParse(_pointsCtrl.text.replaceAll(',', '').trim()) ?? 0;
    final resolvedLvl = pts > 0 ? ProgressionData.resolveRecordProgress(pts).level : _selectedLevel;
    await widget.appState.saveRecords(
      RecordsVaultModel(level: resolvedLvl, points: pts),
    );
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isRtl = widget.appState.isRtl;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final surface = isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfaceElevated;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderElevated;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final gold = isLight ? ObsidianColors.lightGold : ObsidianColors.champagneGold;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final p = widget.player;
    final progress = ProgressionData.resolveRecordProgress(
      int.tryParse(_pointsCtrl.text.replaceAll(',', '').trim()) ?? widget.appState.records.points,
    );
    final displayLevel = widget.appState.records.points > 0 ? progress.level : _selectedLevel;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: border)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(99)),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    StarrNetworkImage(url: AssetRegistry.recordBadge(displayLevel), width: 42, height: 42),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRtl ? 'رکوردها و بتل‌کارت' : 'Records & Battle Card',
                            style: ObsidianTypography.titleMedium(locale, color: primaryInk),
                          ),
                          Text(
                            isRtl
                                ? 'سیستم مستقل از پرستیژ • سطوح ۰ تا ۱۲'
                                : 'Separate from Prestige • Levels 0–12',
                            style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: secondaryInk),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _MiniRecordStat(
                      label: isRtl ? 'برد ۳v۳' : '3v3 Wins',
                      value: StarrFormatters.formatInt(p.threeVsThreeVictories, isFa: isRtl),
                      color: ObsidianColors.tacticalTeal,
                    ),
                    const SizedBox(width: 8),
                    _MiniRecordStat(
                      label: isRtl ? 'سولو + دوئو' : 'Showdown',
                      value: StarrFormatters.formatInt(p.soloVictories + p.duoVictories, isFa: isRtl),
                      color: ObsidianColors.royalSapphireSoft,
                    ),
                    const SizedBox(width: 8),
                    _MiniRecordStat(
                      label: isRtl ? 'بیشترین استریک' : 'Max Streak',
                      value: StarrFormatters.formatInt(p.maxWinStreak, isFa: isRtl),
                      color: gold,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: inset,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isRtl
                            ? 'سرور رسمی سطح رکورد را ارسال نمی‌کند؛ می‌توانید مقدار واقعی خود را ثبت کنید:'
                            : 'The official server omits Record Level/Points. Log your real in-game value:',
                        style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: List.generate(13, (lvl) {
                          final selected = _selectedLevel == lvl;
                          return StarrPressable(
                            borderRadius: 10,
                            onTap: () => setState(() => _selectedLevel = lvl),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                              decoration: BoxDecoration(
                                color: selected ? gold.withValues(alpha: 0.18) : surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: selected ? gold : border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  StarrNetworkImage(url: AssetRegistry.recordBadge(lvl), width: 18, height: 18),
                                  const SizedBox(width: 4),
                                  Text(
                                    isRtl
                                        ? StarrFormatters.toLocalizedDigits('$lvl', isFa: true)
                                        : 'L$lvl',
                                    style: ObsidianTypography.microBadge(
                                      locale,
                                      color: selected ? gold : primaryInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _pointsCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: ObsidianTypography.mono(fontSize: 13.5, color: primaryInk),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: surface,
                          isDense: true,
                          labelText: isRtl ? 'امتیاز رکورد (اختیاری)' : 'Record Points (optional)',
                          labelStyle: ObsidianTypography.microBadge(locale, color: secondaryInk),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: border),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryGradientButton(
                        label: isRtl ? 'ذخیره رکورد' : 'Save Records',
                        backgroundColor: gold,
                        onTap: _save,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StarrPressable(
                        borderRadius: 14,
                        onTap: () {
                          Navigator.pop(context);
                          showAskCoachSheet(
                            context,
                            widget.appState,
                            CoachContextEntity(
                              kind: 'records',
                              title: isRtl
                                  ? 'رکوردها • سطح ${StarrFormatters.toLocalizedDigits('$displayLevel', isFa: true)}'
                                  : 'Records • Level $displayLevel',
                              subtitle: isRtl
                                  ? '${StarrFormatters.formatInt(p.threeVsThreeVictories, isFa: true)} برد ۳v۳'
                                  : '${StarrFormatters.formatInt(p.threeVsThreeVictories)} 3v3 wins',
                              iconUrl: AssetRegistry.recordBadge(displayLevel),
                              accentColor: ObsidianColors.royalSapphireSoft,
                              suggestionsFa: const [
                                'چطور سریع‌تر امتیاز رکورد جمع کنم؟',
                                'تفاوت رکوردها با پرستیژ چیه؟',
                                'روی کدوم براولرها برد سریع‌تر می‌گیرم؟',
                              ],
                              suggestionsEn: const [
                                'How can I grind Record points faster?',
                                'How do Records differ from Prestige?',
                                'Which brawlers give fastest wins?',
                              ],
                            ),
                          );
                        },
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: inset,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: ObsidianColors.tacticalTeal.withValues(alpha: 0.45)),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            isRtl ? 'تحلیل با مربی' : 'Ask Coach',
                            style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.tacticalTeal),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Independent Prestige Breakdown Sheet (P1: 1,000T | P2: 2,000T | P3+: 3,000T+).
/// Uses real 2026 Prestige assets (`prestiges/regular/{4,5,6}` & `tiered/{4..13}`).
Future<void> showPrestigeSheet(
  BuildContext context,
  StarrAppState state,
  PlayerProfileModel player,
) {
  final summary = ProgressionData.computePrestigeSummary(player);
  final prestiged = player.brawlers
      .where((b) => b.prestigeLevel > 0 || b.trophies >= 1000)
      .toList()
    ..sort((a, b) => b.trophies.compareTo(a.trophies));
  final closest = player.brawlers
      .where((b) => b.trophies < 1000 && b.prestigeLevel == 0)
      .toList()
    ..sort((a, b) => b.trophies.compareTo(a.trophies));

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final locale = Localizations.localeOf(ctx);
      final isRtl = state.isRtl;
      final isLight = Theme.of(ctx).brightness == Brightness.light;
      final surface = isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfaceElevated;
      final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
      final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderElevated;
      final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
      final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
      final gold = isLight ? ObsidianColors.lightGold : ObsidianColors.champagneGold;

      return Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.86),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: border)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(99)),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    StarrNetworkImage(url: AssetRegistry.prestigeTierBadge(3), width: 40, height: 40),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRtl ? 'پرستیژ براولرها (۱,۰۰۰+ کاپ)' : 'Brawler Prestige (1,000+)',
                            style: ObsidianTypography.titleMedium(locale, color: primaryInk),
                          ),
                          Text(
                            isRtl
                                ? 'مجموع پرستیژ: ${StarrFormatters.toLocalizedDigits('${summary.totalPrestigeCount}', isFa: true)}'
                                : 'Total Prestige: ${summary.totalPrestigeCount}',
                            style: ObsidianTypography.microBadge(locale, color: gold),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: secondaryInk),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _PrestigeTierCard(tier: 1, count: summary.tier1Count, range: '1,000+'),
                    const SizedBox(width: 8),
                    _PrestigeTierCard(tier: 2, count: summary.tier2Count, range: '2,000+'),
                    const SizedBox(width: 8),
                    _PrestigeTierCard(tier: 3, count: summary.tier3PlusCount, range: '3,000+'),
                  ],
                ),
                if (prestiged.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    isRtl ? 'براولرهای دارای پرستیژ' : 'Prestiged Brawlers',
                    style: ObsidianTypography.labelSmall(locale, color: secondaryInk),
                  ),
                  const SizedBox(height: 8),
                  ...prestiged.take(8).map((b) {
                    final lvl = b.prestigeLevel > (b.trophies ~/ 1000)
                        ? b.prestigeLevel
                        : (b.trophies ~/ 1000);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: inset,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: StarrNetworkImage(url: b.portraitUrl, width: 38, height: 38, fit: BoxFit.cover),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  LtrText(b.name, style: ObsidianTypography.labelSmall(locale, color: primaryInk)),
                                  Text(
                                    '${StarrFormatters.formatPowerLabel(b.power, isFa: isRtl)} • ${StarrFormatters.formatInt(b.trophies, isFa: isRtl)}',
                                    style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                                  ),
                                ],
                              ),
                            ),
                            StarrNetworkImage(url: AssetRegistry.prestigeExactBadge(lvl), width: 30, height: 30),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
                if (closest.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    isRtl ? 'نزدیک‌ترین‌ها به پرستیژ ۱' : 'Closest to Prestige 1',
                    style: ObsidianTypography.labelSmall(locale, color: secondaryInk),
                  ),
                  const SizedBox(height: 8),
                  ...closest.take(4).map((b) {
                    final gap = 1000 - b.trophies;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: inset,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: StarrNetworkImage(url: b.portraitUrl, width: 34, height: 34, fit: BoxFit.cover),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: LtrText(b.name, style: ObsidianTypography.labelSmall(locale, color: primaryInk)),
                            ),
                            Text(
                              isRtl
                                  ? '${StarrFormatters.toLocalizedDigits('$gap', isFa: true)} تا ۱,۰۰۰'
                                  : '$gap to 1,000',
                              style: ObsidianTypography.microBadge(locale, color: gold),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 14),
                PrimaryGradientButton(
                  label: isRtl ? 'برنامه‌ریزی پرستیژ بعدی با مربی' : 'Plan Next Prestige with Coach',
                  backgroundColor: gold,
                  onTap: () {
                    Navigator.pop(ctx);
                    showAskCoachSheet(
                      context,
                      state,
                      CoachContextEntity(
                        kind: 'prestige',
                        title: isRtl ? 'پرستیژ براولرها' : 'Prestige Progression',
                        subtitle: isRtl
                            ? 'مجموع: ${StarrFormatters.toLocalizedDigits('${summary.totalPrestigeCount}', isFa: true)} پرستیژ'
                            : 'Total: ${summary.totalPrestigeCount} Prestige',
                        iconUrl: AssetRegistry.prestigeTierBadge(3),
                        accentColor: gold,
                        suggestionsFa: const [
                          'کدوم براولر سریع‌تر به پرستیژ ۱ می‌رسه؟',
                          'برای گرفتن پرستیژ ۲ چه برنامه‌ای بچینم؟',
                          'چطور تیلت نشم وقتی نزدیک ۱,۰۰۰ کاپم؟',
                        ],
                        suggestionsEn: const [
                          'Which brawler hits Prestige 1 fastest?',
                          'Build a plan for my next Prestige 2.',
                          'How do I avoid tilting near 1,000?',
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _MiniRecordStat extends StatelessWidget {
  const _MiniRecordStat({required this.label, required this.value, required this.color});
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
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset),
        ),
        child: Column(
          children: [
            Text(value, style: ObsidianTypography.mono(fontSize: 13, color: color)),
            const SizedBox(height: 2),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

class _PrestigeTierCard extends StatelessWidget {
  const _PrestigeTierCard({required this.tier, required this.count, required this.range});
  final int tier;
  final int count;
  final String range;

  @override
  Widget build(BuildContext context) {
    final color = tier >= 3
        ? ObsidianColors.champagneGold
        : tier == 2
            ? ObsidianColors.imperialCrimson
            : ObsidianColors.royalSapphireSoft;
    final label = tier >= 3 ? 'P3+' : 'P$tier';
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.38)),
        ),
        child: Column(
          children: [
            StarrNetworkImage(url: AssetRegistry.prestigeTierBadge(tier), width: 28, height: 28),
            const SizedBox(height: 4),
            LtrText('$label: $count', style: ObsidianTypography.mono(fontSize: 11.5, color: color)),
            LtrText(range, style: ObsidianTypography.mono(fontSize: 9, color: ObsidianColors.textMuted)),
          ],
        ),
      ),
    );
  }
}
