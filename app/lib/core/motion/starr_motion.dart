import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import '../native/starr_native_bridge.dart';
import '../theme/obsidian_theme.dart';

/// Shared spring parameters for instant tactile rebound.
const SpringDescription kStarrSpring = SpringDescription(
  mass: 1.0,
  stiffness: 540.0,
  damping: 22.0,
);

/// Universal tactile wrapper for buttons, cards, tabs, brawler tiles, and chips.
/// - PointerDown: scales 1.0 -> 0.94 (75ms easeOutCubic), boosts border alpha, triggers Kotlin haptics.
/// - PointerUp: springs back to 1.0 (`mass:1.0, stiffness:540, damping:22`) + localized tap-coord ripple (280ms).
class StarrPressable extends StatefulWidget {
  const StarrPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.hapticStyle = 'light',
    this.enableHaptics = true,
    this.borderRadius = ObsidianRadii.card,
    this.glowColor = ObsidianColors.starrCyan,
    this.pressedScale = 0.94,
    this.showBorderBoost = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String hapticStyle;
  final bool enableHaptics;
  final double borderRadius;
  final Color glowColor;
  final double pressedScale;
  final bool showBorderBoost;

  @override
  State<StarrPressable> createState() => _StarrPressableState();
}

class _StarrPressableState extends State<StarrPressable>
    with TickerProviderStateMixin {
  late final AnimationController _scaleController;
  late final AnimationController _rippleController;
  bool _isPressed = false;
  Offset _tapOrigin = Offset.zero;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      value: 1.0,
      lowerBound: 0.88,
      upperBound: 1.06,
    );
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _rippleController.dispose();
    super.dispose();
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (widget.onTap == null && widget.onLongPress == null) return;
    _tapOrigin = event.localPosition;
    setState(() => _isPressed = true);
    _scaleController.animateTo(
      widget.pressedScale,
      duration: const Duration(milliseconds: 75),
      curve: Curves.easeOutCubic,
    );
    if (widget.enableHaptics) {
      StarrNativeBridge.instance.triggerHaptic(widget.hapticStyle);
    }
  }

  void _handlePointerRelease({bool triggerRipple = true}) {
    if (!_isPressed) return;
    setState(() => _isPressed = false);
    final simulation = SpringSimulation(
      kStarrSpring,
      _scaleController.value,
      1.0,
      2.2,
    );
    _scaleController.animateWith(simulation);
    if (triggerRipple) {
      _rippleController.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);
    return Listener(
      onPointerDown: _handlePointerDown,
      onPointerUp: (_) => _handlePointerRelease(triggerRipple: true),
      onPointerCancel: (_) => _handlePointerRelease(triggerRipple: false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedBuilder(
          animation: Listenable.merge([_scaleController, _rippleController]),
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleController.value,
              child: ClipRRect(
                borderRadius: radius,
                child: CustomPaint(
                  foregroundPainter: _TapRipplePainter(
                    origin: _tapOrigin,
                    progress: _rippleController.value,
                    color: widget.glowColor,
                    borderRadius: widget.borderRadius,
                    borderAlpha: widget.showBorderBoost
                        ? (_isPressed ? 0.45 : 0.12)
                        : 0.0,
                  ),
                  child: child,
                ),
              ),
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class _TapRipplePainter extends CustomPainter {
  _TapRipplePainter({
    required this.origin,
    required this.progress,
    required this.color,
    required this.borderRadius,
    required this.borderAlpha,
  });

  final Offset origin;
  final double progress;
  final Color color;
  final double borderRadius;
  final double borderAlpha;

  @override
  void paint(Canvas canvas, Size size) {
    if (borderAlpha > 0) {
      final rrect = RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(borderRadius),
      );
      canvas.drawRRect(
        rrect.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = color.withValues(alpha: borderAlpha),
      );
    }

    if (progress <= 0 || progress >= 1) return;
    final maxRadius = (size.longestSide * 0.95).clamp(40.0, 260.0);
    final eased = Curves.easeOutCubic.transform(progress);
    final currentRadius = maxRadius * eased;
    final alpha = (1.0 - progress) * 0.28;

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: origin, radius: currentRadius));

    canvas.drawCircle(origin, currentRadius, paint);
  }

  @override
  bool shouldRepaint(_TapRipplePainter old) =>
      old.progress != progress ||
      old.borderAlpha != borderAlpha ||
      old.origin != origin;
}

/// Custom directional 220ms page route respecting RTL/LTR.
class StarrPageRoute<T> extends PageRouteBuilder<T> {
  StarrPageRoute({required Widget page, bool isRtl = true})
      : super(
          transitionDuration: const Duration(milliseconds: 220),
          reverseTransitionDuration: const Duration(milliseconds: 180),
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, _, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutQuart,
            );
            final dx = isRtl ? -12.0 : 12.0;
            return FadeTransition(
              opacity: curved,
              child: AnimatedBuilder(
                animation: curved,
                builder: (ctx, childWidget) {
                  final offsetX = dx * (1 - curved.value);
                  final scale = 0.97 + (0.03 * curved.value);
                  return Transform.translate(
                    offset: Offset(offsetX, 0),
                    child: Transform.scale(scale: scale, child: childWidget),
                  );
                },
                child: child,
              ),
            );
          },
        );
}

/// 1100ms diagonal metallic sweep shimmer skeleton replacing generic spinners.
class StarrShimmer extends StatefulWidget {
  const StarrShimmer({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 16,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  State<StarrShimmer> createState() => _StarrShimmerState();
}

class _StarrShimmerState extends State<StarrShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final slide = -1.5 + (_controller.value * 3.0);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(slide - 0.6, -0.4),
              end: Alignment(slide + 0.6, 0.4),
              colors: const [
                ObsidianColors.shimmerBase,
                ObsidianColors.shimmerHighlight,
                ObsidianColors.shimmerBase,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Smooth tabular number counter (`600ms`, `Curves.easeOutExpo`).
class StarrAnimatedCounter extends StatelessWidget {
  const StarrAnimatedCounter({
    super.key,
    required this.value,
    required this.style,
    this.formatter,
    this.duration = const Duration(milliseconds: 600),
  });

  final num value;
  final TextStyle style;
  final String Function(num)? formatter;
  final Duration duration;

  static String formatComma(num n) {
    final rounded = n.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < rounded.length; i++) {
      final posFromEnd = rounded.length - i;
      buf.write(rounded[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buf.write(',');
      }
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutExpo,
      builder: (_, current, __) {
        final text =
            formatter != null ? formatter!(current) : formatComma(current);
        return Text(
          text,
          style: style,
          textDirection: TextDirection.ltr,
        );
      },
    );
  }
}
