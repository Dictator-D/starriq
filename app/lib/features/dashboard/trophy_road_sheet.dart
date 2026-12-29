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
import '../../data/models/starriq_models.dart';
import '../../data/repositories/progression_data.dart';

/// Scrollable Trophy Road sheet centered around the player's current trophy marker.
Future<void> showTrophyRoadSheet(
  BuildContext context,
  StarrAppState state,
  PlayerProfileModel player,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TrophyRoadSheet(appState: state, player: player),
  );
}

class _TrophyRoadSheet extends StatefulWidget {
  const _TrophyRoadSheet({required this.appState, required this.player});

  final StarrAppState appState;
  final PlayerProfileModel player;

  @override
  State<_TrophyRoadSheet> createState() => _TrophyRoadSheetState();
}

class _TrophyRoadSheetState extends State<_TrophyRoadSheet> {
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      final window = ProgressionData.getWindowForTrophies(widget.player.trophies).window;
      final idx = window.indexWhere((m) => m.trophies > widget.player.trophies);
      final target = ((idx > 0 ? idx - 1 : 0) * 72.0 - 90.0)
          .clamp(0.0, _scrollCtrl.position.maxScrollExtent);
      _scrollCtrl.animateTo(
        target,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  String _fmt(int n) => n.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final l10n = AppLocalizations.of(context);
    final isRtl = widget.appState.isRtl;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final surface = isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfaceElevated;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderElevated;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;

    final tr = ProgressionData.getWindowForTrophies(widget.player.trophies);

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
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
          Row(
            children: [
              SvgPicture.asset(AssetRegistry.trophySvg, width: 22, height: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.trophyRoadTitle,
                  style: ObsidianTypography.titleLarge(locale, color: primaryInk).copyWith(fontSize: 18),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: ObsidianColors.champagneGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: ObsidianColors.champagneGold.withValues(alpha: 0.4)),
                ),
                child: LtrText(
                  _fmt(widget.player.trophies),
                  style: ObsidianTypography.mono(fontSize: 12.5, color: ObsidianColors.champagneGold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              controller: _scrollCtrl,
              physics: const BouncingScrollPhysics(),
              itemCount: tr.window.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final m = tr.window[i];
                final reached = widget.player.trophies >= m.trophies;
                final isNext = m.trophies == tr.next.trophies;
                final label = isRtl ? m.rewardLabelFa : m.rewardLabelEn;

                return StarrPressable(
                  borderRadius: 14,
                  onTap: () {
                    final parentCtx = Navigator.of(context).context;
                    Navigator.pop(context);
                    showAskCoachSheet(
                      parentCtx,
                      widget.appState,
                      CoachContextEntity(
                        kind: 'trophy_road',
                        title: isRtl
                            ? 'جایزه ${StarrFormatters.formatInt(m.trophies, isFa: true)} کاپ'
                            : '${_fmt(m.trophies)} Trophies',
                        subtitle: label,
                        iconUrl: m.iconUrl,
                        accentColor: ObsidianColors.champagneGold,
                        suggestionsFa: [
                          'سریع‌ترین مسیر برای رسیدن به ${_fmt(m.trophies)} کاپ چیه؟',
                          'با کدوم براولرهای اکانتم زودتر به این جایزه می‌رسم؟',
                          'این جایزه ارزش پوش دادن سریع رو داره؟',
                        ],
                        suggestionsEn: [
                          'Fastest path to the ${_fmt(m.trophies)} milestone?',
                          'Which owned brawlers close this trophy gap fastest?',
                          'Is pushing hard for this reward worth it?',
                        ],
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isNext
                          ? ObsidianColors.champagneGold.withValues(alpha: 0.12)
                          : inset,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isNext
                            ? ObsidianColors.champagneGold.withValues(alpha: 0.55)
                            : reached
                                ? ObsidianColors.emeraldMint.withValues(alpha: 0.35)
                                : border,
                      ),
                    ),
                    child: Row(
                      children: [
                        StarrNetworkImage(url: m.iconUrl, width: 34, height: 34),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  LtrText(
                                    _fmt(m.trophies),
                                    style: ObsidianTypography.mono(
                                      fontSize: 13.5,
                                      color: isNext
                                          ? ObsidianColors.champagneGold
                                          : reached
                                              ? ObsidianColors.emeraldMint
                                              : primaryInk,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (reached)
                                    const Icon(Icons.check_circle_rounded, size: 14, color: ObsidianColors.emeraldMint)
                                  else if (isNext)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: ObsidianColors.champagneGold.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        l10n.trophyRoadNext,
                                        style: ObsidianTypography.microBadge(locale, color: ObsidianColors.champagneGold)
                                            .copyWith(fontSize: 9.5),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$label (${m.amountLabel})',
                                style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, size: 18, color: secondaryInk),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
