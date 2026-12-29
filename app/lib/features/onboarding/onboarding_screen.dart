import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../core/widgets/visual_guides.dart';
import '../../data/repositories/starriq_repository.dart';

/// Clean v1.3.1 Player Tag onboarding & Account Restoration screen.
/// Zero Demo Login buttons, zero prefilled/hardcoded player tags, zero emojis.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final TextEditingController _tagController = TextEditingController();
  Timer? _lookupDebounce;
  String? _errorText;
  bool _replacedO = false;
  bool _lookingUp = false;
  RecoveryProfileSummary? _recoveryPreview;

  @override
  void initState() {
    super.initState();
    _tagController.addListener(_onTagChanged);
  }

  @override
  void dispose() {
    _lookupDebounce?.cancel();
    _tagController.removeListener(_onTagChanged);
    _tagController.dispose();
    super.dispose();
  }

  void _onTagChanged() {
    final raw = _tagController.text;
    final hasO = raw.toUpperCase().contains('O');
    final normalized = StarrIqRepository.sanitizeTag(raw);
    if (raw != normalized) {
      _tagController.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
    }
    if (mounted) {
      setState(() {
        _replacedO = hasO;
        _errorText = null;
        if (_recoveryPreview != null &&
            StarrIqRepository.sanitizeTag(_recoveryPreview!.playerTag) != normalized) {
          _recoveryPreview = null;
        }
      });
    }
    _lookupDebounce?.cancel();
    if (StarrIqRepository.isValidTag(normalized) && normalized.length >= 6) {
      _lookupDebounce = Timer(const Duration(milliseconds: 520), () {
        _previewAccount(normalized);
      });
    }
  }

  Future<void> _previewAccount(String normalized) async {
    if (!widget.appState.repository.hasConfiguredWorker) return;
    if (mounted) setState(() => _lookingUp = true);
    final found = await widget.appState.lookupRecovery(normalized);
    if (!mounted) return;
    if (StarrIqRepository.sanitizeTag(_tagController.text) != normalized) {
      setState(() => _lookingUp = false);
      return;
    }
    setState(() {
      _lookingUp = false;
      _recoveryPreview = found;
    });
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text?.trim() ?? '';
    if (raw.isEmpty) return;
    HapticFeedback.selectionClick();
    final normalized = StarrIqRepository.sanitizeTag(raw);
    _tagController.value = TextEditingValue(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
    );
  }

  bool get _isValid => StarrIqRepository.isValidTag(_tagController.text);

  Future<void> _submit() async {
    if (!_isValid) {
      setState(
        () => _errorText = widget.appState.isRtl
            ? 'فرمت پلیر آیدی معتبر نیست.'
            : 'Invalid Player Tag format.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final err = await widget.appState.connectWithTag(_tagController.text);
    if (err != null && mounted) {
      setState(() => _errorText = err);
    }
  }

  String _fmt(int n) => n.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final gold = isLight ? ObsidianColors.lightGold : ObsidianColors.champagneGold;
    final teal = isLight ? ObsidianColors.lightTeal : ObsidianColors.tacticalTeal;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;

    return Scaffold(
      body: ObsidianCanvas(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: StarrPressable(
                    borderRadius: 10,
                    onTap: () => state.toggleLocale(),
                    child: Container(
                      width: 56,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfacePrimary,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: isLight ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle),
                      ),
                      alignment: Alignment.center,
                      child: LtrText(
                        state.isRtl ? 'EN' : 'FA',
                        style: ObsidianTypography.mono(fontSize: 11.5, color: gold),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 36),
                        Center(
                          child: Container(
                            width: 80,
                            height: 80,
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfacePrimary,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: gold.withValues(alpha: 0.35), width: 1.2),
                            ),
                            child: SvgPicture.asset('assets/icons/starriq_logo.svg'),
                          ),
                        ),
                        const SizedBox(height: 20),
                        LtrText(
                          l10n.appTitle,
                          textAlign: TextAlign.center,
                          style: ObsidianTypography.displayHero(locale, color: primaryInk),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.onboardingHeadline,
                          textAlign: TextAlign.center,
                          style: ObsidianTypography.titleLarge(locale, color: primaryInk),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            l10n.onboardingSubtitle,
                            textAlign: TextAlign.center,
                            style: ObsidianTypography.bodyMedium(locale, color: secondaryInk),
                          ),
                        ),
                        const SizedBox(height: 24),
                        GlassCard(
                          borderRadius: 22,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                height: 54,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                decoration: BoxDecoration(
                                  color: inset,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _errorText != null
                                        ? ObsidianColors.imperialCrimson
                                        : _isValid
                                            ? ObsidianColors.emeraldMint
                                            : (isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset),
                                    width: 1.2,
                                  ),
                                ),
                                child: Row(
                                  textDirection: TextDirection.ltr,
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: gold.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: gold.withValues(alpha: 0.3)),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        '#',
                                        style: ObsidianTypography.mono(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: gold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextField(
                                        controller: _tagController,
                                        textDirection: TextDirection.ltr,
                                        textCapitalization: TextCapitalization.characters,
                                        inputFormatters: [LengthLimitingTextInputFormatter(12)],
                                        onSubmitted: (_) => _submit(),
                                        style: ObsidianTypography.mono(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.1,
                                          color: primaryInk,
                                        ),
                                        decoration: InputDecoration(
                                          border: InputBorder.none,
                                          hintText: l10n.playerTagPlaceholder,
                                          hintStyle: ObsidianTypography.bodyMedium(
                                            locale,
                                            color: ObsidianColors.textMuted,
                                          ).copyWith(fontSize: 12.5),
                                        ),
                                      ),
                                    ),
                                    if (_lookingUp)
                                      SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: gold,
                                        ),
                                      )
                                    else if (_isValid)
                                      const Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 6),
                                        child: Icon(
                                          Icons.check_circle_rounded,
                                          size: 20,
                                          color: ObsidianColors.emeraldMint,
                                        ),
                                      )
                                    else
                                      IconButton(
                                        tooltip: l10n.pasteTag,
                                        icon: const Icon(
                                          Icons.content_paste_rounded,
                                          size: 18,
                                          color: ObsidianColors.textMuted,
                                        ),
                                        onPressed: _pasteFromClipboard,
                                      ),
                                  ],
                                ),
                              ),
                              if (_replacedO) ...[
                                const SizedBox(height: 8),
                                Text(
                                  state.isRtl
                                      ? 'حرف O به‌صورت خودکار به عدد 0 تبدیل شد.'
                                      : 'Letter O was automatically converted to digit 0.',
                                  style: ObsidianTypography.microBadge(locale, color: gold),
                                ),
                              ],
                              if (_errorText != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _errorText!,
                                  style: ObsidianTypography.labelSmall(
                                    locale,
                                    color: ObsidianColors.imperialCrimson,
                                  ),
                                ),
                              ],

                              // Account Restoration / Preview Card
                              if (_recoveryPreview != null) ...[
                                const SizedBox(height: 14),
                                _AccountRestoreCard(
                                  profile: _recoveryPreview!,
                                  isRtl: state.isRtl,
                                  formattedTrophies: _fmt(_recoveryPreview!.trophies),
                                ),
                              ],

                              const SizedBox(height: 16),
                              PrimaryGradientButton(
                                height: 50,
                                label: _recoveryPreview != null
                                    ? (state.isRtl ? 'بازیابی و ورود به اکانت' : 'Restore & Enter Account')
                                    : l10n.connectAccount,
                                icon: _recoveryPreview != null ? Icons.restore_rounded : Icons.bolt_rounded,
                                backgroundColor: ObsidianColors.champagneGold,
                                isLoading: state.isSyncing,
                                onTap: _submit,
                              ),
                              const SizedBox(height: 12),
                              StarrPressable(
                                borderRadius: 12,
                                onTap: () => showPlayerTagGuideSheet(context, isRtl: state.isRtl),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: inset,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      guideIconBadge(size: 18),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          state.isRtl
                                              ? 'پلیر آیدی را از کجا پیدا کنم؟ (راهنمای تصویری)'
                                              : 'Where is my Player Tag? (Visual Guide)',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: ObsidianTypography.microBadge(locale, color: teal),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (state.isSyncing) ...[
                          const SizedBox(height: 16),
                          GlassCard(
                            borderRadius: 16,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Column(
                              children: [
                                _SyncStepRow(
                                  label: l10n.syncStepProfile,
                                  active: state.syncStepIndex == 0,
                                  done: state.syncStepIndex > 0,
                                ),
                                const SizedBox(height: 8),
                                _SyncStepRow(
                                  label: l10n.syncStepRoster,
                                  active: state.syncStepIndex == 1,
                                  done: state.syncStepIndex > 1,
                                ),
                                const SizedBox(height: 8),
                                _SyncStepRow(
                                  label: l10n.syncStepCoach,
                                  active: state.syncStepIndex == 2,
                                  done: state.syncStepIndex > 2,
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountRestoreCard extends StatelessWidget {
  const _AccountRestoreCard({
    required this.profile,
    required this.isRtl,
    required this.formattedTrophies,
  });

  final RecoveryProfileSummary profile;
  final bool isRtl;
  final String formattedTrophies;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final badgeText = switch (profile.source) {
      'supabase' => (isRtl ? 'پروفایل ذخیره‌شده آماده بازیابی' : 'Saved Account Ready to Restore'),
      'edge_backup' => (isRtl ? 'نسخه پشتیبان شناسایی شد' : 'Backup Profile Found'),
      _ => (isRtl ? 'پروفایل زنده شناسایی شد' : 'Live Account Verified'),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ObsidianColors.emeraldMint.withValues(alpha: isLight ? 0.08 : 0.11),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ObsidianColors.emeraldMint.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_user_rounded, size: 14, color: ObsidianColors.emeraldMint),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  badgeText,
                  style: ObsidianTypography.microBadge(locale, color: ObsidianColors.emeraldMint),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ObsidianColors.champagneGold, width: 1.5),
                ),
                child: ClipOval(
                  child: StarrNetworkImage(
                    url: profile.avatarUrl,
                    width: 42,
                    height: 42,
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
                      profile.playerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ObsidianTypography.titleMedium(locale, color: primaryInk),
                    ),
                    const SizedBox(height: 2),
                    LtrText(
                      profile.clubName != null && profile.clubName!.isNotEmpty
                          ? '${profile.playerTag}  •  ${profile.clubName}'
                          : profile.playerTag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ObsidianTypography.mono(fontSize: 10.5, color: secondaryInk),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset('assets/icons/trophy.svg', width: 14, height: 14),
                      const SizedBox(width: 4),
                      LtrText(
                        formattedTrophies,
                        style: ObsidianTypography.mono(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isLight ? ObsidianColors.lightGold : ObsidianColors.champagneGold,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    isRtl ? 'کاپ فعلی' : 'Trophies',
                    style: ObsidianTypography.microBadge(locale, color: secondaryInk).copyWith(fontSize: 9.5),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SyncStepRow extends StatelessWidget {
  const _SyncStepRow({
    required this.label,
    required this.active,
    required this.done,
  });

  final String label;
  final bool active;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final color = done
        ? ObsidianColors.emeraldMint
        : active
            ? ObsidianColors.champagneGold
            : ObsidianColors.textMuted;
    return Row(
      children: [
        Icon(
          done
              ? Icons.check_circle_rounded
              : active
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
          size: 16,
          color: color,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(label, style: ObsidianTypography.labelSmall(locale, color: color)),
        ),
      ],
    );
  }
}
