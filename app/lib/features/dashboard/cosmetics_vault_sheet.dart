import 'package:flutter/material.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/repositories/cosmetics_store.dart';

/// User-synced Cosmetics & Skins Vault tab inside Resources Manager Sheet.
/// Clearly labeled as user-recorded (never fabricated from official API).
class CosmeticsVaultTab extends StatefulWidget {
  const CosmeticsVaultTab({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<CosmeticsVaultTab> createState() => _CosmeticsVaultTabState();
}

class _CosmeticsVaultTabState extends State<CosmeticsVaultTab> {
  late final TextEditingController _rare;
  late final TextEditingController _sr;
  late final TextEditingController _epic;
  late final TextEditingController _mythic;
  late final TextEditingController _leg;
  late final TextEditingController _hc;
  late final TextEditingController _sprays;
  late final TextEditingController _pins;
  late final TextEditingController _icons;
  late final TextEditingController _year;

  @override
  void initState() {
    super.initState();
    final c = widget.appState.cosmetics;
    String s(int v) => v > 0 ? '$v' : '';
    _rare = TextEditingController(text: s(c.rareSkins));
    _sr = TextEditingController(text: s(c.superRareSkins));
    _epic = TextEditingController(text: s(c.epicSkins));
    _mythic = TextEditingController(text: s(c.mythicSkins));
    _leg = TextEditingController(text: s(c.legendarySkins));
    _hc = TextEditingController(text: s(c.hyperchargeSkins));
    _sprays = TextEditingController(text: s(c.sprays));
    _pins = TextEditingController(text: s(c.pins));
    _icons = TextEditingController(text: s(c.profileIcons));
    _year = TextEditingController(text: c.accountCreationYear?.toString() ?? '');
  }

  @override
  void dispose() {
    for (final c in [_rare, _sr, _epic, _mythic, _leg, _hc, _sprays, _pins, _icons, _year]) {
      c.dispose();
    }
    super.dispose();
  }

  int _i(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  Future<void> _save() async {
    final yr = int.tryParse(_year.text.trim());
    final validYear = (yr != null && yr >= 2017 && yr <= 2030) ? yr : null;
    await widget.appState.saveCosmetics(
      CosmeticsVaultModel(
        rareSkins: _i(_rare),
        superRareSkins: _i(_sr),
        epicSkins: _i(_epic),
        mythicSkins: _i(_mythic),
        legendarySkins: _i(_leg),
        hyperchargeSkins: _i(_hc),
        sprays: _i(_sprays),
        pins: _i(_pins),
        profileIcons: _i(_icons),
        accountCreationYear: validYear,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isRtl = widget.appState.isRtl;
    final secondaryInk = Theme.of(context).brightness == Brightness.light
        ? ObsidianColors.lightInkSecondary
        : ObsidianColors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: ObsidianColors.solarAmber.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: ObsidianColors.solarAmber.withValues(alpha: 0.3)),
          ),
          child: Text(
            isRtl
                ? 'منبع داده: ثبت‌شده توسط شما (سرور رسمی موجودی اسکین و سال ساخت را ارسال نمی‌کند).'
                : 'Provenance: User-synced local Vault (official server does not expose cosmetics or creation year).',
            style: ObsidianTypography.microBadge(locale, color: ObsidianColors.solarAmber),
          ),
        ),
        const SizedBox(height: 10),
        _MiniField(
          label: isRtl ? 'سال ساخت اکانت (۲۰۱۷ تا ۲۰۲۶)' : 'Account Creation Year',
          ctrl: _year,
          hint: '2022',
        ),
        const SizedBox(height: 10),
        Text(
          isRtl ? 'اسکین‌ها' : 'Skins',
          style: ObsidianTypography.labelSmall(locale, color: secondaryInk),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: _MiniField(label: isRtl ? 'Rare (29G)' : 'Rare', ctrl: _rare)),
          const SizedBox(width: 8),
          Expanded(child: _MiniField(label: isRtl ? 'Super Rare' : 'Super Rare', ctrl: _sr)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _MiniField(label: isRtl ? 'Epic (149G)' : 'Epic', ctrl: _epic)),
          const SizedBox(width: 8),
          Expanded(child: _MiniField(label: isRtl ? 'Mythic (199G)' : 'Mythic', ctrl: _mythic)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _MiniField(label: isRtl ? 'Legendary (299G)' : 'Legendary', ctrl: _leg)),
          const SizedBox(width: 8),
          Expanded(child: _MiniField(label: isRtl ? 'HC Skin (499G)' : 'HC Skin', ctrl: _hc)),
        ]),
        const SizedBox(height: 10),
        Text(
          isRtl ? 'کازمتیک‌ها' : 'Cosmetics',
          style: ObsidianTypography.labelSmall(locale, color: secondaryInk),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: _MiniField(label: isRtl ? 'پین' : 'Pins', ctrl: _pins)),
          const SizedBox(width: 8),
          Expanded(child: _MiniField(label: isRtl ? 'اسپری' : 'Sprays', ctrl: _sprays)),
          const SizedBox(width: 8),
          Expanded(child: _MiniField(label: isRtl ? 'آیکون' : 'Icons', ctrl: _icons)),
        ]),
        const SizedBox(height: 14),
        StarrPressable(
          borderRadius: 14,
          onTap: _save,
          child: PrimaryGradientButton(
            label: isRtl ? 'ذخیره گنجینه اسکین و پروفایل' : 'Save Cosmetics Vault',
            icon: Icons.check_rounded,
            backgroundColor: ObsidianColors.champagneGold,
            onTap: _save,
          ),
        ),
      ],
    );
  }
}

class _MiniField extends StatelessWidget {
  const _MiniField({required this.label, required this.ctrl, this.hint = '0'});

  final String label;
  final TextEditingController ctrl;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: inset,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LtrText(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ObsidianTypography.microBadge(locale, color: secondaryInk).copyWith(fontSize: 10),
          ),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            style: ObsidianTypography.mono(fontSize: 14, color: primaryInk),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: hint,
              hintStyle: const TextStyle(color: ObsidianColors.textMuted),
              contentPadding: const EdgeInsets.only(top: 4, bottom: 2),
            ),
          ),
        ],
      ),
    );
  }
}
