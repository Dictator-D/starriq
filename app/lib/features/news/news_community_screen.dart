import 'dart:async';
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

class NewsCommunityScreen extends StatefulWidget {
  const NewsCommunityScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<NewsCommunityScreen> createState() => _NewsCommunityScreenState();
}

class _NewsCommunityScreenState extends State<NewsCommunityScreen> {
  String _selectedCat = 'all';
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final diff = widget.appState.season.endsAtUtc.difference(DateTime.now().toUtc());
    if (mounted) {
      setState(() => _remaining = diff.isNegative ? Duration.zero : diff);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Color _badgeColor(String category) => switch (category) {
        'official' => ObsidianColors.matteCyan,
        'balance' => ObsidianColors.matteGold,
        'early_access' => ObsidianColors.matteGreen,
        'rumor' => const Color(0xFFF97316),
        _ => ObsidianColors.textSecondary,
      };

  void _openImageLightbox(String url, String heroTag) {
    if (url.isEmpty) return;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.92),
        pageBuilder: (ctx, _, _) => Scaffold(
          backgroundColor: Colors.black.withValues(alpha: 0.92),
          body: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: Hero(
                    tag: heroTag,
                    child: StarrNetworkImage(
                      url: url,
                      width: MediaQuery.of(ctx).size.width * 0.92,
                      height: MediaQuery.of(ctx).size.height * 0.65,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: MediaQuery.of(ctx).padding.top + 12,
                right: 16,
                child: IconButton(
                  style: IconButton.styleFrom(backgroundColor: Colors.white12),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openArticleSheet(NewsArticleModel article) {
    final state = widget.appState;
    final isRtl = state.isRtl;
    final heroTag = 'news_img_${article.id}';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final locale = Localizations.localeOf(ctx);
        final l10n = AppLocalizations.of(ctx);
        final color = _badgeColor(article.category);
        return Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.82),
          decoration: const BoxDecoration(
            color: ObsidianColors.surfaceElevated,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: ObsidianColors.borderElevated)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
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
                GestureDetector(
                  onTap: () => _openImageLightbox(article.imageUrl, heroTag),
                  child: Hero(
                    tag: heroTag,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          StarrNetworkImage(
                            url: article.imageUrl,
                            width: double.infinity,
                            height: 160,
                            fit: BoxFit.cover,
                          ),
                          Container(
                            margin: const EdgeInsets.all(8),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.zoom_in_rounded, size: 16, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: color.withValues(alpha: 0.45)),
                      ),
                      child: Text(
                        isRtl ? article.badgeFa : article.badgeEn,
                        style: ObsidianTypography.microBadge(locale, color: color),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: LtrText(
                        article.sourceName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted),
                      ),
                    ),
                    if (DateTime.tryParse(article.publishedAt) != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: ObsidianColors.surfaceInset,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: ObsidianColors.borderInset),
                        ),
                        child: Text(
                          StarrFormatters.formatRelativeTime(
                            DateTime.parse(article.publishedAt),
                            isFa: isRtl,
                          ),
                          style: ObsidianTypography.microBadge(
                            locale,
                            color: ObsidianColors.champagneGold,
                          ).copyWith(fontSize: 9.5),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  isRtl ? article.titleFa : article.title,
                  style: ObsidianTypography.titleLarge(locale).copyWith(fontSize: 18),
                ),
                const SizedBox(height: 10),
                Text(
                  isRtl ? article.summaryFa : article.summary,
                  style: ObsidianTypography.bodyMedium(
                    locale,
                    color: ObsidianColors.textSecondary,
                  ).copyWith(height: 1.65),
                ),
                const SizedBox(height: 18),
                PrimaryGradientButton(
                  label: l10n.newsImpactPrompt,
                  backgroundColor: ObsidianColors.champagneGold,
                  onTap: () {
                    final parentCtx = Navigator.of(ctx).context;
                    Navigator.pop(ctx);
                    showAskCoachSheet(
                      parentCtx,
                      state,
                      CoachContextEntity(
                        kind: 'news',
                        title: isRtl ? article.titleFa : article.title,
                        subtitle: article.sourceName,
                        iconUrl: article.imageUrl,
                        accentColor: color,
                        contextPrefixFa:
                            'درباره خبر «${article.titleFa}» (${article.summaryFa}):',
                        contextPrefixEn:
                            'About news "${article.title}" (${article.summary}):',
                        suggestionsFa: const [
                          'این تغییر چطور روی براولرهای لول ۱۱ من اثر می‌ذاره؟',
                          'با این آپدیت الان کدوم براولر رو اول آپگرید کنم؟',
                          'آیا منابع و جم‌هام رو الان نگه دارم یا خرج کنم؟',
                        ],
                        suggestionsEn: const [
                          'How does this update affect my Level 11 roster?',
                          'Should I change my next upgrade priority?',
                          'Should I save or spend my resources now?',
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;
    final season = state.season;

    final d = _remaining.inDays.toString().padLeft(2, '0');
    final h = (_remaining.inHours % 24).toString().padLeft(2, '0');
    final m = (_remaining.inMinutes % 60).toString().padLeft(2, '0');
    final s = (_remaining.inSeconds % 60).toString().padLeft(2, '0');

    final filters = [
      ('all', l10n.newsFilterAll),
      ('official', l10n.newsFilterOfficial),
      ('balance', l10n.newsFilterBalance),
      ('early_access', l10n.newsFilterEarlyAccess),
      ('rumor', l10n.newsFilterRumor),
    ];

    final visibleNews = _selectedCat == 'all'
        ? state.news
        : state.news.where((n) => n.category == _selectedCat).toList();

    final isLight = Theme.of(context).brightness == Brightness.light;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final mutedInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textMuted;
    final surface1 = isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfacePrimary;
    final surface2 = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle;
    final gold = isLight ? ObsidianColors.lightGold : ObsidianColors.champagneGold;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: gold,
        backgroundColor: surface1,
        onRefresh: () => state.refreshNews(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 126),
          children: [
            Text(l10n.newsTitle, style: ObsidianTypography.titleLarge(locale, color: primaryInk)),
            const SizedBox(height: 12),

            // Active Season compact countdown strip
            GlassCard(
              borderRadius: 18,
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: StarrNetworkImage(
                      url: season.bannerUrl,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${l10n.seasonActiveBadge} • ${StarrFormatters.toLocalizedDigits('${season.seasonNumber}', isFa: state.isRtl)}',
                          style: ObsidianTypography.microBadge(locale, color: gold),
                        ),
                        Text(
                          state.isRtl ? season.themeNameFa : season.themeNameEn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ObsidianTypography.titleMedium(locale, color: primaryInk).copyWith(fontSize: 14.5),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: surface2,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: border),
                    ),
                    child: LtrText(
                      '$d:$h:$m:$s',
                      style: ObsidianTypography.mono(fontSize: 12, color: gold),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Category filter pills (wrapped so zero clipping in RTL/LTR!)
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: filters.map((f) {
                final active = _selectedCat == f.$1;
                return StarrPressable(
                  borderRadius: 10,
                  onTap: () => setState(() => _selectedCat = f.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: active ? gold.withValues(alpha: 0.16) : surface1,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: active ? gold : border),
                    ),
                    child: Text(
                      f.$2,
                      style: ObsidianTypography.microBadge(
                        locale,
                        color: active ? gold : secondaryInk,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 12),

            if (visibleNews.isEmpty && state.isNewsLoading)
              const StarrShimmer(width: double.infinity, height: 92, borderRadius: 16)
            else if (visibleNews.isEmpty)
              GlassCard(
                padding: const EdgeInsets.all(18),
                child: Text(
                  state.isRtl ? 'خبری در این دسته‌بندی یافت نشد.' : 'No articles in this category.',
                  textAlign: TextAlign.center,
                  style: ObsidianTypography.bodyMedium(locale, color: mutedInk),
                ),
              )
            else
              ...visibleNews.map((item) {
                final color = _badgeColor(item.category);
                final pubDate = DateTime.tryParse(item.publishedAt);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: StarrPressable(
                    borderRadius: 18,
                    onTap: () => _openArticleSheet(item),
                    child: GlassCard(
                      borderRadius: 18,
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () => _openImageLightbox(item.imageUrl, 'news_img_${item.id}'),
                            child: Hero(
                              tag: 'news_img_${item.id}',
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: StarrNetworkImage(
                                  url: item.imageUrl,
                                  width: 58,
                                  height: 58,
                                  fit: BoxFit.cover,
                                ),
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
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        state.isRtl ? item.badgeFa : item.badgeEn,
                                        style: ObsidianTypography.microBadge(locale, color: color)
                                            .copyWith(fontSize: 9.5),
                                      ),
                                    ),
                                    LtrText(
                                      item.sourceName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ObsidianTypography.microBadge(
                                        locale,
                                        color: mutedInk,
                                      ).copyWith(fontSize: 9.5),
                                    ),
                                    if (pubDate != null)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          color: surface2,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: border),
                                        ),
                                        child: Text(
                                          StarrFormatters.formatRelativeTime(
                                            pubDate,
                                            isFa: state.isRtl,
                                          ),
                                          style: ObsidianTypography.microBadge(
                                            locale,
                                            color: gold,
                                          ).copyWith(fontSize: 9),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  state.isRtl ? item.titleFa : item.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: ObsidianTypography.labelSmall(
                                    locale,
                                    color: primaryInk,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  state.isRtl ? item.summaryFa : item.summary,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: ObsidianTypography.microBadge(
                                    locale,
                                    color: secondaryInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => showAskCoachSheet(
                              context,
                              state,
                              CoachContextEntity(
                                kind: 'news',
                                title: state.isRtl ? item.titleFa : item.title,
                                subtitle: item.sourceName,
                                iconUrl: item.imageUrl,
                                accentColor: color,
                                contextPrefixFa:
                                    'درباره خبر «${item.titleFa}» (${item.summaryFa}):',
                                contextPrefixEn:
                                    'About news "${item.title}" (${item.summary}):',
                                suggestionsFa: const [
                                  'تاثیر این خبر روی اکانت من چیه؟',
                                  'آیا اولویت آپگرید لول ۱۱ من عوض میشه؟',
                                  'بهتره الان جم یا سکه نگه دارم؟',
                                ],
                                suggestionsEn: const [
                                  'How does this affect my account?',
                                  'Should my next Level 11 upgrade change?',
                                  'Should I save gems or coins for this?',
                                ],
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(6.5),
                              decoration: BoxDecoration(
                                color: surface2,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: border),
                              ),
                              child: SvgPicture.asset(
                                'assets/icons/starriq_coach.svg',
                                width: 14,
                                height: 14,
                                colorFilter: ColorFilter.mode(gold, BlendMode.srcIn),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),

            const SizedBox(height: 12),

            // Modular "Coming Soon" Community & Club Hub stubs
            _ComingSoonHubCard(
              icon: Icons.groups_rounded,
              title: l10n.clubHubTitle,
              badge: l10n.comingSoonBadge,
              desc: l10n.comingSoonDesc,
            ),
            const SizedBox(height: 10),
            _ComingSoonHubCard(
              icon: Icons.forum_rounded,
              title: l10n.communityFeedTitle,
              badge: l10n.comingSoonBadge,
              desc: l10n.comingSoonDesc,
            ),
          ],
        ),
      ),
    );
  }
}

class _ComingSoonHubCard extends StatelessWidget {
  const _ComingSoonHubCard({
    required this.icon,
    required this.title,
    required this.badge,
    required this.desc,
  });

  final IconData icon;
  final String title;
  final String badge;
  final String desc;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final mutedInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textMuted;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceLevel2;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle;
    final gold = isLight ? ObsidianColors.lightGold : ObsidianColors.matteGold;
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: inset,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Icon(icon, size: 20, color: mutedInk),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: gold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge,
                        style: ObsidianTypography.microBadge(locale, color: gold)
                            .copyWith(fontSize: 9.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: ObsidianTypography.microBadge(locale, color: mutedInk),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
