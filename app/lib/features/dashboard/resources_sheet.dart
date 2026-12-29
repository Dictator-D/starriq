import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/native/starr_native_bridge.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/ask_coach_sheet.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';
import 'cosmetics_vault_sheet.dart';
import 'shop_analyzer_sheet.dart';

/// Opens the 3-tab Account Vault sheet:
/// Tab 0: Resources (Manual + Screenshot OCR)
/// Tab 1: Cosmetics & Creation Year Vault
/// Tab 2: 2026 Shop Gem ROI Evaluator
Future<void> showResourcesManagerSheet(
  BuildContext context,
  StarrAppState state, {
  int initialTab = 0,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ResourcesManagerSheet(appState: state, initialTab: initialTab),
  );
}

class _ResourcesManagerSheet extends StatefulWidget {
  const _ResourcesManagerSheet({required this.appState, required this.initialTab});

  final StarrAppState appState;
  final int initialTab;

  @override
  State<_ResourcesManagerSheet> createState() => _ResourcesManagerSheetState();
}

class _ResourcesManagerSheetState extends State<_ResourcesManagerSheet> {
  late int _tab;
  late final TextEditingController _coinsCtrl;
  late final TextEditingController _gemsCtrl;
  late final TextEditingController _ppCtrl;
  late final TextEditingController _blingCtrl;
  bool _scanning = false;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 2);
    final r = widget.appState.resources;
    _coinsCtrl = TextEditingController(text: r.coins > 0 ? '${r.coins}' : '');
    _gemsCtrl = TextEditingController(text: r.gems > 0 ? '${r.gems}' : '');
    _ppCtrl = TextEditingController(text: r.powerPoints > 0 ? '${r.powerPoints}' : '');
    _blingCtrl = TextEditingController(text: r.bling > 0 ? '${r.bling}' : '');
  }

  @override
  void dispose() {
    _coinsCtrl.dispose();
    _gemsCtrl.dispose();
    _ppCtrl.dispose();
    _blingCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanScreenshot() async {
    final isRtl = widget.appState.isRtl;
    setState(() {
      _scanning = true;
      _statusMsg = null;
    });
    try {
      final picked = await StarrNativeBridge.instance.pickAndOptimizeScreenshot();
      if (picked == null) {
        if (mounted) setState(() => _scanning = false);
        return;
      }
      final result = await widget.appState.scanResourcesFromScreenshot(picked);
      if (!mounted) return;
      if (result != null) {
        if (result.coins != null) _coinsCtrl.text = '${result.coins}';
        if (result.gems != null) _gemsCtrl.text = '${result.gems}';
        if (result.powerPoints != null) _ppCtrl.text = '${result.powerPoints}';
        if (result.bling != null) _blingCtrl.text = '${result.bling}';
        setState(() {
          _statusMsg = isRtl
              ? 'مقادیر قابل مشاهده از اسکرین‌شات خوانده و ذخیره شدند.'
              : 'Visible balances extracted and saved.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _statusMsg = isRtl
              ? 'خواندن اسکرین‌شات انجام نشد. می‌توانید دستی وارد کنید.'
              : 'Could not read screenshot. You can enter values manually.';
        });
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _saveResources() async {
    final updated = ResourcesModel(
      coins: int.tryParse(_coinsCtrl.text.replaceAll(',', '').trim()) ?? 0,
      gems: int.tryParse(_gemsCtrl.text.replaceAll(',', '').trim()) ?? 0,
      powerPoints: int.tryParse(_ppCtrl.text.replaceAll(',', '').trim()) ?? 0,
      bling: int.tryParse(_blingCtrl.text.replaceAll(',', '').trim()) ?? 0,
    );
    await widget.appState.saveResources(updated);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final isRtl = widget.appState.isRtl;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final surface = isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfaceElevated;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderElevated;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;

    final tabs = [
      isRtl ? 'منابع' : 'Resources',
      isRtl ? 'اسکین و سال' : 'Cosmetics',
      isRtl ? 'فروشگاه ROI' : 'Shop ROI',
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: border)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(99)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.resourcesSheetTitle,
                      style: ObsidianTypography.titleLarge(locale, color: primaryInk).copyWith(fontSize: 18),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: secondaryInk),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: inset,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: List.generate(3, (i) {
                    final active = _tab == i;
                    return Expanded(
                      child: StarrPressable(
                        borderRadius: 9,
                        onTap: () => setState(() => _tab = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: active
                                ? ObsidianColors.champagneGold.withValues(alpha: 0.16)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                            border: active
                                ? Border.all(color: ObsidianColors.champagneGold.withValues(alpha: 0.45))
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            tabs[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ObsidianTypography.microBadge(
                              locale,
                              color: active ? ObsidianColors.champagneGold : secondaryInk,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 14),
              if (_tab == 0) ...[
                Text(
                  l10n.resourcesSubtitle,
                  style: ObsidianTypography.microBadge(locale, color: secondaryInk)
                      .copyWith(fontSize: 12, height: 1.5),
                ),
                const SizedBox(height: 12),
                StarrPressable(
                  borderRadius: 12,
                  onTap: _scanning ? null : _scanScreenshot,
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: inset,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ObsidianColors.tacticalTeal.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_scanning)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ObsidianColors.tacticalTeal,
                            ),
                          )
                        else
                          const Icon(Icons.document_scanner_rounded, size: 18, color: ObsidianColors.tacticalTeal),
                        const SizedBox(width: 8),
                        Text(
                          l10n.resourcesScanScreenshot,
                          style: ObsidianTypography.labelSmall(locale, color: ObsidianColors.tacticalTeal),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_statusMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _statusMsg!,
                    style: ObsidianTypography.microBadge(locale, color: ObsidianColors.champagneGold),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ResourceField(label: l10n.coins, asset: AssetRegistry.coinSvg, controller: _coinsCtrl),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ResourceField(label: l10n.gems, asset: AssetRegistry.gemSvg, controller: _gemsCtrl),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ResourceField(label: l10n.powerPoints, asset: AssetRegistry.powerPointSvg, controller: _ppCtrl),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ResourceField(label: l10n.bling, asset: AssetRegistry.blingSvg, controller: _blingCtrl),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                PrimaryGradientButton(
                  label: l10n.resourcesSave,
                  icon: Icons.check_rounded,
                  backgroundColor: ObsidianColors.champagneGold,
                  onTap: _saveResources,
                ),
                const SizedBox(height: 10),
                StarrPressable(
                  borderRadius: 12,
                  onTap: () {
                    final r = ResourcesModel(
                      coins: int.tryParse(_coinsCtrl.text.replaceAll(',', '').trim()) ?? 0,
                      gems: int.tryParse(_gemsCtrl.text.replaceAll(',', '').trim()) ?? 0,
                      powerPoints: int.tryParse(_ppCtrl.text.replaceAll(',', '').trim()) ?? 0,
                      bling: int.tryParse(_blingCtrl.text.replaceAll(',', '').trim()) ?? 0,
                    );
                    widget.appState.saveResources(r);
                    final parentCtx = Navigator.of(context).context;
                    Navigator.pop(context);
                    showAskCoachSheet(
                      parentCtx,
                      widget.appState,
                      CoachContextEntity(
                        kind: 'resources',
                        title: isRtl ? 'بودجه و منابع اکانت' : 'Account Resources',
                        subtitle: isRtl
                            ? '${StarrFormatters.formatInt(r.coins, isFa: true)} سکه • ${StarrFormatters.formatInt(r.gems, isFa: true)} جم'
                            : '${r.coins} C • ${r.gems} G • ${r.powerPoints} PP',
                        localAsset: AssetRegistry.coinSvg,
                        accentColor: ObsidianColors.champagneGold,
                        contextPrefixFa:
                            'با این منابع واقعی اکانت (سکه: ${r.coins}، جم: ${r.gems}، پاورپوینت: ${r.powerPoints}، بلینگ: ${r.bling}):',
                        contextPrefixEn:
                            'With my recorded resources (Coins: ${r.coins}, Gems: ${r.gems}, PP: ${r.powerPoints}, Bling: ${r.bling}):',
                        suggestionsFa: const [
                          'بهترین برنامه آپگرید تا لول ۱۱ با این بودجه چیه؟',
                          'اول گجت و استار پاور بخرم یا لول آپ کنم؟',
                          'این جم‌ها رو برای چه آفری نگه دارم؟',
                        ],
                        suggestionsEn: const [
                          'Optimal upgrade plan to Level 11 with this budget?',
                          'Should I buy Gadgets/SPs or level up first?',
                          'What shop offer should I save these gems for?',
                        ],
                      ),
                    );
                  },
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: inset,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          AssetRegistry.coachSvg,
                          width: 17,
                          height: 17,
                          colorFilter: const ColorFilter.mode(ObsidianColors.champagneGold, BlendMode.srcIn),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.resourcesAnalyzeWithCoach,
                          style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (_tab == 1)
                CosmeticsVaultTab(appState: widget.appState)
              else
                ShopAnalyzerTab(appState: widget.appState),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResourceField extends StatelessWidget {
  const _ResourceField({
    required this.label,
    required this.asset,
    required this.controller,
  });

  final String label;
  final String asset;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: inset,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(asset, width: 16, height: 16),
              const SizedBox(width: 6),
              Text(label, style: ObsidianTypography.microBadge(locale, color: secondaryInk)),
            ],
          ),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            style: ObsidianTypography.mono(fontSize: 15, color: primaryInk),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: '—',
              hintStyle: TextStyle(color: ObsidianColors.textMuted),
              contentPadding: EdgeInsets.only(top: 6, bottom: 2),
            ),
          ),
        ],
      ),
    );
  }
}
