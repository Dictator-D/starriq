import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/repositories/cosmetics_store.dart';
import '../../data/repositories/progression_data.dart';
import 'export_renderer.dart';

/// Interactive Report & Export Studio (v1.3.0).
/// Templates: Executive Card, 9:16 Story, Compact Club Card.
/// Formats: PNG, 9:16 Story PNG, PDF (Vazirmatn embedded).
/// Critical rule: Skins & Cosmetics toggles are strictly OFF by default!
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

  void _updatePrefs(ExportPreferencesModel next) {
    HapticFeedback.selectionClick();
    setState(() => _prefs = next);
    widget.appState.saveExportPrefs(next);
  }

  String _fmt(int n) => n.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );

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
    final isLight = Theme.of(context).brightness == Brightness.light;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final player = widget.appState.player;

    if (player == null) {
      return Scaffold(
        body: ObsidianCanvas(
          child: Center(child: Text(isRtl ? 'اکانتی متصل نیست.' : 'No account connected.')),
        ),
      );
    }

    final club = widget.appState.clubDetails;
    final cosmetics = widget.appState.cosmetics;
    final prestige = ProgressionData.computePrestigeSummary(player);
    final templates = [
      isRtl ? 'گزارش خلاصه' : 'Executive',
      isRtl ? 'استوری ۹:۱۶' : 'Story 9:16',
      isRtl ? 'کارت کلاب' : 'Club Card',
    ];

    return Scaffold(
      body: ObsidianCanvas(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: primaryInk),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text(
                        l10n.exportStudioTitle,
                        style: ObsidianTypography.titleLarge(locale, color: primaryInk),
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
                              borderRadius: 11,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _templateIdx = i);
                              },
                              child: Container(
                                height: 38,
                                decoration: BoxDecoration(
                                  color: active
                                      ? ObsidianColors.champagneGold.withValues(alpha: 0.16)
                                      : (isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfacePrimary),
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: active
                                        ? ObsidianColors.champagneGold
                                        : (isLight ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  templates[i],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ObsidianTypography.microBadge(
                                    locale,
                                    color: active ? ObsidianColors.champagneGold : secondaryInk,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 14),

                    // Live Auto-Resizing Preview Canvas
                    Center(
                      child: AnimatedSize(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        child: RepaintBoundary(
                          key: _cardKey,
                          child: Container(
                            width: _templateIdx == 1 ? 268 : double.infinity,
                            padding: EdgeInsets.all(_templateIdx == 1 ? 18 : 16),
                            decoration: BoxDecoration(
                              color: ObsidianColors.canvasDeep,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: ObsidianColors.champagneGold.withValues(alpha: 0.45), width: 1.2),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF101B30), Color(0xFF0A0F1A), Color(0xFF18140B)],
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: ObsidianColors.champagneGold, width: 1.6),
                                      ),
                                      child: ClipOval(
                                        child: StarrNetworkImage(
                                          url: player.iconUrl,
                                          width: 44,
                                          height: 44,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          LtrText(
                                            player.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: ObsidianTypography.titleMedium(locale, color: ObsidianColors.textPrimary),
                                          ),
                                          LtrText(
                                            player.tag,
                                            style: ObsidianTypography.mono(fontSize: 10.5, color: ObsidianColors.textSecondary),
                                          ),
                                          if (_prefs.showCreationYear && cosmetics.accountCreationYear != null)
                                            LtrText(
                                              isRtl ? 'از ${cosmetics.accountCreationYear}' : 'Since ${cosmetics.accountCreationYear}',
                                              style: ObsidianTypography.microBadge(locale, color: ObsidianColors.champagneGold),
                                            ),
                                        ],
                                      ),
                                    ),
                                    SvgPicture.asset(AssetRegistry.logoSvg, width: 24, height: 24),
                                  ],
                                ),

                                if (_prefs.showTrophyStats) ...[
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      _StatTile(label: isRtl ? 'کاپ' : 'Trophies', value: _fmt(player.trophies), color: ObsidianColors.champagneGold),
                                      const SizedBox(width: 8),
                                      _StatTile(label: isRtl ? 'اوج' : 'Peak', value: _fmt(player.highestTrophies), color: ObsidianColors.tacticalTeal),
                                      const SizedBox(width: 8),
                                      _StatTile(label: 'P11', value: '${player.power11Count}/${player.ownedBrawlersCount}', color: ObsidianColors.emeraldMint),
                                    ],
                                  ),
                                ],

                                if (_prefs.showClub && (club != null || player.club != null)) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: ObsidianColors.royalSapphire.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(11),
                                      border: Border.all(color: ObsidianColors.royalSapphire.withValues(alpha: 0.35)),
                                    ),
                                    child: Row(
                                      children: [
                                        StarrNetworkImage(
                                          url: club?.badgeUrl ?? player.club?.badgeUrl ?? '',
                                          width: 24,
                                          height: 24,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: LtrText(
                                            club?.name ?? player.club?.name ?? '',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.royalSapphireSoft),
                                          ),
                                        ),
                                        if (club != null)
                                          LtrText(
                                            '${club.memberCount}/30',
                                            style: ObsidianTypography.mono(fontSize: 10.5, color: ObsidianColors.textSecondary),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],

                                if (_prefs.showFame || _prefs.showRanked) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      if (_prefs.showFame && player.fameTier.isNotEmpty)
                                        _MiniChip(text: player.fameTier, color: ObsidianColors.champagneGold),
                                      if (_prefs.showRanked && player.rankedCurrentTier.isNotEmpty)
                                        _MiniChip(text: '${player.rankedCurrentTier} (${player.rankedCurrentElo})', color: ObsidianColors.tacticalTeal),
                                    ],
                                  ),
                                ],

                                if (_prefs.showPrestige) ...[
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      _PrestigeBadgePill(tier: 1, count: prestige.tier1Count),
                                      const SizedBox(width: 6),
                                      _PrestigeBadgePill(tier: 2, count: prestige.tier2Count),
                                      const SizedBox(width: 6),
                                      _PrestigeBadgePill(tier: 3, count: prestige.tier3PlusCount),
                                    ],
                                  ),
                                ],

                                if (_prefs.showSkins) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: ObsidianColors.surfaceInset,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: ObsidianColors.borderInset),
                                    ),
                                    child: Text(
                                      isRtl
                                          ? 'اسکین‌های ثبت‌شده: ${cosmetics.totalSkins}'
                                          : 'Skins Vault: ${cosmetics.totalSkins}',
                                      style: ObsidianTypography.microBadge(locale, color: ObsidianColors.solarAmber),
                                    ),
                                  ),
                                ],

                                if (_prefs.showCosmetics) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    isRtl
                                        ? 'پین: ${cosmetics.pins} • اسپری: ${cosmetics.sprays} • آیکون: ${cosmetics.profileIcons}'
                                        : 'Pins: ${cosmetics.pins} • Sprays: ${cosmetics.sprays} • Icons: ${cosmetics.profileIcons}',
                                    style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textSecondary),
                                  ),
                                ],

                                if (_templateIdx == 1) const SizedBox(height: 84),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    LtrText(
                                      'StarrIQ • v1.3.1',
                                      style: ObsidianTypography.mono(fontSize: 9.5, color: ObsidianColors.textMuted),
                                    ),
                                    LtrText(
                                      '${player.ownedBrawlersCount}/${player.totalBrawlersInGame > 0 ? player.totalBrawlersInGame : player.brawlers.length} Brawlers',
                                      style: ObsidianTypography.mono(fontSize: 9.5, color: ObsidianColors.champagneGold),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Interactive Section Toggles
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
                                color: isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfacePrimary,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: isLight ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.picture_as_pdf_rounded, size: 18, color: ObsidianColors.imperialCrimson),
                                  const SizedBox(width: 7),
                                  Text(
                                    isRtl ? 'خروجی PDF' : 'Export PDF',
                                    style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.groups_rounded, size: 17, color: secondaryInk),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    isRtl ? 'ارسال کلاب (به‌زودی)' : 'Club (Soon)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                                  ),
                                ),
                              ],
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

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: ObsidianColors.surfaceInset,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: ObsidianColors.borderInset),
        ),
        child: Column(
          children: [
            LtrText(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ObsidianTypography.mono(fontSize: 12.5, fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(height: 2),
            Text(label, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: LtrText(text, style: ObsidianTypography.mono(fontSize: 10, color: color)),
    );
  }
}

class _PrestigeBadgePill extends StatelessWidget {
  const _PrestigeBadgePill({required this.tier, required this.count});
  final int tier;
  final int count;

  @override
  Widget build(BuildContext context) {
    final label = tier >= 3 ? 'P3+' : 'P$tier';
    final color = tier >= 3
        ? ObsidianColors.champagneGold
        : tier == 2
            ? ObsidianColors.imperialCrimson
            : ObsidianColors.royalSapphireSoft;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StarrNetworkImage(url: AssetRegistry.prestigeTierBadge(tier), width: 16, height: 16),
            const SizedBox(width: 4),
            LtrText(
              '$label:$count',
              style: ObsidianTypography.mono(fontSize: 10, color: color),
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
    return StarrPressable(
      borderRadius: 10,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: on ? ObsidianColors.champagneGold.withValues(alpha: 0.16) : ObsidianColors.surfaceInset,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: on ? ObsidianColors.champagneGold.withValues(alpha: 0.55) : ObsidianColors.borderInset,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              on ? Icons.check_rounded : Icons.add_rounded,
              size: 13,
              color: on ? ObsidianColors.champagneGold : ObsidianColors.textMuted,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: ObsidianTypography.microBadge(
                locale,
                color: on ? ObsidianColors.champagneGold : ObsidianColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
