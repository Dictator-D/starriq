import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../assets/asset_registry.dart';
import '../motion/starr_motion.dart';
import '../state/app_state.dart';
import '../theme/obsidian_theme.dart';
import '../../data/models/starriq_models.dart';
import 'obsidian_primitives.dart';

/// Structured context payload attached to the interactive "Ask Coach" sheet.
class CoachContextEntity {
  const CoachContextEntity({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.suggestionsFa,
    required this.suggestionsEn,
    this.contextPrefixFa,
    this.contextPrefixEn,
    this.iconUrl,
    this.localAsset,
    this.iconData,
    this.accentColor = ObsidianColors.champagneGold,
    this.isCircular = false,
    this.brawler,
  });

  final String kind;
  final String title;
  final String subtitle;
  final List<String> suggestionsFa;
  final List<String> suggestionsEn;
  final String? contextPrefixFa;
  final String? contextPrefixEn;
  final String? iconUrl;
  final String? localAsset;
  final IconData? iconData;
  final Color accentColor;
  final bool isCircular;
  final BrawlerModel? brawler;
}

/// Opens the sleek interactive "Ask Coach" Bottom Sheet displaying the inspected
/// entity as a Marked Context Chip + 3–4 relevant prompt chips + custom question input.
/// Never auto-sends canned prompts straight to chat!
Future<void> showAskCoachSheet(
  BuildContext context,
  StarrAppState state,
  CoachContextEntity entity,
) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AskCoachBottomSheet(appState: state, entity: entity),
  );
}

class _AskCoachBottomSheet extends StatefulWidget {
  const _AskCoachBottomSheet({required this.appState, required this.entity});

  final StarrAppState appState;
  final CoachContextEntity entity;

  @override
  State<_AskCoachBottomSheet> createState() => _AskCoachBottomSheetState();
}

class _AskCoachBottomSheetState extends State<_AskCoachBottomSheet> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit(String rawQuestion) {
    final q = rawQuestion.trim();
    if (q.isEmpty) return;
    final state = widget.appState;
    final entity = widget.entity;
    final isRtl = state.isRtl;
    final prefix = isRtl ? entity.contextPrefixFa : entity.contextPrefixEn;
    final composed = (prefix != null && prefix.isNotEmpty)
        ? '$prefix\n$q'
        : (isRtl
            ? 'درباره «${entity.title}» (${entity.subtitle}): $q'
            : 'Regarding "${entity.title}" (${entity.subtitle}): $q');

    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    state.openAiCoachWithPrompt(
      prompt: composed,
      brawler: entity.brawler,
    );
  }

  Widget _buildLeadingVisual() {
    final e = widget.entity;
    if (e.localAsset != null && e.localAsset!.isNotEmpty) {
      if (e.localAsset!.endsWith('.svg')) {
        return SvgPicture.asset(e.localAsset!, width: 32, height: 32);
      }
      return Image.asset(e.localAsset!, width: 34, height: 34, fit: BoxFit.contain);
    }
    if (e.iconUrl != null && e.iconUrl!.isNotEmpty) {
      if (e.isCircular) {
        return ClipOval(
          child: StarrNetworkImage(
            url: e.iconUrl!,
            width: 34,
            height: 34,
            fit: BoxFit.cover,
          ),
        );
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: StarrNetworkImage(
          url: e.iconUrl!,
          width: 34,
          height: 34,
          fit: BoxFit.cover,
        ),
      );
    }
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: e.accentColor.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Icon(e.iconData ?? Icons.auto_awesome_rounded, size: 18, color: e.accentColor),
    );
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
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final entity = widget.entity;
    final suggestions = isRtl ? entity.suggestionsFa : entity.suggestionsEn;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: Container(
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
                    decoration: BoxDecoration(
                      color: border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    SvgPicture.asset(
                      AssetRegistry.coachSvg,
                      width: 20,
                      height: 20,
                      colorFilter: const ColorFilter.mode(
                        ObsidianColors.champagneGold,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isRtl ? 'از مربی StarrIQ بپرس' : 'Ask StarrIQ Coach',
                        style: ObsidianTypography.titleMedium(locale, color: primaryInk),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: secondaryInk, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Marked Context Chip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: entity.accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: entity.accentColor.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      _buildLeadingVisual(),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isRtl ? 'موضوع انتخاب‌شده' : 'Attached Context',
                              style: ObsidianTypography.microBadge(locale, color: entity.accentColor)
                                  .copyWith(fontSize: 9.5),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              entity.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                            ),
                            if (entity.subtitle.isNotEmpty)
                              Text(
                                entity.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ObsidianTypography.microBadge(locale, color: secondaryInk)
                                    .copyWith(fontSize: 10.5),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: entity.accentColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Icon(Icons.bookmark_added_rounded, size: 14, color: entity.accentColor),
                      ),
                    ],
                  ),
                ),

                if (suggestions.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    isRtl ? 'سوال‌های پیشنهادی' : 'Suggested Questions',
                    style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: suggestions.take(4).map((s) {
                      return StarrPressable(
                        borderRadius: 12,
                        onTap: () => _submit(s),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                          decoration: BoxDecoration(
                            color: inset,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: border),
                          ),
                          child: Text(
                            s,
                            style: ObsidianTypography.microBadge(locale, color: primaryInk)
                                .copyWith(fontSize: 11.5),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],

                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        decoration: BoxDecoration(
                          color: inset,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: border),
                        ),
                        child: TextField(
                          controller: _ctrl,
                          minLines: 1,
                          maxLines: 3,
                          textInputAction: TextInputAction.send,
                          onSubmitted: _submit,
                          style: ObsidianTypography.bodyMedium(locale, color: primaryInk),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: isRtl
                                ? 'سوال دلخواهت درباره این بخش...'
                                : 'Ask a custom question about this...',
                            hintStyle: ObsidianTypography.microBadge(locale, color: secondaryInk)
                                .copyWith(fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StarrPressable(
                      borderRadius: 14,
                      onTap: () => _submit(_ctrl.text),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: ObsidianColors.champagneGold,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.send_rounded,
                          color: ObsidianColors.inkOnGold,
                          size: 20,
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
