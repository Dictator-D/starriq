import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/assets/asset_registry.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/ask_coach_sheet.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/repositories/progression_data.dart';

/// Deterministic 2026 Shop Gem ROI Offer Evaluator tab inside Resources Manager Sheet.
class ShopAnalyzerTab extends StatefulWidget {
  const ShopAnalyzerTab({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<ShopAnalyzerTab> createState() => _ShopAnalyzerTabState();
}

class _ShopAnalyzerTabState extends State<ShopAnalyzerTab> {
  final TextEditingController _priceCtrl = TextEditingController(text: '79');
  final TextEditingController _coinsCtrl = TextEditingController();
  final TextEditingController _ppCtrl = TextEditingController();
  final TextEditingController _blingCtrl = TextEditingController();
  final TextEditingController _creditsCtrl = TextEditingController();
  final TextEditingController _hcCtrl = TextEditingController(text: '1');
  final TextEditingController _buffieCtrl = TextEditingController();
  final TextEditingController _legDropCtrl = TextEditingController();
  final TextEditingController _chaosDropCtrl = TextEditingController();

  @override
  void dispose() {
    for (final c in [_priceCtrl, _coinsCtrl, _ppCtrl, _blingCtrl, _creditsCtrl, _hcCtrl, _buffieCtrl, _legDropCtrl, _chaosDropCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  int _i(TextEditingController c) => int.tryParse(c.text.replaceAll(',', '').trim()) ?? 0;

  ShopOfferVerdict _evaluate() {
    return ProgressionData.evaluateShopOffer(
      priceGems: (double.tryParse(_priceCtrl.text.trim()) ?? 79).clamp(1, 99999),
      coins: _i(_coinsCtrl),
      powerPoints: _i(_ppCtrl),
      bling: _i(_blingCtrl),
      credits: _i(_creditsCtrl),
      hypercharges: _i(_hcCtrl),
      buffies: _i(_buffieCtrl),
      legendaryDrops: _i(_legDropCtrl),
      chaosDrops: _i(_chaosDropCtrl),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isRtl = widget.appState.isRtl;
    final verdict = _evaluate();
    final color = verdict.verdictCode == 'GREAT_VALUE'
        ? ObsidianColors.emeraldMint
        : verdict.verdictCode == 'FAIR_VALUE'
            ? ObsidianColors.solarAmber
            : ObsidianColors.imperialCrimson;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FieldRow(
          items: [
            (isRtl ? 'قیمت آفر (جم)' : 'Offer Price (Gems)', _priceCtrl, '79'),
            (isRtl ? 'سکه' : 'Coins', _coinsCtrl, '0'),
          ],
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 8),
        _FieldRow(
          items: [
            (isRtl ? 'پاورپوینت' : 'Power Points', _ppCtrl, '0'),
            (isRtl ? 'بلینگ' : 'Bling', _blingCtrl, '0'),
          ],
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 8),
        _FieldRow(
          items: [
            (isRtl ? 'کردیت' : 'Credits', _creditsCtrl, '0'),
            (isRtl ? 'هایپرشارژ' : 'Hypercharge', _hcCtrl, '0'),
          ],
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 8),
        _FieldRow(
          items: [
            (isRtl ? 'بافی (Buffie)' : 'Buffie', _buffieCtrl, '0'),
            (isRtl ? 'دراپ افسانه‌ای' : 'Legendary Drop', _legDropCtrl, '0'),
          ],
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 8),
        _FieldRow(
          items: [
            (isRtl ? 'کیوس دراپ' : 'Chaos Drop', _chaosDropCtrl, '0'),
          ],
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              SvgPicture.asset(AssetRegistry.gemSvg, width: 28, height: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRtl ? verdict.verdictFa : verdict.verdictEn,
                      style: ObsidianTypography.titleMedium(locale, color: color).copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    LtrText(
                      '${verdict.totalGemValue}G / ${verdict.effectivePriceGems.toInt()}G  •  ${verdict.valueMultiplier}x',
                      style: ObsidianTypography.mono(fontSize: 12, color: color),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PrimaryGradientButton(
          label: isRtl ? 'ارسال آفر به مربی StarrIQ' : 'Ask Coach About Offer',
          backgroundColor: ObsidianColors.tacticalTeal,
          onTap: () {
            final parentCtx = Navigator.of(context).context;
            Navigator.pop(context);
            showAskCoachSheet(
              parentCtx,
              widget.appState,
              CoachContextEntity(
                kind: 'shop_roi',
                title: isRtl ? verdict.verdictFa : verdict.verdictEn,
                subtitle: '${verdict.effectivePriceGems.toInt()}G • ${verdict.valueMultiplier}x',
                localAsset: AssetRegistry.gemSvg,
                accentColor: color,
                contextPrefixFa:
                    'درباره آفر فروشگاه (${verdict.effectivePriceGems.toInt()} جم، محتوا: ${verdict.itemsSummary.join(", ")}، ارزش ${verdict.valueMultiplier}x):',
                contextPrefixEn:
                    'About this shop offer (${verdict.effectivePriceGems.toInt()} Gems for ${verdict.itemsSummary.join(", ")}, ${verdict.valueMultiplier}x value):',
                suggestionsFa: const [
                  'با وضعیت اکانت من این آفر رو بخرم یا رد کنم؟',
                  'این آفر از براول پس یا هایپرشارژ بهتره؟',
                  'اگر این رو نگیرم جم‌هام رو کجا خرج کنم؟',
                ],
                suggestionsEn: const [
                  'Should my account buy or skip this offer?',
                  'Is this better value than Brawl Pass or Hypercharge?',
                  'Where else should I spend these gems?',
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.items, required this.onChanged});

  final List<(String, TextEditingController, String)> items;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;

    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: inset,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    items[i].$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ObsidianTypography.microBadge(locale, color: secondaryInk).copyWith(fontSize: 10),
                  ),
                  TextField(
                    controller: items[i].$2,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    onChanged: (_) => onChanged(),
                    style: ObsidianTypography.mono(fontSize: 14, color: primaryInk),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: items[i].$3,
                      hintStyle: const TextStyle(color: ObsidianColors.textMuted),
                      contentPadding: const EdgeInsets.only(top: 4, bottom: 2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
