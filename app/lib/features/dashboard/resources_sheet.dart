import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/native/starr_native_bridge.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';

/// Opens the Account Resources Manager bottom sheet (Manual Entry + Screenshot OCR).
/// Never displays fabricated default values.
Future<void> showResourcesManagerSheet(
  BuildContext context,
  StarrAppState state,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ResourcesManagerSheet(appState: state),
  );
}

class _ResourcesManagerSheet extends StatefulWidget {
  const _ResourcesManagerSheet({required this.appState});
  final StarrAppState appState;

  @override
  State<_ResourcesManagerSheet> createState() => _ResourcesManagerSheetState();
}

class _ResourcesManagerSheetState extends State<_ResourcesManagerSheet> {
  late final TextEditingController _coinsCtrl;
  late final TextEditingController _gemsCtrl;
  late final TextEditingController _ppCtrl;
  late final TextEditingController _blingCtrl;
  bool _scanning = false;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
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

  Future<void> _save() async {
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
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: Container(
        decoration: const BoxDecoration(
          color: ObsidianColors.surfaceLevel1,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: ObsidianColors.borderHighlight),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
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
                    color: ObsidianColors.borderHighlight,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.resourcesSheetTitle,
                      style: ObsidianTypography.titleLarge(locale).copyWith(fontSize: 18),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: ObsidianColors.textSecondary),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Text(
                l10n.resourcesSubtitle,
                style: ObsidianTypography.microBadge(
                  locale,
                  color: ObsidianColors.textSecondary,
                ).copyWith(fontSize: 12, height: 1.5),
              ),
              const SizedBox(height: 14),
              StarrPressable(
                borderRadius: 12,
                onTap: _scanning ? null : _scanScreenshot,
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: ObsidianColors.surfaceLevel2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ObsidianColors.matteCyan.withValues(alpha: 0.4)),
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
                            color: ObsidianColors.matteCyan,
                          ),
                        )
                      else
                        const Icon(
                          Icons.document_scanner_rounded,
                          size: 18,
                          color: ObsidianColors.matteCyan,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.resourcesScanScreenshot,
                        style: ObsidianTypography.labelSmall(
                          locale,
                          color: ObsidianColors.matteCyan,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_statusMsg != null) ...[
                const SizedBox(height: 8),
                Text(
                  _statusMsg!,
                  style: ObsidianTypography.microBadge(
                    locale,
                    color: ObsidianColors.matteGold,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ResourceField(
                      label: l10n.coins,
                      asset: 'assets/icons/coin.svg',
                      controller: _coinsCtrl,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ResourceField(
                      label: l10n.gems,
                      asset: 'assets/icons/gem.svg',
                      controller: _gemsCtrl,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _ResourceField(
                      label: l10n.powerPoints,
                      asset: 'assets/icons/power_point.svg',
                      controller: _ppCtrl,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ResourceField(
                      label: l10n.bling,
                      asset: 'assets/icons/bling.svg',
                      controller: _blingCtrl,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              PrimaryGradientButton(
                label: l10n.resourcesSave,
                icon: Icons.check_rounded,
                backgroundColor: ObsidianColors.matteGold,
                onTap: _save,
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
                  Navigator.pop(context);
                  widget.appState.openAiCoachWithPrompt(
                    prompt: isRtl
                        ? 'با این منابع (سکه: ${r.coins}، جم: ${r.gems}، پاورپوینت: ${r.powerPoints}، بلینگ: ${r.bling}) بهترین برنامه آپگرید اکانت من چیه؟'
                        : 'With my recorded resources (Coins: ${r.coins}, Gems: ${r.gems}, PP: ${r.powerPoints}, Bling: ${r.bling}), what is my optimal upgrade budget plan?',
                  );
                },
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
                      SvgPicture.asset(
                        'assets/icons/starriq_coach.svg',
                        width: 17,
                        height: 17,
                        colorFilter: const ColorFilter.mode(
                          ObsidianColors.matteGold,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.resourcesAnalyzeWithCoach,
                        style: ObsidianTypography.labelSmall(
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ObsidianColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(asset, width: 16, height: 16),
              const SizedBox(width: 6),
              Text(
                label,
                style: ObsidianTypography.microBadge(
                  locale,
                  color: ObsidianColors.textSecondary,
                ),
              ),
            ],
          ),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            style: ObsidianTypography.mono(
              fontSize: 15,
              color: ObsidianColors.textPrimary,
            ),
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
