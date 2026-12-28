import 'dart:math' as math;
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

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final TextEditingController _tagController = TextEditingController();
  late final AnimationController _particlesController;
  late final AnimationController _breathController;
  String? _errorText;
  bool _replacedO = false;

  @override
  void initState() {
    super.initState();
    _particlesController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    )..repeat();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    _tagController.addListener(_onTagChanged);
  }

  @override
  void dispose() {
    _tagController.removeListener(_onTagChanged);
    _tagController.dispose();
    _particlesController.dispose();
    _breathController.dispose();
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
    final l10n = AppLocalizations.of(context);
    if (!_isValid) {
      setState(() => _errorText = l10n.playerTagInvalid);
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
        child: Stack(
          children: [
            // Subtle 20-node ambient drifting geometric mesh (zero battery drain)
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _particlesController,
                  builder: (_, __) => CustomPaint(
                    painter: _ParticlesPainter(t: _particlesController.value),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: StarrPressable(
                        borderRadius: 12,
                        onTap: () => state.toggleLocale(),
                        child: GlassCard(
                          width: 68,
                          height: 36,
                          borderRadius: 12,
                          padding: EdgeInsets.zero,
                          child: Center(
                            child: Text(
                              state.isRtl ? 'EN' : 'FA',
                              textDirection: TextDirection.ltr,
                              style: ObsidianTypography.mono(
                                fontSize: 12,
                                color: ObsidianColors.starrCyan,
                              ),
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
                            const SizedBox(height: 28),
                            // Center-top 88x88 breathing StarrIQ emblem
                            Center(
                              child: AnimatedBuilder(
                                animation: _breathController,
                                builder: (_, child) {
                                  final glow = 0.22 + (_breathController.value * 0.22);
                                  final scale = 0.98 + (_breathController.value * 0.04);
                                  return Transform.scale(
                                    scale: scale,
                                    child: Container(
                                      width: 88,
                                      height: 88,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(24),
                                        boxShadow: [
                                          BoxShadow(
                                            color: ObsidianColors.starrCyan
                                                .withValues(alpha: glow),
                                            blurRadius: 34,
                                            spreadRadius: 2,
                                          ),
                                          BoxShadow(
                                            color: ObsidianColors.solarGold
                                                .withValues(alpha: glow * 0.45),
                                            blurRadius: 28,
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: child,
                                    ),
                                  );
                                },
                                child: SvgPicture.asset(
                                  'assets/icons/starriq_logo.svg',
                                  width: 88,
                                  height: 88,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              l10n.appName,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.ltr,
                              style: ObsidianTypography.displayHero(locale).copyWith(
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.onboardingHeadline,
                              textAlign: TextAlign.center,
                              style: ObsidianTypography.titleLarge(locale).copyWith(
                                fontSize: 24,
                                color: ObsidianColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                l10n.onboardingSubtitle,
                                textAlign: TextAlign.center,
                                style: ObsidianTypography.bodyMedium(
                                  locale,
                                  color: ObsidianColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            // Custom Tag Input Container (height 58, radius 16, # badge box 40x40)
                            Container(
                              height: 58,
                              padding: const EdgeInsets.symmetric(horizontal: 9),
                              decoration: BoxDecoration(
                                color: ObsidianColors.inputGlassFill,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: _errorText != null
                                      ? ObsidianColors.dangerRed
                                      : _isValid
                                          ? ObsidianColors.gemGreen
                                          : ObsidianColors.starrCyan,
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (_isValid
                                            ? ObsidianColors.gemGreen
                                            : ObsidianColors.starrCyan)
                                        .withValues(alpha: 0.14),
                                    blurRadius: 16,
                                  ),
                                ],
                              ),
                              child: Row(
                                textDirection: TextDirection.ltr,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: ObsidianColors.starrCyan
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '#',
                                      style: ObsidianTypography.mono(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: ObsidianColors.starrCyan,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: _tagController,
                                      textDirection: TextDirection.ltr,
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      inputFormatters: [
                                        LengthLimitingTextInputFormatter(12),
                                      ],
                                      onSubmitted: (_) => _submit(),
                                      style: ObsidianTypography.mono(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.4,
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
                                      size: 22,
                                      color: ObsidianColors.gemGreen,
                                    ),
                                ],
                              ),
                            ),
                            if (_replacedO) ...[
                              const SizedBox(height: 8),
                              Text(
                                l10n.playerTagHintO,
                                style: ObsidianTypography.labelSmall(
                                  locale,
                                  color: ObsidianColors.solarGold,
                                ),
                              ),
                            ],
                            if (_errorText != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                _errorText!,
                                style: ObsidianTypography.labelSmall(
                                  locale,
                                  color: ObsidianColors.dangerRed,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            PrimaryGradientButton(
                              label: l10n.connectAccount,
                              icon: Icons.bolt_rounded,
                              isLoading: state.isSyncing,
                              onTap: _submit,
                            ),
                            if (state.isSyncing) ...[
                              const SizedBox(height: 20),
                              GlassCard(
                                borderRadius: 16,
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
                                      label: l10n.syncStepRust,
                                      active: state.syncStepIndex == 1,
                                      done: state.syncStepIndex > 1,
                                    ),
                                    const SizedBox(height: 8),
                                    _SyncStepRow(
                                      label: l10n.syncStepAi,
                                      active: state.syncStepIndex == 2,
                                      done: state.syncStepIndex > 2,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            StarrPressable(
                              borderRadius: 12,
                              onTap: state.isSyncing
                                  ? null
                                  : () => state.enterDemoMode(),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.explore_rounded,
                                      size: 16,
                                      color: ObsidianColors.solarGold,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        l10n.previewDemoMode,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ObsidianTypography.labelSmall(
                                          locale,
                                          color: ObsidianColors.solarGold,
                                        ).copyWith(fontSize: 13),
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
          ],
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
        ? ObsidianColors.gemGreen
        : active
            ? ObsidianColors.starrCyan
            : ObsidianColors.textMuted;
    return Row(
      children: [
        Icon(
          done
              ? Icons.check_circle_rounded
              : active
                  ? Icons.radar_rounded
                  : Icons.radio_button_unchecked_rounded,
          size: 16,
          color: color,
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: ObsidianTypography.labelSmall(locale, color: color),
        ),
      ],
    );
  }
}

class _ParticlesPainter extends CustomPainter {
  _ParticlesPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    final pts = <Offset>[];
    for (var i = 0; i < 20; i++) {
      final seed = i * 1.6180339;
      final baseX = ((i * 73) % 100) / 100.0;
      final baseY = ((i * 41) % 100) / 100.0;
      final dx = math.sin((t * 2 * math.pi) + seed) * 0.045;
      final dy = math.cos((t * 2 * math.pi) + seed * 1.3) * 0.04;
      pts.add(Offset((baseX + dx) * size.width, (baseY + dy) * size.height));
    }

    for (var i = 0; i < pts.length; i++) {
      final color = i % 3 == 0
          ? ObsidianColors.starrCyan
          : i % 3 == 1
              ? ObsidianColors.solarGold
              : ObsidianColors.hyperPurple;
      paint.color = color.withValues(alpha: 0.14);
      canvas.drawCircle(pts[i], i % 4 == 0 ? 3.2 : 2.1, paint);

      final next = pts[(i + 1) % pts.length];
      if ((pts[i] - next).distance < 150) {
        linePaint.color = color.withValues(alpha: 0.06);
        canvas.drawLine(pts[i], next, linePaint);
      }
    }
  }

  @override
  bool shouldRepaint(_ParticlesPainter old) => old.t != t;
}
