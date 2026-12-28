import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../motion/starr_motion.dart';
import '../services/asset_preloader_service.dart';
import '../theme/obsidian_theme.dart';

/// Solid matte Obsidian canvas (#0B0E14) — zero neon radial haze.
class ObsidianCanvas extends StatelessWidget {
  const ObsidianCanvas({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ObsidianColors.canvasPrimary,
      child: child,
    );
  }
}

/// Crisp matte surface card (#141923) with 1px solid border (#232A38).
/// Replaces heavy neon blurs and rainbow gradient strokes.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.borderRadius = ObsidianRadii.card,
    this.padding = const EdgeInsets.all(14),
    this.fillColor = ObsidianColors.surfaceLevel1,
    this.borderColor,
    this.borderGradient,
    this.blurSigma = 0.0,
    this.width,
    this.height,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color fillColor;
  final Color? borderColor;
  final Gradient? borderGradient; // Kept optional for source compatibility, ignored unless matte
  final double blurSigma;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? ObsidianColors.borderSubtle,
          width: 1.0,
        ),
      ),
      child: child,
    );
  }
}

/// BiDi-safe LTR text wrapper for tags, English names, numbers, and mixed tokens in RTL screens.
class LtrText extends StatelessWidget {
  const LtrText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      ),
    );
  }
}

/// Clean matte CTA button (#38BDF8 or #F5B942) with crisp edges and zero heavy outer glow.
class PrimaryGradientButton extends StatelessWidget {
  const PrimaryGradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.gradient,
    this.backgroundColor,
    this.glowColor = Colors.transparent,
    this.height = 48,
    this.textColor = ObsidianColors.canvasPrimary,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Color glowColor;
  final double height;
  final Color textColor;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final bg = backgroundColor ??
        (gradient == ObsidianColors.solarGoldGradient
            ? ObsidianColors.matteGold
            : ObsidianColors.matteCyan);
    return StarrPressable(
      borderRadius: ObsidianRadii.control,
      hapticStyle: 'medium',
      glowColor: Colors.white,
      onTap: isLoading ? null : onTap,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(ObsidianRadii.control),
        ),
        alignment: Alignment.center,
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: textColor,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: textColor),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ObsidianTypography.bodyMedium(locale, color: textColor).copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Aggressively cached Brawl Stars CDN image with matte shimmer placeholder and crisp SVG fallback.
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
            cacheManager: AssetPreloaderService.cacheManager,
            width: width,
            height: height,
            fit: fit,
            placeholder: (_, _) => StarrShimmer(
              width: width,
              height: height,
              borderRadius: borderRadius > 0 ? borderRadius : 10,
            ),
            errorWidget: (_, _, _) => _fallback(),
            fadeInDuration: const Duration(milliseconds: 120),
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

/// Clean matte circular gauge for account rating score (`0 - 100`).
class PowerRingGauge extends StatelessWidget {
  const PowerRingGauge({
    super.key,
    required this.score,
    this.size = 44,
    this.strokeWidth = 3.8,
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
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutExpo,
        builder: (_, value, _) {
          return CustomPaint(
            painter: _PowerRingPainter(progress: value, strokeWidth: strokeWidth),
            child: Center(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '${(value * 100).round()}',
                  style: ObsidianTypography.mono(
                    fontSize: size * 0.28,
                    fontWeight: FontWeight.w800,
                    color: ObsidianColors.matteGold,
                  ),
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
        ..color = ObsidianColors.borderSubtle,
    );

    final sweep = progress * 2 * math.pi;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = ObsidianColors.matteGold;

    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(_PowerRingPainter old) => old.progress != progress;
}

/// Matte Floating Pill Navigation Bar with spring-animated active pill slider
/// and custom minimalist geometric SVG icon for the StarrIQ Coach tab.
class StarrFloatingDock extends StatefulWidget {
  const StarrFloatingDock({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.labels,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<String> labels; // Home, Explore, StarrIQ, News, Profile

  @override
  State<StarrFloatingDock> createState() => _StarrFloatingDockState();
}

class _StarrFloatingDockState extends State<StarrFloatingDock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _positionAnim;
  double _fromIndex = 0;

  static const List<IconData> _icons = [
    Icons.home_rounded,
    Icons.explore_rounded,
    Icons.circle, // Unused — tab 2 uses custom starriq_coach.svg
    Icons.newspaper_rounded,
    Icons.person_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.currentIndex.toDouble();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _positionAnim = AlwaysStoppedAnimation<double>(_fromIndex);
  }

  @override
  void didUpdateWidget(covariant StarrFloatingDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      final start = _positionAnim.value;
      final end = widget.currentIndex.toDouble();
      _positionAnim = Tween<double>(begin: start, end: end).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
      );
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final locale = Localizations.localeOf(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Positioned(
      left: 16,
      right: 16,
      bottom: bottomPadding + 12,
      child: Container(
        height: 62,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: ObsidianColors.surfaceLevel1.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: ObsidianColors.borderSubtle,
            width: 1.0,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slotWidth = constraints.maxWidth / 5;
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final visualIndex = _positionAnim.value.clamp(0.0, 4.0);
                final pillLeft = isRtl
                    ? constraints.maxWidth - (visualIndex + 1) * slotWidth
                    : visualIndex * slotWidth;
                return Stack(
                  children: [
                    Positioned(
                      left: pillLeft,
                      top: 0,
                      bottom: 0,
                      width: slotWidth,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                        decoration: BoxDecoration(
                          color: ObsidianColors.matteGold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: ObsidianColors.matteGold.withValues(alpha: 0.45),
                            width: 1.0,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(5, (index) {
                        final active = widget.currentIndex == index;
                        final iconColor = active
                            ? ObsidianColors.matteGold
                            : ObsidianColors.textMuted;
                        return Expanded(
                          child: StarrPressable(
                            borderRadius: 999,
                            hapticStyle: index == 2 ? 'medium' : 'light',
                            onTap: () => widget.onSelect(index),
                            child: SizedBox(
                              height: double.infinity,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedScale(
                                    scale: active ? 1.08 : 0.96,
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOutCubic,
                                    child: index == 2
                                        ? SvgPicture.asset(
                                            'assets/icons/starriq_coach.svg',
                                            width: 22,
                                            height: 22,
                                            colorFilter: ColorFilter.mode(
                                              iconColor,
                                              BlendMode.srcIn,
                                            ),
                                          )
                                        : Icon(
                                            _icons[index],
                                            size: 20,
                                            color: iconColor,
                                          ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.labels[index],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: ObsidianTypography.fontForLocale(locale),
                                      fontSize: 9.5,
                                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                                      color: active
                                          ? ObsidianColors.textPrimary
                                          : ObsidianColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
