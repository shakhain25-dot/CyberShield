import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/cyber_theme.dart';

/// Editorial obsidian command banner with a subtle animated radar-shield
/// telemetry visual. Contains zero fabricated metrics.
class CyberHeroBanner extends StatefulWidget {
  final VoidCallback? onOpenPhishing;
  final VoidCallback? onOpenFraud;

  const CyberHeroBanner({
    super.key,
    this.onOpenPhishing,
    this.onOpenFraud,
  });

  @override
  State<CyberHeroBanner> createState() => _CyberHeroBannerState();
}

class _CyberHeroBannerState extends State<CyberHeroBanner>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldAnimate = !CyberMotion.reduceMotion(context);
    if (shouldAnimate && _controller == null) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 9),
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
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(CyberRadii.xl),
        border: Border.all(color: AppColors.borderStrong),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF15191F),
            Color(0xFF0E1116),
            Color(0xFF111612),
          ],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 680;
          final visualSize = isWide ? 188.0 : 120.0;

          final visual = SizedBox(
            width: visualSize,
            height: visualSize,
            child: _controller == null
                ? CustomPaint(
                    painter: _RadarShieldPainter(progress: 0.18),
                  )
                : AnimatedBuilder(
                    animation: _controller!,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _RadarShieldPainter(
                          progress: _controller!.value,
                        ),
                      );
                    },
                  ),
          );

          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.acidLime.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(CyberRadii.pill),
                  border: Border.all(
                    color: AppColors.acidLime.withValues(alpha: 0.28),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      color: AppColors.acidLime,
                      size: 13,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'INTELLIGENT THREAT PROTECTION',
                      style: TextStyle(
                        color: AppColors.acidLime,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Inspect URLs & banking transactions through a unified AI defense layer.',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.35,
                  height: 1.32,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Character-level phishing URL analysis and ensemble transaction fraud evaluation powered by live machine learning and deep learning models.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                  height: 1.55,
                ),
              ),
              if (widget.onOpenPhishing != null ||
                  widget.onOpenFraud != null) ...[
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (widget.onOpenPhishing != null)
                      _HeroActionButton(
                        label: 'Scan a URL',
                        icon: Icons.link_rounded,
                        isPrimary: true,
                        onPressed: widget.onOpenPhishing!,
                      ),
                    if (widget.onOpenFraud != null)
                      _HeroActionButton(
                        label: 'Analyze Transaction',
                        icon: Icons.account_balance_rounded,
                        isPrimary: false,
                        onPressed: widget.onOpenFraud!,
                      ),
                  ],
                ),
              ],
            ],
          );

          return Stack(
            children: [
              // Subtle architectural corner glow
              Positioned(
                right: -60,
                top: -60,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.acidLime.withValues(alpha: 0.09),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(isWide ? 28 : 20),
                child: isWide
                    ? Row(
                        children: [
                          Expanded(child: copy),
                          const SizedBox(width: 28),
                          visual,
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          copy,
                          const SizedBox(height: 20),
                          Center(child: visual),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeroActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onPressed;

  const _HeroActionButton({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (isPrimary) {
      return ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.acidLime,
          foregroundColor: AppColors.background,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CyberRadii.md),
          ),
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.borderStrong),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CyberRadii.md),
        ),
      ),
    );
  }
}

/// CustomPainter rendering concentric precision rings, hairline crosshairs,
/// a rotating acid-lime radar sweep arc, and a minimalist shield emblem.
class _RadarShieldPainter extends CustomPainter {
  final double progress;

  _RadarShieldPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) / 2 - 6;

    // Concentric rings
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final factor in [1.0, 0.72, 0.44]) {
      ringPaint.color = AppColors.borderStrong.withValues(
        alpha: factor == 1.0 ? 0.55 : 0.4,
      );
      canvas.drawCircle(center, maxR * factor, ringPaint);
    }

    // Subtle crosshair ticks
    final crossPaint = Paint()
      ..color = AppColors.borderStrong.withValues(alpha: 0.35)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - maxR, center.dy),
      Offset(center.dx + maxR, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxR),
      Offset(center.dx, center.dy + maxR),
      crossPaint,
    );

    // Sweeping radar cone
    final sweepAngle = progress * 2 * math.pi;
    final rect = Rect.fromCircle(center: center, radius: maxR);
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 0.65,
        colors: [
          AppColors.acidLime.withValues(alpha: 0.0),
          AppColors.acidLime.withValues(alpha: 0.24),
        ],
        transform: GradientRotation(sweepAngle - math.pi * 0.65),
      ).createShader(rect);

    canvas.drawArc(
      rect,
      sweepAngle - math.pi * 0.65,
      math.pi * 0.65,
      true,
      sweepPaint,
    );

    // Leading radar needle
    final needleEnd = Offset(
      center.dx + math.cos(sweepAngle) * maxR,
      center.dy + math.sin(sweepAngle) * maxR,
    );
    final needlePaint = Paint()
      ..color = AppColors.acidLime.withValues(alpha: 0.75)
      ..strokeWidth = 1.5;
    canvas.drawLine(center, needleEnd, needlePaint);

    // Orbiting telemetry nodes (purely decorative)
    final nodePositions = [
      (angle: 0.85, radius: maxR * 0.72),
      (angle: 2.65, radius: maxR * 0.85),
      (angle: 4.55, radius: maxR * 0.56),
    ];

    for (final node in nodePositions) {
      final pos = Offset(
        center.dx + math.cos(node.angle) * node.radius,
        center.dy + math.sin(node.angle) * node.radius,
      );
      final delta = ((sweepAngle - node.angle) % (2 * math.pi)).abs();
      final isLit = delta < 0.75;
      canvas.drawCircle(
        pos,
        isLit ? 3.8 : 2.6,
        Paint()
          ..color = AppColors.acidLime.withValues(alpha: isLit ? 0.95 : 0.32),
      );
      if (isLit) {
        canvas.drawCircle(
          pos,
          8,
          Paint()..color = AppColors.acidLime.withValues(alpha: 0.16),
        );
      }
    }

    // Center shield badge
    final badgeR = maxR * 0.27;
    canvas.drawCircle(
      center,
      badgeR,
      Paint()..color = AppColors.surface,
    );
    canvas.drawCircle(
      center,
      badgeR,
      Paint()
        ..color = AppColors.acidLime.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Minimal geometric shield glyph
    final w = badgeR * 0.86;
    final h = badgeR * 1.02;
    final shieldPath = Path()
      ..moveTo(center.dx, center.dy - h * 0.58)
      ..lineTo(center.dx + w * 0.56, center.dy - h * 0.32)
      ..lineTo(center.dx + w * 0.56, center.dy + h * 0.08)
      ..quadraticBezierTo(
        center.dx + w * 0.52,
        center.dy + h * 0.46,
        center.dx,
        center.dy + h * 0.64,
      )
      ..quadraticBezierTo(
        center.dx - w * 0.52,
        center.dy + h * 0.46,
        center.dx - w * 0.56,
        center.dy + h * 0.08,
      )
      ..lineTo(center.dx - w * 0.56, center.dy - h * 0.32)
      ..close();

    canvas.drawPath(
      shieldPath,
      Paint()
        ..color = AppColors.acidLime.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarShieldPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
