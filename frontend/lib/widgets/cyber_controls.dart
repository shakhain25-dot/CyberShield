import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/cyber_theme.dart';

/// Animated precision loader used for buttons and scan states.
/// Renders a static arc when reduced-motion is enabled.
class CyberSpinner extends StatefulWidget {
  final double size;
  final Color color;
  final double strokeWidth;

  const CyberSpinner({
    super.key,
    this.size = 16,
    required this.color,
    this.strokeWidth = 2,
  });

  @override
  State<CyberSpinner> createState() => _CyberSpinnerState();
}

class _CyberSpinnerState extends State<CyberSpinner>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldAnimate = !CyberMotion.reduceMotion(context);
    if (shouldAnimate && _controller == null) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 900),
      )..repeat();
    } else if (!shouldAnimate && _controller != null) {
      _controller?.dispose();
      _controller = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      return SizedBox(
        height: widget.size,
        width: widget.size,
        child: CustomPaint(
          painter: _SpinnerPainter(
            color: widget.color,
            strokeWidth: widget.strokeWidth,
            rotation: 0.6,
            trackColor: widget.color.withValues(alpha: 0.18),
          ),
        ),
      );
    }

    return SizedBox(
      height: widget.size,
      width: widget.size,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _SpinnerPainter(
              color: widget.color,
              strokeWidth: widget.strokeWidth,
              rotation: controller.value * 2 * math.pi,
              trackColor: widget.color.withValues(alpha: 0.18),
            ),
          );
        },
      ),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  final Color color;
  final Color trackColor;
  final double strokeWidth;
  final double rotation;

  const _SpinnerPainter({
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
    required this.rotation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, rotation, math.pi * 0.72, false, arc);
    canvas.drawArc(rect, rotation + math.pi, math.pi * 0.28, false, arc);
  }

  @override
  bool shouldRepaint(covariant _SpinnerPainter oldDelegate) {
    return oldDelegate.rotation != rotation ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Adds hover glow, press scale and focus-safe animation around a native
/// Material button so keyboard/screen-reader semantics remain intact.
class CyberButtonMotion extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final Color glowColor;
  final double borderRadius;

  const CyberButtonMotion({
    super.key,
    required this.child,
    required this.enabled,
    required this.glowColor,
    this.borderRadius = CyberRadii.md,
  });

  @override
  State<CyberButtonMotion> createState() => _CyberButtonMotionState();
}

class _CyberButtonMotionState extends State<CyberButtonMotion> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduce = CyberMotion.reduceMotion(context);
    final duration = CyberMotion.effective(context, CyberMotion.fast);
    final active = widget.enabled;
    final hover = active && _hovered;

    return MouseRegion(
      cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (active) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (!_hovered && !_pressed) return;
        setState(() {
          _hovered = false;
          _pressed = false;
        });
      },
      child: Listener(
        onPointerDown: active
            ? (_) => setState(() => _pressed = true)
            : null,
        onPointerUp: active ? (_) => setState(() => _pressed = false) : null,
        onPointerCancel:
            active ? (_) => setState(() => _pressed = false) : null,
        child: AnimatedScale(
          scale: (reduce || !active || !_pressed) ? 1.0 : 0.975,
          duration: duration,
          curve: CyberMotion.easeOut,
          child: AnimatedContainer(
            duration: duration,
            curve: CyberMotion.easeOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: [
                if (active)
                  BoxShadow(
                    color: widget.glowColor.withValues(
                      alpha: hover ? 0.26 : 0.12,
                    ),
                    blurRadius: hover ? 24 : 14,
                    offset: const Offset(0, 7),
                    spreadRadius: -5,
                  ),
              ],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Animated progress bar with rounded gradient fill and restrained glow.
/// Respects reduced-motion settings and preserves the exact numeric value.
class CyberProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final Color backgroundColor;
  final double height;
  final Duration duration;
  final bool glow;

  const CyberProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.backgroundColor = AppColors.surface,
    this.height = 7,
    this.duration = const Duration(milliseconds: 620),
    this.glow = true,
  });

  @override
  Widget build(BuildContext context) {
    final target = value.clamp(0.0, 1.0).toDouble();
    final effectiveDuration = CyberMotion.effective(context, duration);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: effectiveDuration,
      curve: CyberMotion.easeOut,
      builder: (context, animatedValue, _) {
        final radius = BorderRadius.circular(height);
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: radius,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.04),
            ),
            boxShadow: [
              if (glow && animatedValue > 0)
                BoxShadow(
                  color: color.withValues(alpha: 0.32),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                  spreadRadius: -3,
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: animatedValue,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: LinearGradient(
                      colors: [
                        Color.lerp(color, Colors.white, 0.28)!,
                        color,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Premium icon container with layered gradient surface and restrained glow.
class CyberIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double borderRadius;
  final bool elevated;

  const CyberIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = CyberIconSize.badge,
    this.iconSize = CyberIconSize.md,
    this.borderRadius = CyberRadii.sm,
    this.elevated = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.14)!.withValues(alpha: 0.18),
            color.withValues(alpha: 0.08),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                  spreadRadius: -6,
                ),
              ]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 1,
            left: 6,
            right: 6,
            height: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(1),
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.0),
                    Colors.white.withValues(alpha: 0.22),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Icon(icon, color: color, size: iconSize),
        ],
      ),
    );
  }
}

/// Upgraded CyberShield brand mark: layered acid-lime shield with a precision
/// check core. Designed to read cleanly from favicon scale to hero scale.
class CyberBrandMark extends StatelessWidget {
  final double size;
  final bool showGlow;

  const CyberBrandMark({
    super.key,
    this.size = 36,
    this.showGlow = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: size,
      width: size,
      child: CustomPaint(
        painter: _BrandMarkPainter(showGlow: showGlow),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  final bool showGlow;

  const _BrandMarkPainter({required this.showGlow});

  Path _shieldPath(Offset center, double width, double height) {
    final w = width;
    final h = height;
    return Path()
      ..moveTo(center.dx, center.dy - h * 0.56)
      ..lineTo(center.dx + w * 0.5, center.dy - h * 0.34)
      ..lineTo(center.dx + w * 0.5, center.dy + h * 0.06)
      ..cubicTo(
        center.dx + w * 0.48,
        center.dy + h * 0.38,
        center.dx + w * 0.24,
        center.dy + h * 0.55,
        center.dx,
        center.dy + h * 0.66,
      )
      ..cubicTo(
        center.dx - w * 0.24,
        center.dy + h * 0.55,
        center.dx - w * 0.48,
        center.dy + h * 0.38,
        center.dx - w * 0.5,
        center.dy + h * 0.06,
      )
      ..lineTo(center.dx - w * 0.5, center.dy - h * 0.34)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final s = size.width;

    if (showGlow) {
      final glowRect = Rect.fromCircle(center: center, radius: s * 0.62);
      canvas.drawCircle(
        center,
        s * 0.62,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.acidLime.withValues(alpha: 0.16),
              AppColors.acidLime.withValues(alpha: 0.0),
            ],
          ).createShader(glowRect),
      );
    }

    final outer = _shieldPath(center, s * 0.78, s * 0.68);
    final outerBounds = outer.getBounds();
    final outerPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFE4FF8A), AppColors.acidLime, AppColors.acidLimeMuted],
        stops: [0.0, 0.52, 1.0],
      ).createShader(outerBounds);

    canvas.drawPath(outer, outerPaint);

    // Soft top rim highlight.
    canvas.save();
    canvas.clipPath(outer);
    final rimPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.center,
        colors: [
          Colors.white.withValues(alpha: 0.55),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(outerBounds);
    canvas.drawPath(outer, rimPaint..style = PaintingStyle.stroke..strokeWidth = s * 0.07);
    canvas.restore();

    // Inner obsidian shield recess.
    final inner = _shieldPath(center, s * 0.54, s * 0.475);
    final innerBounds = inner.getBounds();
    canvas.drawPath(
      inner,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF171B22), Color(0xFF0A0C10)],
        ).createShader(innerBounds),
    );
    canvas.drawPath(
      inner,
      Paint()
        ..color = AppColors.background.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.025,
    );

    // Precision check / pulse core.
    final checkPaint = Paint()
      ..color = AppColors.acidLime
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.068
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final checkPath = Path()
      ..moveTo(center.dx - s * 0.115, center.dy + s * 0.005)
      ..lineTo(center.dx - s * 0.025, center.dy + s * 0.095)
      ..lineTo(center.dx + s * 0.13, center.dy - s * 0.085);
    canvas.drawPath(checkPath, checkPaint);

    if (showGlow) {
      canvas.drawCircle(
        Offset(center.dx + s * 0.29, center.dy - s * 0.29),
        s * 0.045,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) {
    return oldDelegate.showGlow != showGlow;
  }
}
