import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/repositories/starriq_repository.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.appState});

  final StarrAppState appState;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final TextEditingController _tagController = TextEditingController();
  String? _errorText;
  bool _replacedO = false;

  @override
  void initState() {
    super.initState();
    _tagController.addListener(_onTagChanged);
  }

  @override
  void dispose() {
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
      });
    }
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = widget.appState;

    return Scaffold(
      body: ObsidianCanvas(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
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
                      height: 34,
                      decoration: BoxDecoration(
                        color: ObsidianColors.surfaceLevel1,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: ObsidianColors.borderSubtle),
                      ),
                      alignment: Alignment.center,
                      child: LtrText(
                        state.isRtl ? 'EN' : 'FA',
                        style: ObsidianTypography.mono(
                          fontSize: 11.5,
                          color: ObsidianColors.matteGold,
                        ),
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
                        const SizedBox(height: 38),
                        Center(
                          child: Container(
                            width: 78,
                            height: 78,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: ObsidianColors.surfaceLevel1,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: ObsidianColors.borderHighlight),
                            ),
                            child: SvgPicture.asset(
                              'assets/icons/starriq_logo.svg',
                              width: 50,
                              height: 50,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        LtrText(
                          l10n.appTitle,
                          textAlign: TextAlign.center,
                          style: ObsidianTypography.displayHero(locale),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.onboardingHeadline,
                          textAlign: TextAlign.center,
                          style: ObsidianTypography.titleLarge(locale).copyWith(
                            fontSize: 20,
                            color: ObsidianColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            l10n.onboardingSubtitle,
                            textAlign: TextAlign.center,
                            style: ObsidianTypography.bodyMedium(
                              locale,
                              color: ObsidianColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        Container(
                          height: 54,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: ObsidianColors.surfaceLevel2,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _errorText != null
                                  ? ObsidianColors.softRed
                                  : _isValid
                                      ? ObsidianColors.matteGreen
                                      : ObsidianColors.borderHighlight,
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
                                  color: ObsidianColors.canvasPrimary,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: ObsidianColors.borderSubtle),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '#',
                                  style: ObsidianTypography.mono(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: ObsidianColors.matteGold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _tagController,
                                  textDirection: TextDirection.ltr,
                                  textCapitalization: TextCapitalization.characters,
                                  inputFormatters: [
                                    LengthLimitingTextInputFormatter(12),
                                  ],
                                  onSubmitted: (_) => _submit(),
                                  style: ObsidianTypography.mono(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.1,
                                    color: ObsidianColors.textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    hintText: l10n.playerTagPlaceholder,
                                    hintStyle: ObsidianTypography.bodyMedium(
                                      locale,
                                      color: ObsidianColors.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                              if (_isValid)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 20,
                                  color: ObsidianColors.matteGreen,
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
                            style: ObsidianTypography.microBadge(
                              locale,
                              color: ObsidianColors.matteGold,
                            ),
                          ),
                        ],
                        if (_errorText != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _errorText!,
                            style: ObsidianTypography.labelSmall(
                              locale,
                              color: ObsidianColors.softRed,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        PrimaryGradientButton(
                          height: 48,
                          label: l10n.connectAccount,
                          icon: Icons.bolt_rounded,
                          backgroundColor: ObsidianColors.matteCyan,
                          isLoading: state.isSyncing,
                          onTap: _submit,
                        ),
                        if (state.isSyncing) ...[
                          const SizedBox(height: 16),
                          GlassCard(
                            borderRadius: 14,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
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
                        const SizedBox(height: 14),
                        StarrPressable(
                          borderRadius: 10,
                          onTap: state.isSyncing
                              ? null
                              : () => state.enterDemoMode(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.visibility_outlined,
                                  size: 16,
                                  color: ObsidianColors.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    l10n.previewDemoMode,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ObsidianTypography.labelSmall(
                                      locale,
                                      color: ObsidianColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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
        ? ObsidianColors.matteGreen
        : active
            ? ObsidianColors.matteGold
            : ObsidianColors.textMuted;
    return Row(
      children: [
        Icon(
          done
              ? Icons.check_circle_rounded
              : active
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
          size: 15,
          color: color,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            label,
            style: ObsidianTypography.labelSmall(locale, color: color),
          ),
        ),
      ],
    );
  }
}
