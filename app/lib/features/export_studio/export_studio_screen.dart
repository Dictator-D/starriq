import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';
import '../../data/repositories/cosmetics_store.dart';
import '../../data/repositories/progression_data.dart';
import 'export_renderer.dart';

/// Theme token descriptor for Export Studio creator canvases (v1.4.0).
class _StudioTheme {
  const _StudioTheme({
    required this.id,
    required this.labelFa,
    required this.labelEn,
    required this.bgTop,
    required this.bgBottom,
    required this.cardFill,
    required this.cardBorder,
    required this.accent,
    required this.accentSecondary,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.clubBg,
    required this.clubBorder,
    required this.clubInk,
    required this.isLight,
  });

  final String id;
  final String labelFa;
  final String labelEn;
  final Color bgTop;
  final Color bgBottom;
  final Color cardFill;
  final Color cardBorder;
  final Color accent;
  final Color accentSecondary;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color clubBg;
  final Color clubBorder;
  final Color clubInk;
  final bool isLight;
}

const List<_StudioTheme> _kStudioThemes = [
  _StudioTheme(
    id: 'obsidian_gold',
    labelFa: 'ابسیدین و طلایی',
    labelEn: 'Obsidian Gold',
    bgTop: Color(0xFF141C2E),
    bgBottom: Color(0xFF0A0D15),
    cardFill: Color(0xFF111827),
    cardBorder: Color(0xFF28354D),
    accent: Color(0xFFEAB949),
    accentSecondary: Color(0xFF2DD4BF),
    inkPrimary: Color(0xFFF8FAFC),
    inkSecondary: Color(0xFF9AA8C0),
    clubBg: Color(0xFF12233F),
    clubBorder: Color(0xFF2C5696),
    clubInk: Color(0xFF8CC2FF),
    isLight: false,
  ),
  _StudioTheme(
    id: 'royal_sapphire',
    labelFa: 'یاقوت کبود',
    labelEn: 'Royal Sapphire',
    bgTop: Color(0xFF0E2140),
    bgBottom: Color(0xFF07101E),
    cardFill: Color(0xFF0D1B31),
    cardBorder: Color(0xFF244372),
    accent: Color(0xFF60A5FA),
    accentSecondary: Color(0xFF34D399),
    inkPrimary: Color(0xFFF1F5F9),
    inkSecondary: Color(0xFF94A8C7),
    clubBg: Color(0xFF132D52),
    clubBorder: Color(0xFF3B82F6),
    clubInk: Color(0xFFBFDBFE),
    isLight: false,
  ),
  _StudioTheme(
    id: 'porcelain_light',
    labelFa: 'روشن پرسلن',
    labelEn: 'Porcelain Light',
    bgTop: Color(0xFFFFFFFF),
    bgBottom: Color(0xFFEEF2F8),
    cardFill: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFD2DCEB),
    accent: Color(0xFFB48108),
    accentSecondary: Color(0xFF0D9488),
    inkPrimary: Color(0xFF0F172A),
    inkSecondary: Color(0xFF475569),
    clubBg: Color(0xFFEFF6FF),
    clubBorder: Color(0xFF93C5FD),
    clubInk: Color(0xFF1D4ED8),
    isLight: true,
  ),
];

/// High-impact Creator Export & Share Studio (v1.4.0).
/// Templates: Executive Summary Card, 9:16 Story Poster, Dedicated Club Card.
/// Selectable clean matte themes, authentic 2026 Fame/Ranked/Records/Prestige artwork,
/// isolated RTL/LTR Club banner (fixes `30/30Persian` collision), PNG & Persian PDF export.
class ExportStudioScreen extends StatefulWidget {
  const ExportStudioScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<ExportStudioScreen> createState() => _ExportStudioScreenState();
}

class _ExportStudioScreenState extends State<ExportStudioScreen> {
  final GlobalKey _cardKey = GlobalKey();
  int _templateIdx = 0; // 0: Executive, 1: Story 9:16, 2: Club Card
  bool _busy = false;
  late ExportPreferencesModel _prefs;

  @override
  void initState() {
    super.initState();
    _prefs = widget.appState.exportPrefs;
  }

  _StudioTheme get _activeTheme => _kStudioThemes.firstWhere(
        (t) => t.id == _prefs.themeId,
        orElse: () => _kStudioThemes.first,
      );

  void _updatePrefs(ExportPreferencesModel next) {
    HapticFeedback.selectionClick();
    setState(() => _prefs = next);
    widget.appState.saveExportPrefs(next);
  }

  Future<void> _saveToGallery() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await ExportRenderer.captureBoundaryPng(
        _cardKey,
        pixelRatio: _templateIdx == 1 ? 3.2 : 2.8,
      );
      if (bytes == null) return;
      await ExportRenderer.savePngToGallery(bytes);
      HapticFeedback.mediumImpact();
      if (mounted) _toast(widget.appState.isRtl ? 'گزارش در گالری ذخیره شد.' : 'Saved to gallery.');
    } catch (_) {
      if (mounted) _toast(widget.appState.isRtl ? 'ذخیره در گالری انجام نشد.' : 'Could not save image.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sharePng() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await ExportRenderer.captureBoundaryPng(
        _cardKey,
        pixelRatio: _templateIdx == 1 ? 3.2 : 2.8,
      );
      if (bytes == null) return;
      await ExportRenderer.shareBytes(
        bytes: bytes,
        filename: 'starriq_report_${DateTime.now().millisecondsSinceEpoch}.png',
        mimeType: 'image/png',
        text: 'StarrIQ',
      );
    } catch (_) {
      if (mounted) _toast(widget.appState.isRtl ? 'اشتراک‌گذاری انجام نشد.' : 'Share failed.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportPdf() async {
    final player = widget.appState.player;
    if (_busy || player == null) return;
    setState(() => _busy = true);
    try {
      final prestige = ProgressionData.computePrestigeSummary(player);
      final bytes = await ExportRenderer.buildReportPdf(
        player: player,
        club: widget.appState.clubDetails,
        cosmetics: widget.appState.cosmetics,
        prefs: _prefs,
        prestige: prestige,
        records: widget.appState.records,
        themeId: _prefs.themeId,
        isRtl: widget.appState.isRtl,
      );
      await ExportRenderer.shareBytes(
        bytes: bytes,
        filename: 'starriq_report.pdf',
        mimeType: 'application/pdf',
        text: 'StarrIQ PDF Report',
      );
    } catch (_) {
      if (mounted) _toast(widget.appState.isRtl ? 'ساخت PDF انجام نشد.' : 'PDF export failed.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ObsidianColors.surfaceElevated,
        content: Text(msg, style: const TextStyle(color: ObsidianColors.textPrimary)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final l10n = AppLocalizations.of(context);
    final isRtl = widget.appState.isRtl;
    final isLightUi = Theme.of(context).brightness == Brightness.light;
    final primaryInk = isLightUi ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLightUi ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final uiSurface = isLightUi ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfacePrimary;
    final uiBorder = isLightUi ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle;
    final player = widget.appState.player;

    if (player == null) {
      return Scaffold(
        body: ObsidianCanvas(
          child: Center(child: Text(isRtl ? 'اکانتی متصل نیست.' : 'No account connected.')),
        ),
      );
    }

    final theme = _activeTheme;
    final club = widget.appState.clubDetails;
    final cosmetics = widget.appState.cosmetics;
    final records = widget.appState.records;
    final prestige = ProgressionData.computePrestigeSummary(player);
    final rankedId = player.rankedCurrentRankId ??
        AssetRegistry.inferRankedRankId(player.rankedCurrentTier);
    final templates = [
      isRtl ? 'گزارش خلاصه' : 'Summary',
      isRtl ? 'استوری ۹:۱۶' : 'Story 9:16',
      isRtl ? 'کارت کلاب' : 'Club Card',
    ];

    final clubName = club?.name ?? player.club?.name ?? '';
    final clubTag = club?.tag ?? player.club?.tag ?? '';
    final clubBadge = club?.badgeUrl ?? player.club?.badgeUrl ?? '';
    final clubMembers = club?.memberCount ?? 0;

    return Scaffold(
      body: ObsidianCanvas(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 16, 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: primaryInk),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.exportStudioTitle,
                            style: ObsidianTypography.titleLarge(locale, color: primaryInk),
                          ),
                          Text(
                            isRtl ? 'طراحی گزارش حرفه‌ای و اشتراک‌گذاری' : 'Creator Card & PDF Studio',
                            style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                  children: [
                    // Template Switcher
                    Row(
                      children: List.generate(3, (i) {
                        final active = _templateIdx == i;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(end: i == 2 ? 0 : 8),
                            child: StarrPressable(
                              borderRadius: 12,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _templateIdx = i);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                height: 40,
                                decoration: BoxDecoration(
                                  color: active
                                      ? theme.accent.withValues(alpha: 0.16)
                                      : uiSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: active ? theme.accent : uiBorder,
                                    width: active ? 1.3 : 1.0,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  templates[i],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ObsidianTypography.microBadge(
                                    locale,
                                    color: active ? theme.accent : secondaryInk,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 10),

                    // Theme Swatch Selector
                    Row(
                      children: _kStudioThemes.map((t) {
                        final active = t.id == theme.id;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              end: t.id == _kStudioThemes.last.id ? 0 : 8,
                            ),
                            child: StarrPressable(
                              borderRadius: 11,
                              onTap: () => _updatePrefs(_prefs.copyWith(themeId: t.id)),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                                decoration: BoxDecoration(
                                  color: uiSurface,
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: active ? t.accent : uiBorder,
                                    width: active ? 1.4 : 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        color: t.bgTop,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: t.accent, width: 2),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        isRtl ? t.labelFa : t.labelEn,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ObsidianTypography.microBadge(
                                          locale,
                                          color: active ? primaryInk : secondaryInk,
                                        ).copyWith(fontSize: 9.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    // Live Animated Preview Canvas
                    Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        switchInCurve: Curves.easeOutCubic,
                        child: RepaintBoundary(
                          key: ValueKey<String>('preview_${_templateIdx}_${theme.id}'),
                          child: RepaintBoundary(
                            key: _cardKey,
                            child: _templateIdx == 2
                                ? _ClubShowcaseCanvas(
                                    theme: theme,
                                    locale: locale,
                                    isRtl: isRtl,
                                    clubName: clubName,
                                    clubTag: clubTag,
                                    clubBadgeUrl: clubBadge,
                                    memberCount: clubMembers,
                                    clubTrophies: club?.trophies ?? 0,
                                    requiredTrophies: club?.requiredTrophies ?? 0,
                                    playerName: player.name,
                                    playerTag: player.tag,
                                    playerIconUrl: player.iconUrl,
                                    totalBrawlers: player.ownedBrawlersCount,
                                    p11Count: player.power11Count,
                                  )
                                : _ProfileShowcaseCanvas(
                                    theme: theme,
                                    locale: locale,
                                    isRtl: isRtl,
                                    isStory: _templateIdx == 1,
                                    playerName: player.name,
                                    playerTag: player.tag,
                                    playerIconUrl: player.iconUrl,
                                    trophies: player.trophies,
                                    highestTrophies: player.highestTrophies,
                                    power11Count: player.power11Count,
                                    ownedCount: player.ownedBrawlersCount,
                                    totalInGame: player.totalBrawlersInGame > 0
                                        ? player.totalBrawlersInGame
                                        : player.brawlers.length,
                                    clubName: clubName,
                                    clubBadgeUrl: clubBadge,
                                    clubMembers: clubMembers,
                                    fameTier: player.fameTier,
                                    famePoints: player.famePoints,
                                    rankedTier: player.rankedCurrentTier,
                                    rankedElo: player.rankedCurrentElo,
                                    rankedRankId: rankedId,
                                    records: records,
                                    maxWinStreak: player.maxWinStreak,
                                    prestige: prestige,
                                    cosmetics: cosmetics,
                                    prefs: _prefs,
                                  ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Section Toggles
                    GlassCard(
                      borderRadius: 18,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRtl ? 'بخش‌های قابل نمایش' : 'Visible Sections',
                            style: ObsidianTypography.titleMedium(locale, color: primaryInk),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _ToggleChip(label: isRtl ? 'آمار کاپ' : 'Trophies', on: _prefs.showTrophyStats, onTap: () => _updatePrefs(_prefs.copyWith(showTrophyStats: !_prefs.showTrophyStats))),
                              _ToggleChip(label: isRtl ? 'کلاب' : 'Club', on: _prefs.showClub, onTap: () => _updatePrefs(_prefs.copyWith(showClub: !_prefs.showClub))),
                              _ToggleChip(label: isRtl ? 'فیم' : 'Fame', on: _prefs.showFame, onTap: () => _updatePrefs(_prefs.copyWith(showFame: !_prefs.showFame))),
                              _ToggleChip(label: isRtl ? 'رنکد' : 'Ranked', on: _prefs.showRanked, onTap: () => _updatePrefs(_prefs.copyWith(showRanked: !_prefs.showRanked))),
                              _ToggleChip(label: isRtl ? 'رکوردها' : 'Records', on: _prefs.showRecords, onTap: () => _updatePrefs(_prefs.copyWith(showRecords: !_prefs.showRecords))),
                              _ToggleChip(label: isRtl ? 'پرستیژ' : 'Prestige', on: _prefs.showPrestige, onTap: () => _updatePrefs(_prefs.copyWith(showPrestige: !_prefs.showPrestige))),
                              _ToggleChip(label: isRtl ? 'سال ساخت' : 'Year', on: _prefs.showCreationYear, onTap: () => _updatePrefs(_prefs.copyWith(showCreationYear: !_prefs.showCreationYear))),
                              _ToggleChip(label: isRtl ? 'اسکین‌ها' : 'Skins', on: _prefs.showSkins, onTap: () => _updatePrefs(_prefs.copyWith(showSkins: !_prefs.showSkins))),
                              _ToggleChip(label: isRtl ? 'کازمتیک‌ها' : 'Cosmetics', on: _prefs.showCosmetics, onTap: () => _updatePrefs(_prefs.copyWith(showCosmetics: !_prefs.showCosmetics))),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Export Actions
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryGradientButton(
                            label: isRtl ? 'ذخیره در گالری' : 'Save PNG',
                            icon: Icons.download_rounded,
                            backgroundColor: ObsidianColors.champagneGold,
                            isLoading: _busy,
                            onTap: _saveToGallery,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: PrimaryGradientButton(
                            label: isRtl ? 'اشتراک تصویر' : 'Share PNG',
                            icon: Icons.ios_share_rounded,
                            backgroundColor: ObsidianColors.tacticalTeal,
                            onTap: _busy ? null : _sharePng,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: StarrPressable(
                            borderRadius: 14,
                            onTap: _busy ? null : _exportPdf,
                            child: Container(
                              height: 46,
                              decoration: BoxDecoration(
                                color: uiSurface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: uiBorder),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.picture_as_pdf_rounded, size: 18, color: ObsidianColors.imperialCrimson),
                                  const SizedBox(width: 7),
                                  Text(
                                    isRtl ? 'خروجی PDF حرفه‌ای' : 'Export PDF Report',
                                    style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileShowcaseCanvas extends StatelessWidget {
  const _ProfileShowcaseCanvas({
    required this.theme,
    required this.locale,
    required this.isRtl,
    required this.isStory,
    required this.playerName,
    required this.playerTag,
    required this.playerIconUrl,
    required this.trophies,
    required this.highestTrophies,
    required this.power11Count,
    required this.ownedCount,
    required this.totalInGame,
    required this.clubName,
    required this.clubBadgeUrl,
    required this.clubMembers,
    required this.fameTier,
    required this.famePoints,
    required this.rankedTier,
    required this.rankedElo,
    required this.rankedRankId,
    required this.records,
    required this.maxWinStreak,
    required this.prestige,
    required this.cosmetics,
    required this.prefs,
  });

  final _StudioTheme theme;
  final Locale locale;
  final bool isRtl;
  final bool isStory;
  final String playerName;
  final String playerTag;
  final String playerIconUrl;
  final int trophies;
  final int highestTrophies;
  final int power11Count;
  final int ownedCount;
  final int totalInGame;
  final String clubName;
  final String clubBadgeUrl;
  final int clubMembers;
  final String fameTier;
  final int famePoints;
  final String rankedTier;
  final int rankedElo;
  final int? rankedRankId;
  final RecordsVaultModel records;
  final int maxWinStreak;
  final PrestigeSummaryModel prestige;
  final CosmeticsVaultModel cosmetics;
  final ExportPreferencesModel prefs;

  @override
  Widget build(BuildContext context) {
    final p11Label = StarrFormatters.formatPowerLabel(11, isFa: isRtl);
    return Container(
      width: isStory ? 286 : double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.accent.withValues(alpha: 0.48), width: 1.2),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.bgTop, theme.bgBottom],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: theme.isLight ? 0.08 : 0.4),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top crisp accent rail
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: theme.accent,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isStory ? 18 : 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Identity Header
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.accent, width: 1.8),
                      ),
                      child: ClipOval(
                        child: StarrNetworkImage(
                          url: playerIconUrl,
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LtrText(
                            playerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ObsidianTypography.titleMedium(locale, color: theme.inkPrimary)
                                .copyWith(fontSize: isStory ? 16.5 : 17.5),
                          ),
                          LtrText(
                            playerTag,
                            style: ObsidianTypography.mono(fontSize: 10.5, color: theme.inkSecondary),
                          ),
                          if (prefs.showCreationYear && cosmetics.accountCreationYear != null)
                            Text(
                              isRtl
                                  ? 'از سال ${StarrFormatters.toLocalizedDigits('${cosmetics.accountCreationYear}', isFa: true)}'
                                  : 'Since ${cosmetics.accountCreationYear}',
                              style: ObsidianTypography.microBadge(locale, color: theme.accent)
                                  .copyWith(fontSize: 10),
                            ),
                        ],
                      ),
                    ),
                    SvgPicture.asset(AssetRegistry.logoSvg, width: 26, height: 26),
                  ],
                ),

                if (prefs.showTrophyStats) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _StudioStatTile(
                        theme: theme,
                        label: isRtl ? 'کاپ فعلی' : 'Trophies',
                        value: StarrFormatters.formatInt(trophies, isFa: isRtl),
                        color: theme.accent,
                      ),
                      const SizedBox(width: 7),
                      _StudioStatTile(
                        theme: theme,
                        label: isRtl ? 'اوج' : 'Peak',
                        value: StarrFormatters.formatInt(highestTrophies, isFa: isRtl),
                        color: theme.accentSecondary,
                      ),
                      const SizedBox(width: 7),
                      _StudioStatTile(
                        theme: theme,
                        label: p11Label,
                        value: StarrFormatters.toLocalizedDigits('$power11Count/$ownedCount', isFa: isRtl),
                        color: ObsidianColors.emeraldMint,
                      ),
                    ],
                  ),
                ],

                // Club Banner — FIXED RTL/LTR isolation so `Persian • 30/30` NEVER collides!
                if (prefs.showClub && clubName.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      color: theme.clubBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.clubBorder.withValues(alpha: 0.7)),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        children: [
                          if (clubBadgeUrl.isNotEmpty) ...[
                            StarrNetworkImage(url: clubBadgeUrl, width: 24, height: 24),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              clubMembers > 0 ? '$clubName  •  $clubMembers/30' : clubName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.labelSmall(locale, color: theme.clubInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                // Authentic 2026 Fame & Ranked Dual Row
                if ((prefs.showFame && fameTier.isNotEmpty) ||
                    (prefs.showRanked && rankedTier.isNotEmpty)) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (prefs.showFame && fameTier.isNotEmpty)
                        Expanded(
                          child: _StudioCrestBox(
                            theme: theme,
                            leading: AssetRegistry.fameEmblemWidget(fameTier, size: 24),
                            title: isRtl ? 'فیم' : 'Fame',
                            value: fameTier,
                            color: theme.accent,
                          ),
                        ),
                      if (prefs.showFame &&
                          fameTier.isNotEmpty &&
                          prefs.showRanked &&
                          rankedTier.isNotEmpty)
                        const SizedBox(width: 7),
                      if (prefs.showRanked && rankedTier.isNotEmpty)
                        Expanded(
                          child: _StudioCrestBox(
                            theme: theme,
                            leading: StarrNetworkImage(
                              url: AssetRegistry.rankedTieredEmblem(rankedRankId, rankedTier),
                              width: 24,
                              height: 24,
                            ),
                            title: isRtl ? 'رنکد' : 'Ranked',
                            value: '$rankedTier ($rankedElo)',
                            color: theme.accentSecondary,
                          ),
                        ),
                    ],
                  ),
                ],

                // Separate Records Row (Independent from Prestige!)
                if (prefs.showRecords) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      color: theme.cardFill,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.cardBorder),
                    ),
                    child: Row(
                      children: [
                        StarrNetworkImage(
                          url: AssetRegistry.recordBadge(records.level),
                          width: 26,
                          height: 26,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isRtl ? 'رکوردها (بتل‌کارت)' : 'Records (Battle Card)',
                                style: ObsidianTypography.microBadge(locale, color: theme.inkSecondary)
                                    .copyWith(fontSize: 9.5),
                              ),
                              Text(
                                isRtl
                                    ? 'سطح ${StarrFormatters.toLocalizedDigits('${records.level}', isFa: true)}  •  ${StarrFormatters.formatInt(records.points, isFa: true)} امتیاز'
                                    : 'Lv.${records.level}  •  ${StarrFormatters.formatInt(records.points, isFa: false)} pts',
                                style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.royalSapphireSoft),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              isRtl ? 'استریک' : 'Streak',
                              style: ObsidianTypography.microBadge(locale, color: theme.inkSecondary)
                                  .copyWith(fontSize: 9),
                            ),
                            Text(
                              StarrFormatters.formatInt(maxWinStreak, isFa: isRtl),
                              style: ObsidianTypography.mono(fontSize: 11.5, color: ObsidianColors.emeraldMint),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],

                // Separate Prestige Row with Official 2026 Tier Crests
                if (prefs.showPrestige) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _StudioPrestigePill(theme: theme, tier: 1, count: prestige.tier1Count, isRtl: isRtl),
                      const SizedBox(width: 6),
                      _StudioPrestigePill(theme: theme, tier: 2, count: prestige.tier2Count, isRtl: isRtl),
                      const SizedBox(width: 6),
                      _StudioPrestigePill(theme: theme, tier: 3, count: prestige.tier3PlusCount, isRtl: isRtl),
                    ],
                  ),
                ],

                if (prefs.showSkins) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.cardFill,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.cardBorder),
                    ),
                    child: Text(
                      isRtl
                          ? 'اسکین‌های ثبت‌شده: ${StarrFormatters.formatInt(cosmetics.totalSkins, isFa: true)}'
                          : 'Skins Vault: ${cosmetics.totalSkins}',
                      style: ObsidianTypography.microBadge(locale, color: theme.accent),
                    ),
                  ),
                ],

                if (prefs.showCosmetics) ...[
                  const SizedBox(height: 6),
                  Text(
                    isRtl
                        ? 'پین: ${StarrFormatters.formatInt(cosmetics.pins, isFa: true)} • اسپری: ${StarrFormatters.formatInt(cosmetics.sprays, isFa: true)} • آیکون: ${StarrFormatters.formatInt(cosmetics.profileIcons, isFa: true)}'
                        : 'Pins: ${cosmetics.pins} • Sprays: ${cosmetics.sprays} • Icons: ${cosmetics.profileIcons}',
                    style: ObsidianTypography.microBadge(locale, color: theme.inkSecondary),
                  ),
                ],

                if (isStory) const SizedBox(height: 64),
                const SizedBox(height: 12),
                Divider(color: theme.cardBorder, height: 1),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    LtrText(
                      'StarrIQ • v1.4.0',
                      style: ObsidianTypography.mono(fontSize: 9.5, color: theme.inkSecondary),
                    ),
                    LtrText(
                      '$ownedCount/$totalInGame Brawlers',
                      style: ObsidianTypography.mono(fontSize: 9.5, color: theme.accent),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClubShowcaseCanvas extends StatelessWidget {
  const _ClubShowcaseCanvas({
    required this.theme,
    required this.locale,
    required this.isRtl,
    required this.clubName,
    required this.clubTag,
    required this.clubBadgeUrl,
    required this.memberCount,
    required this.clubTrophies,
    required this.requiredTrophies,
    required this.playerName,
    required this.playerTag,
    required this.playerIconUrl,
    required this.totalBrawlers,
    required this.p11Count,
  });

  final _StudioTheme theme;
  final Locale locale;
  final bool isRtl;
  final String clubName;
  final String clubTag;
  final String clubBadgeUrl;
  final int memberCount;
  final int clubTrophies;
  final int requiredTrophies;
  final String playerName;
  final String playerTag;
  final String playerIconUrl;
  final int totalBrawlers;
  final int p11Count;

  @override
  Widget build(BuildContext context) {
    final safeName = clubName.isNotEmpty ? clubName : (isRtl ? 'بدون کلاب' : 'No Club');
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.clubBorder.withValues(alpha: 0.7), width: 1.2),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.bgTop, theme.bgBottom],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: theme.clubBorder,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    children: [
                      if (clubBadgeUrl.isNotEmpty) ...[
                        StarrNetworkImage(url: clubBadgeUrl, width: 48, height: 48),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              memberCount > 0 ? '$safeName  •  $memberCount/30' : safeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ObsidianTypography.titleLarge(locale, color: theme.inkPrimary)
                                  .copyWith(fontSize: 18),
                            ),
                            if (clubTag.isNotEmpty)
                              Text(
                                clubTag,
                                style: ObsidianTypography.mono(fontSize: 11, color: theme.clubInk),
                              ),
                          ],
                        ),
                      ),
                      SvgPicture.asset(AssetRegistry.logoSvg, width: 24, height: 24),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _StudioStatTile(
                      theme: theme,
                      label: isRtl ? 'کاپ کلاب' : 'Club Trophies',
                      value: StarrFormatters.formatInt(clubTrophies, isFa: isRtl),
                      color: theme.accent,
                    ),
                    const SizedBox(width: 8),
                    _StudioStatTile(
                      theme: theme,
                      label: isRtl ? 'حداقل ورود' : 'Required',
                      value: StarrFormatters.formatInt(requiredTrophies, isFa: isRtl),
                      color: theme.accentSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: theme.cardFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.cardBorder),
                  ),
                  child: Row(
                    children: [
                      ClipOval(
                        child: StarrNetworkImage(url: playerIconUrl, width: 34, height: 34, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LtrText(playerName, style: ObsidianTypography.labelSmall(locale, color: theme.inkPrimary)),
                            LtrText(playerTag, style: ObsidianTypography.mono(fontSize: 10, color: theme.inkSecondary)),
                          ],
                        ),
                      ),
                      Text(
                        isRtl
                            ? '${StarrFormatters.formatPowerLabel(11, isFa: true)}: ${StarrFormatters.toLocalizedDigits('$p11Count/$totalBrawlers', isFa: true)}'
                            : 'P11: $p11Count/$totalBrawlers',
                        style: ObsidianTypography.microBadge(locale, color: ObsidianColors.emeraldMint),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: LtrText(
                    'StarrIQ • v1.4.0',
                    style: ObsidianTypography.mono(fontSize: 9.5, color: theme.inkSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioStatTile extends StatelessWidget {
  const _StudioStatTile({
    required this.theme,
    required this.label,
    required this.value,
    required this.color,
  });

  final _StudioTheme theme;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          color: theme.cardFill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.cardBorder),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ObsidianTypography.mono(fontSize: 12.5, fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ObsidianTypography.microBadge(locale, color: theme.inkSecondary).copyWith(fontSize: 9.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudioCrestBox extends StatelessWidget {
  const _StudioCrestBox({
    required this.theme,
    required this.leading,
    required this.title,
    required this.value,
    required this.color,
  });

  final _StudioTheme theme;
  final Widget leading;
  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: theme.cardFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ObsidianTypography.microBadge(locale, color: theme.inkSecondary).copyWith(fontSize: 9)),
                LtrText(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ObsidianTypography.mono(fontSize: 9.8, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioPrestigePill extends StatelessWidget {
  const _StudioPrestigePill({
    required this.theme,
    required this.tier,
    required this.count,
    required this.isRtl,
  });

  final _StudioTheme theme;
  final int tier;
  final int count;
  final bool isRtl;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final label = isRtl
        ? (tier >= 3
            ? 'پرستیژ ۳+'
            : 'پرستیژ ${StarrFormatters.toLocalizedDigits('$tier', isFa: true)}')
        : (tier >= 3 ? 'P3+' : 'P$tier');
    final color = tier >= 3
        ? theme.accent
        : tier == 2
            ? ObsidianColors.imperialCrimson
            : ObsidianColors.royalSapphireSoft;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: theme.isLight ? 0.1 : 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.38)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StarrNetworkImage(url: AssetRegistry.prestigeTierBadge(tier), width: 17, height: 17),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                isRtl
                    ? '$label: ${StarrFormatters.toLocalizedDigits('$count', isFa: true)}'
                    : '$label: $count',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ObsidianTypography.microBadge(locale, color: color).copyWith(fontSize: 9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset;
    final gold = isLight ? ObsidianColors.lightGold : ObsidianColors.champagneGold;
    final muted = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    return StarrPressable(
      borderRadius: 10,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: on ? gold.withValues(alpha: 0.16) : inset,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: on ? gold.withValues(alpha: 0.55) : border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              on ? Icons.check_rounded : Icons.add_rounded,
              size: 13,
              color: on ? gold : muted,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: ObsidianTypography.microBadge(locale, color: on ? gold : muted),
            ),
          ],
        ),
      ),
    );
  }
}
