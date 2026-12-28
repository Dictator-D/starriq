import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';

class SettingsAboutScreen extends StatelessWidget {
  const SettingsAboutScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = appState;

    const stackChips = [
      'Flutter',
      'Kotlin',
      'Rust',
      'TypeScript',
      'Python 3.13',
    ];

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.settingsTitle,
              style: ObsidianTypography.titleLarge(locale),
            ),
            const SizedBox(height: 14),

            // Compact Preferences Card
            GlassCard(
              borderRadius: ObsidianRadii.card,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.preferencesGroup,
                    style: ObsidianTypography.microBadge(
                      locale,
                      color: ObsidianColors.matteGold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.languageLabel,
                    style: ObsidianTypography.labelSmall(
                      locale,
                      color: ObsidianColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(
                        child: _LangOption(
                          label: l10n.persianLabel,
                          active: state.isRtl,
                          onTap: () => state.setLocale(const Locale('fa')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _LangOption(
                          label: l10n.englishLabel,
                          active: !state.isRtl,
                          onTap: () => state.setLocale(const Locale('en')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.hapticsAndRefreshLabel,
                              style: ObsidianTypography.labelSmall(
                                locale,
                                color: ObsidianColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.hapticsAndRefreshSub,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: state.hapticsEnabled,
                        activeThumbColor: ObsidianColors.matteGold,
                        onChanged: (v) => state.setHapticsEnabled(v),
                      ),
                    ],
                  ),
                  const Divider(height: 20, color: ObsidianColors.borderSubtle),
                  Row(
                    children: [
                      Expanded(
                        child: StarrPressable(
                          borderRadius: 10,
                          onTap: () => state.disconnectToOnboarding(),
                          child: Container(
                            height: 38,
                            decoration: BoxDecoration(
                              color: ObsidianColors.surfaceLevel2,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: ObsidianColors.borderSubtle),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              l10n.switchTagAction,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.textPrimary,
                              ).copyWith(fontSize: 11.5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: StarrPressable(
                          borderRadius: 10,
                          onTap: () async {
                            await state.clearAllCache();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(l10n.cacheClearedToast),
                                  backgroundColor: ObsidianColors.surfaceLevel2,
                                ),
                              );
                            }
                          },
                          child: Container(
                            height: 38,
                            decoration: BoxDecoration(
                              color: ObsidianColors.softRed.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: ObsidianColors.softRed.withValues(alpha: 0.35),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              l10n.clearCacheAction,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.softRed,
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

            const SizedBox(height: 14),

            // Refined Developer Card (matte, clean BiDi name, v1.1.0 badge, compact minimal chips)
            GlassCard(
              borderRadius: ObsidianRadii.majorCard,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: ObsidianColors.matteGold,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: LtrText(
                          'HH',
                          style: ObsidianTypography.mono(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: ObsidianColors.canvasPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Clean BiDi-safe name so "Hossein Hamidi" never wraps awkwardly
                            Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  l10n.developerName,
                                  style: ObsidianTypography.titleMedium(locale)
                                      .copyWith(fontSize: 15.5),
                                ),
                                if (state.isRtl)
                                  LtrText(
                                    '(Hossein Hamidi)',
                                    style: ObsidianTypography.microBadge(
                                      locale,
                                      color: ObsidianColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            LtrText(
                              l10n.developerRole,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.matteGold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: ObsidianColors.surfaceLevel2,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: ObsidianColors.borderSubtle),
                        ),
                        child: LtrText(
                          'v1.1.0',
                          style: ObsidianTypography.mono(
                            fontSize: 11,
                            color: ObsidianColors.matteGold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.developerBio,
                    style: ObsidianTypography.bodyMedium(
                      locale,
                      color: ObsidianColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Compact minimal tech chips instead of 5 oversized cards
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: stackChips
                        .map(
                          (chip) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: ObsidianColors.surfaceLevel2,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: ObsidianColors.borderSubtle),
                            ),
                            child: LtrText(
                              chip,
                              style: ObsidianTypography.mono(
                                fontSize: 10.5,
                                color: ObsidianColors.textSecondary,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  PrimaryGradientButton(
                    height: 42,
                    label: l10n.viewGithubButton,
                    icon: Icons.open_in_new_rounded,
                    backgroundColor: ObsidianColors.matteGold,
                    onTap: () => launchUrl(
                      Uri.parse('https://github.com/Dictator-D/starriq'),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LangOption extends StatelessWidget {
  const _LangOption({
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
    return StarrPressable(
      borderRadius: 10,
      onTap: onTap,
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: active
              ? ObsidianColors.matteGold.withValues(alpha: 0.14)
              : ObsidianColors.surfaceLevel2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? ObsidianColors.matteGold : ObsidianColors.borderSubtle,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: ObsidianTypography.microBadge(
            locale,
            color: active ? ObsidianColors.matteGold : ObsidianColors.textSecondary,
          ).copyWith(fontSize: 11.5),
        ),
      ),
    );
  }
}
