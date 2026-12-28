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

    const stackItems = [
      (
        'Flutter / Dart',
        'UI/UX, Obsidian Solar & 120fps Motion',
        ObsidianColors.starrCyan,
        Icons.flutter_dash_rounded,
      ),
      (
        'Kotlin',
        'Native Haptics, 120Hz & Image Pipeline',
        ObsidianColors.hyperPurple,
        Icons.android_rounded,
      ),
      (
        'Rust',
        'Zero-Panic Analytics & Math Engine',
        ObsidianColors.solarGold,
        Icons.memory_rounded,
      ),
      (
        'TypeScript',
        'Cloudflare Edge & Gemini 3.1 Flash-Lite',
        ObsidianColors.gemGreen,
        Icons.cloud_done_rounded,
      ),
    ];

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 114),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.settingsTitle,
              style: ObsidianTypography.titleLarge(locale),
            ),
            const SizedBox(height: 16),

            // Preferences Group (radius 20)
            GlassCard(
              borderRadius: 20,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.preferencesGroup,
                    style: ObsidianTypography.labelSmall(
                      locale,
                      color: ObsidianColors.starrCyan,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.languageLabel,
                    style: ObsidianTypography.bodyMedium(locale).copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _LangOption(
                          label: l10n.persianLabel,
                          active: state.isRtl,
                          onTap: () => state.setLocale(const Locale('fa')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _LangOption(
                          label: l10n.englishLabel,
                          active: !state.isRtl,
                          onTap: () => state.setLocale(const Locale('en')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.hapticsAndRefreshLabel,
                              style: ObsidianTypography.bodyMedium(locale).copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${l10n.hapticsAndRefreshSub} (${state.displayRefreshRate.round()}Hz)',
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
                        activeThumbColor: ObsidianColors.starrCyan,
                        onChanged: (v) => state.setHapticsEnabled(v),
                      ),
                    ],
                  ),
                  const Divider(height: 24, color: Colors.white12),
                  Row(
                    children: [
                      Expanded(
                        child: StarrPressable(
                          borderRadius: 12,
                          onTap: () => state.disconnectToOnboarding(),
                          child: Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: ObsidianColors.surfaceLevel2,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.1),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              l10n.switchTagAction,
                              style: ObsidianTypography.labelSmall(
                                locale,
                                color: ObsidianColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StarrPressable(
                          borderRadius: 12,
                          onTap: () async {
                            await state.repository.clearCache();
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
                            height: 44,
                            decoration: BoxDecoration(
                              color: ObsidianColors.dangerRed.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: ObsidianColors.dangerRed.withValues(alpha: 0.35),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              l10n.clearCacheAction,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.dangerRed,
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

            const SizedBox(height: 20),

            // Dedicated "About Developer" Hero Card (radius 24, dual-tone Cyan/Gold border)
            GlassCard(
              borderRadius: 24,
              padding: const EdgeInsets.all(20),
              borderGradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  ObsidianColors.starrCyan,
                  ObsidianColors.solarGold,
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: ObsidianColors.solarGoldGradient,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: ObsidianColors.solarGold.withValues(alpha: 0.35),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'HH',
                          textDirection: TextDirection.ltr,
                          style: ObsidianTypography.mono(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: ObsidianColors.canvasPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.developerName,
                              style: ObsidianTypography.titleMedium(locale),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: ObsidianColors.starrCyan.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                l10n.developerRole,
                                textDirection: TextDirection.ltr,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: ObsidianColors.starrCyan,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: ObsidianColors.surfaceLevel2,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'v1.0.0',
                          textDirection: TextDirection.ltr,
                          style: ObsidianTypography.mono(
                            fontSize: 11,
                            color: ObsidianColors.solarGold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.developerBio,
                    style: ObsidianTypography.bodyMedium(
                      locale,
                      color: ObsidianColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    l10n.techStackTitle5,
                    style: ObsidianTypography.labelSmall(
                      locale,
                      color: ObsidianColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // 2x2 Visual Tech Stack Grid + Featured 5th Python Card
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      mainAxisExtent: 82,
                    ),
                    itemCount: stackItems.length,
                    itemBuilder: (_, idx) {
                      final item = stackItems[idx];
                      return GlassCard(
                        borderRadius: 16,
                        fillColor: ObsidianColors.surfaceLevel2,
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Icon(item.$4, size: 16, color: item.$3),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    item.$1,
                                    textDirection: TextDirection.ltr,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ObsidianTypography.labelSmall(
                                      locale,
                                      color: item.$3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.$2,
                              textDirection: TextDirection.ltr,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.microBadge(
                                locale,
                                color: ObsidianColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  // Featured 5th Language Card: Python (3.13+)
                  GlassCard(
                    borderRadius: 16,
                    fillColor: ObsidianColors.surfaceLevel2,
                    borderGradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF3776AB), Color(0xFFFFD43B)],
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF3776AB), Color(0xFFFFD43B)],
                            ),
                          ),
                          child: const Icon(
                            Icons.insights_rounded,
                            size: 20,
                            color: ObsidianColors.canvasPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.pythonStackTitle,
                                textDirection: TextDirection.ltr,
                                style: ObsidianTypography.labelSmall(
                                  locale,
                                  color: const Color(0xFFFFD43B),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                l10n.pythonStackDesc,
                                style: ObsidianTypography.microBadge(
                                  locale,
                                  color: ObsidianColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryGradientButton(
                    height: 48,
                    label: l10n.viewGithubButton,
                    icon: Icons.open_in_new_rounded,
                    gradient: ObsidianColors.solarGoldGradient,
                    glowColor: ObsidianColors.solarGold,
                    onTap: () => launchUrl(
                      Uri.parse('https://github.com/Dictator-D'),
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
      borderRadius: 14,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 46,
        decoration: BoxDecoration(
          color: active
              ? ObsidianColors.starrCyan.withValues(alpha: 0.2)
              : ObsidianColors.surfaceLevel2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active
                ? ObsidianColors.starrCyan
                : Colors.white.withValues(alpha: 0.1),
            width: active ? 1.5 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: ObsidianTypography.labelSmall(
            locale,
            color: active ? ObsidianColors.starrCyan : ObsidianColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
