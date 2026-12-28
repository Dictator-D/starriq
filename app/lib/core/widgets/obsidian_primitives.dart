import 'dart:math' as math;
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../motion/starr_motion.dart';
import '../theme/obsidian_theme.dart';

/// Deep Obsidian background canvas with top ambient Starr Cyan radial glow (380px radius).
class ObsidianCanvas extends StatelessWidget {
  const ObsidianCanvas({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: ColoredBox(color: ObsidianColors.canvasPrimary),
        ),
        Positioned(
          top: -120,
          left: 0,
          right: 0,
          height: 500,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.35),
                  radius: 0.92,
                  colors: [
                    ObsidianColors.starrCyan.withValues(alpha: 0.08),
                    ObsidianColors.starrCyan.withValues(alpha: 0.025),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

/// Obsidian Solar frosted glass surface with 18px blur and 1px diagonal luminous border.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.borderRadius = ObsidianRadii.card,
    this.padding = const EdgeInsets.all(16),
    this.fillColor = ObsidianColors.glassFill,
    this.borderGradient,
    this.blurSigma = 18.0,
    this.width,
    this.height,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color fillColor;
  final Gradient? borderGradient;
  final double blurSigma;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final grad = borderGradient ??
        const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ObsidianColors.borderHighlightTopLeft,
            ObsidianColors.borderHighlightBottomRight,
          ],
        );

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: CustomPaint(
          foregroundPainter: _GradientBorderPainter(
            radius: borderRadius,
            strokeWidth: 1.0,
            gradient: grad,
          ),
          child: Container(
            width: width,
            height: height,
            padding: padding,
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: radius,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _GradientBorderPainter extends CustomPainter {
  _GradientBorderPainter({
    required this.radius,
    required this.strokeWidth,
    required this.gradient,
  });

  final double radius;
  final double strokeWidth;
  final Gradient gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(strokeWidth / 2), Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = gradient.createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_GradientBorderPainter old) =>
      old.radius != radius || old.strokeWidth != strokeWidth || old.gradient != gradient;
}

/// Tactile 54px primary CTA button with diagonal gradient, top inner highlight, and drop glow.
class PrimaryGradientButton extends StatelessWidget {
  const PrimaryGradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.gradient = ObsidianColors.cyanActionGradient,
    this.glowColor = ObsidianColors.starrCyan,
    this.height = 54,
    this.textColor = ObsidianColors.canvasPrimary,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Gradient gradient;
  final Color glowColor;
  final double height;
  final Color textColor;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ObsidianRadii.control),
        boxShadow: [
          BoxShadow(
            color: glowColor.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: StarrPressable(
        borderRadius: ObsidianRadii.control,
        hapticStyle: 'medium',
        glowColor: Colors.white,
        onTap: isLoading ? null : onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(ObsidianRadii.control),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.35), width: 1),
            ),
          ),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: ObsidianColors.canvasPrimary,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: textColor),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ObsidianTypography.bodyMedium(locale, color: textColor).copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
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

/// Aggressively cached Brawl Stars CDN image with shimmer placeholder and crisp SVG fallback.
class StarrNetworkImage extends StatelessWidget {
  const StarrNetworkImage({
    super.key,
    required this.url,
    required this.width,
    required this.height,
    this.fit = BoxFit.contain,
    this.borderRadius = 0,
    this.fallbackAsset = 'assets/icons/starriq_logo.svg',
  });

  final String url;
  final double width;
  final double height;
  final BoxFit fit;
  final double borderRadius;
  final String fallbackAsset;

  @override
  Widget build(BuildContext context) {
    final child = url.isEmpty
        ? _fallback()
        : CachedNetworkImage(
            imageUrl: url,
            width: width,
            height: height,
            fit: fit,
            placeholder: (_, __) => StarrShimmer(
              width: width,
              height: height,
              borderRadius: borderRadius > 0 ? borderRadius : 10,
            ),
            errorWidget: (_, __, ___) => _fallback(),
            fadeInDuration: const Duration(milliseconds: 180),
          );

    if (borderRadius > 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: child,
      );
    }
    return child;
  }

  Widget _fallback() {
    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.all((math.min(width, height) * 0.16).clamp(2, 12)),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(borderRadius > 0 ? borderRadius : 10),
      ),
      child: SvgPicture.asset(fallbackAsset),
    );
  }
}

/// Circular arc gauge displaying the Rust Account Power Index (`0 - 100`).
class PowerRingGauge extends StatelessWidget {
  const PowerRingGauge({
    super.key,
    required this.score,
    this.size = 44,
    this.strokeWidth = 4.2,
  });

  final double score;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: (score / 100).clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutExpo,
        builder: (_, value, __) {
          return CustomPaint(
            painter: _PowerRingPainter(progress: value, strokeWidth: strokeWidth),
            child: Center(
              child: Text(
                '${(value * 100).round()}',
                textDirection: TextDirection.ltr,
                style: ObsidianTypography.mono(
                  fontSize: size * 0.28,
                  fontWeight: FontWeight.w800,
                  color: ObsidianColors.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PowerRingPainter extends CustomPainter {
  _PowerRingPainter({required this.progress, required this.strokeWidth});

  final double progress;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = Colors.white.withValues(alpha: 0.08),
    );

    final sweep = progress * 2 * math.pi;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 1.5 * math.pi,
        colors: [
          ObsidianColors.starrCyan,
          ObsidianColors.solarGold,
          ObsidianColors.hyperPink,
          ObsidianColors.starrCyan,
        ],
      ).createShader(rect);

    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(_PowerRingPainter old) => old.progress != progress;
}

/// Detached floating navigation capsule (66px height, 26px radius, 22px blur).
/// Features elevated 48x48 glowing AI Coach orb in center and animated neon indicator pill.
class StarrFloatingDock extends StatelessWidget {
  const StarrFloatingDock({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.labels,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<String> labels; // 5 items: Dashboard, Brawlers, AI, Season, Settings

  static const List<IconData> _icons = [
    Icons.dashboard_rounded,
    Icons.grid_view_rounded,
    Icons.auto_awesome_rounded,
    Icons.local_fire_department_rounded,
    Icons.tune_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Positioned(
      left: 16,
      right: 16,
      bottom: bottomPadding + 14,
      child: SizedBox(
        height: 74,
        child: Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            GlassCard(
              height: 66,
              borderRadius: ObsidianRadii.dock,
              fillColor: ObsidianColors.dockGlassFill,
              blurSigma: 22,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: List.generate(5, (index) {
                  if (index == 2) {
                    return const Expanded(child: SizedBox());
                  }
                  final active = currentIndex == index;
                  return Expanded(
                    child: StarrPressable(
                      borderRadius: 18,
                      hapticStyle: 'light',
                      onTap: () => onSelect(index),
                      child: SizedBox(
                        height: 58,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: active ? 1.12 : 1.0,
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutBack,
                              child: Icon(
                                _icons[index],
                                size: 22,
                                color: active
                                    ? ObsidianColors.starrCyan
                                    : ObsidianColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              labels[index],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: ObsidianTypography.fontForLocale(
                                  Localizations.localeOf(context),
                                ),
                                fontSize: 10,
                                fontWeight:
                                    active ? FontWeight.w800 : FontWeight.w600,
                                color: active
                                    ? ObsidianColors.textPrimary
                                    : ObsidianColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutQuart,
                              width: active ? 24 : 0,
                              height: 3,
                              decoration: BoxDecoration(
                                color: ObsidianColors.starrCyan,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: active
                                    ? [
                                        BoxShadow(
                                          color: ObsidianColors.starrCyan
                                              .withValues(alpha: 0.65),
                                          blurRadius: 8,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            // Center elevated glowing AI Coach orb (48x48px)
            Positioned(
              top: 0,
              child: StarrPressable(
                borderRadius: 999,
                hapticStyle: 'medium',
                glowColor: ObsidianColors.starrCyan,
                onTap: () => onSelect(2),
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: currentIndex == 2
                        ? ObsidianColors.hyperGradient
                        : const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              ObsidianColors.starrCyan,
                              ObsidianColors.hyperPurple,
                            ],
                          ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (currentIndex == 2
                                ? ObsidianColors.hyperPink
                                : ObsidianColors.starrCyan)
                            .withValues(alpha: 0.48),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 26,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
