import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/cyber_theme.dart';
import 'cyber_controls.dart';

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
    with TickerProviderStateMixin {
  AnimationController? _innerRingCtrl; // 18s CW
  AnimationController? _outerRingCtrl; // 28s CCW
  AnimationController? _innerSatCtrl; // 10s CW
  AnimationController? _outerSatCtrl; // 22s CCW
  AnimationController? _sweepCtrl; // 6s CW
  AnimationController? _shieldCtrl; // 3.5s breathe

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldAnimate = !CyberMotion.reduceMotion(context);
    if (shouldAnimate && _sweepCtrl == null) {
      _innerRingCtrl = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 18),
      )..repeat();
      _outerRingCtrl = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 28),
      )..repeat();
      _innerSatCtrl = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 10),
      )..repeat();
      _outerSatCtrl = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 22),
      )..repeat();
      _sweepCtrl = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 6),
      )..repeat();
      _shieldCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 3500),
      )..repeat(reverse: true);
    } else if (!shouldAnimate && _sweepCtrl != null) {
      _disposeControllers();
    }
  }

  void _disposeControllers() {
    _innerRingCtrl?.dispose();
    _outerRingCtrl?.dispose();
    _innerSatCtrl?.dispose();
    _outerSatCtrl?.dispose();
    _sweepCtrl?.dispose();
    _shieldCtrl?.dispose();
    _innerRingCtrl = null;
    _outerRingCtrl = null;
    _innerSatCtrl = null;
    _outerSatCtrl = null;
    _sweepCtrl = null;
    _shieldCtrl = null;
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(CyberRadii.xl);

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF181D24),
            Color(0xFF0E1116),
            Color(0xFF10150F),
          ],
          stops: [0.0, 0.5, 1.0],
        ),
        border: Border.all(color: AppColors.borderStrong),
        boxShadow: CyberShadows.elevated,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 680;
          final visualSize = isWide ? 204.0 : 128.0;

          final visual = RepaintBoundary(
            child: SizedBox(
              width: visualSize,
              height: visualSize,
              child: ClipOval(
                child: _HeroRadarOrbital(
                  innerRingCtrl: _innerRingCtrl,
                  outerRingCtrl: _outerRingCtrl,
                  innerSatCtrl: _innerSatCtrl,
                  outerSatCtrl: _outerSatCtrl,
                  sweepCtrl: _sweepCtrl,
                  shieldCtrl: _shieldCtrl,
                ),
              ),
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
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.acidLime.withValues(alpha: 0.1),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                      spreadRadius: -4,
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      color: AppColors.acidLime,
                      size: CyberIconSize.xs,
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
              // Layered architectural lighting (restrained, no heavy blur).
              Positioned(
                right: -70,
                top: -80,
                child: IgnorePointer(
                  child: Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.acidLime.withValues(alpha: 0.1),
                          AppColors.acidLime.withValues(alpha: 0.03),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: -90,
                bottom: -110,
                child: IgnorePointer(
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.blue.withValues(alpha: 0.06),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Crisp top rim highlight.
              Positioned(
                top: 0,
                left: 24,
                right: 24,
                height: 1,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: 0.2),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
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
      return CyberButtonMotion(
        enabled: true,
        glowColor: AppColors.acidLime,
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: CyberIconSize.sm),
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
            disabledBackgroundColor: AppColors.acidLime.withValues(alpha: 0.4),
            elevation: 0,
            shadowColor: Colors.transparent,
            overlayColor: AppColors.background.withValues(alpha: 0.1),
            animationDuration: CyberMotion.fast,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(CyberRadii.md),
            ),
          ),
        ),
      );
    }

    return CyberButtonMotion(
      enabled: true,
      glowColor: AppColors.blue,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: CyberIconSize.sm),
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
          backgroundColor: AppColors.surface.withValues(alpha: 0.55),
          side: const BorderSide(color: AppColors.borderStrong),
          overlayColor: AppColors.acidLime.withValues(alpha: 0.08),
          animationDuration: CyberMotion.fast,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CyberRadii.md),
          ),
        ),
      ),
    );
  }
}

/// Layered GPU-friendly orbital radar visual. Each ring, satellite orbit,
/// scanner sweep, and the upright breathing center shield occupies its own
/// centered sibling layer so the shield never rotates with parent rings.
class _HeroRadarOrbital extends StatelessWidget {
  final AnimationController? innerRingCtrl;
  final AnimationController? outerRingCtrl;
  final AnimationController? innerSatCtrl;
  final AnimationController? outerSatCtrl;
  final AnimationController? sweepCtrl;
  final AnimationController? shieldCtrl;

  const _HeroRadarOrbital({
    required this.innerRingCtrl,
    required this.outerRingCtrl,
    required this.innerSatCtrl,
    required this.outerSatCtrl,
    required this.sweepCtrl,
    required this.shieldCtrl,
  });

  Widget _rotate({
    required AnimationController? controller,
    required Widget child,
    bool reverse = false,
  }) {
    if (controller == null) return child;
    final turns = reverse
        ? Tween<double>(begin: 1.0, end: 0.0).animate(controller)
        : controller;
    return RotationTransition(
      turns: turns,
      alignment: Alignment.center,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final shieldScale = shieldCtrl == null
        ? null
        : Tween<double>(begin: 1.0, end: 1.04).animate(
            CurvedAnimation(parent: shieldCtrl!, curve: Curves.easeInOutSine),
          );

    const staticBackdrop = CustomPaint(painter: _RadarStaticBasePainter());
    const outerRing = CustomPaint(painter: _OuterOrbitRingPainter());
    const innerRing = CustomPaint(painter: _InnerOrbitRingPainter());
    const sweepLayer = CustomPaint(painter: _RadarSweepPainter());
    const innerSatLayer = CustomPaint(
      painter: _SatelliteLayerPainter(
        satellites: [
          (angle: 0.0, radiusFactor: 0.70, size: 3.1, trailRadians: 0.95),
          (angle: math.pi * 1.15, radiusFactor: 0.46, size: 2.4, trailRadians: 0.8),
        ],
      ),
    );
    const outerSatLayer = CustomPaint(
      painter: _SatelliteLayerPainter(
        reverse: true,
        satellites: [
          (angle: math.pi * 0.4, radiusFactor: 0.90, size: 3.3, trailRadians: 0.85),
        ],
      ),
    );
    const centerShield = CustomPaint(painter: _CenterShieldPainter());

    return Stack(
      fit: StackFit.expand,
      alignment: Alignment.center,
      children: [
        staticBackdrop,
        // 1. Outer orbital ring — 28s counter-clockwise
        _rotate(controller: outerRingCtrl, reverse: true, child: outerRing),
        // 2. Inner orbital ring — 18s clockwise
        _rotate(controller: innerRingCtrl, child: innerRing),
        // 3. Conic radar scanner sweep — 6s clockwise
        _rotate(controller: sweepCtrl, child: sweepLayer),
        // 4. Satellite nodes on outer orbit — 22s counter-clockwise
        _rotate(controller: outerSatCtrl, reverse: true, child: outerSatLayer),
        // 5. Satellite nodes on inner orbits — 10s clockwise
        _rotate(controller: innerSatCtrl, child: innerSatLayer),
        // 6. Upright breathing center shield — 1 -> 1.04 -> 1 (3.5s)
        shieldScale == null
            ? centerShield
            : ScaleTransition(
                scale: shieldScale,
                alignment: Alignment.center,
                child: centerShield,
              ),
      ],
    );
  }
}

class _RadarStaticBasePainter extends CustomPainter {
  const _RadarStaticBasePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) / 2 - 5;
    final rect = Rect.fromCircle(center: center, radius: maxR);

    // Restrained ambient depth lighting behind the dial.
    canvas.drawCircle(
      center,
      maxR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.acidLime.withValues(alpha: 0.10),
            AppColors.blue.withValues(alpha: 0.03),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    // Hairline crosshairs.
    final crossPaint = Paint()
      ..color = AppColors.borderStrong.withValues(alpha: 0.28)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - maxR * 0.9, center.dy),
      Offset(center.dx + maxR * 0.9, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxR * 0.9),
      Offset(center.dx, center.dy + maxR * 0.9),
      crossPaint,
    );

    // Static baseline guide rings.
    final guidePaint = Paint()
      ..color = AppColors.borderStrong.withValues(alpha: 0.36)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (final factor in [0.90, 0.70, 0.46]) {
      canvas.drawCircle(center, maxR * factor, guidePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarStaticBasePainter oldDelegate) => false;
}

class _OuterOrbitRingPainter extends CustomPainter {
  const _OuterOrbitRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) / 2 - 5;

    // Precision tick ring.
    const tickCount = 72;
    for (int i = 0; i < tickCount; i++) {
      final angle = (i / tickCount) * 2 * math.pi - math.pi / 2;
      final major = i % 6 == 0;
      final inner = maxR * (major ? 0.92 : 0.955);
      final outer = maxR * 0.985;
      canvas.drawLine(
        Offset(
          center.dx + math.cos(angle) * inner,
          center.dy + math.sin(angle) * inner,
        ),
        Offset(
          center.dx + math.cos(angle) * outer,
          center.dy + math.sin(angle) * outer,
        ),
        Paint()
          ..color = (major ? AppColors.acidLime : AppColors.borderStrong)
              .withValues(alpha: major ? 0.38 : 0.28)
          ..strokeWidth = major ? 1.2 : 0.8,
      );
    }

    // Subtle segmented arcs on outer orbit.
    final arcRect = Rect.fromCircle(center: center, radius: maxR * 0.90);
    final arcPaint = Paint()
      ..color = AppColors.acidLime.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, 0.25, 0.75, false, arcPaint);
    canvas.drawArc(arcRect, math.pi + 0.4, 0.65, false, arcPaint..color = AppColors.blue.withValues(alpha: 0.32));
  }

  @override
  bool shouldRepaint(covariant _OuterOrbitRingPainter oldDelegate) => false;
}

class _InnerOrbitRingPainter extends CustomPainter {
  const _InnerOrbitRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) / 2 - 5;

    final innerRect = Rect.fromCircle(center: center, radius: maxR * 0.70);
    // Segmented hairline arc ring rotating clockwise.
    final dashPaint = Paint()
      ..color = AppColors.borderStrong.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 6; i++) {
      final start = (i / 6) * 2 * math.pi;
      canvas.drawArc(innerRect, start, 0.52, false, dashPaint);
    }

    // Restrained acid-lime accent segments on the inner orbit.
    final accentRect = Rect.fromCircle(center: center, radius: maxR * 0.46);
    canvas.drawArc(
      accentRect,
      -math.pi * 0.4,
      0.95,
      false,
      Paint()
        ..color = AppColors.acidLime.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      accentRect,
      math.pi * 0.65,
      0.65,
      false,
      Paint()
        ..color = AppColors.acidLime.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _InnerOrbitRingPainter oldDelegate) => false;
}

class _RadarSweepPainter extends CustomPainter {
  const _RadarSweepPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) / 2 - 5;
    final rect = Rect.fromCircle(center: center, radius: maxR * 0.90);

    // Sweeping conic scanner.
    canvas.drawArc(
      rect,
      -math.pi * 0.62,
      math.pi * 0.62,
      true,
      Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 0.62,
          colors: [
            AppColors.acidLime.withValues(alpha: 0.0),
            AppColors.acidLime.withValues(alpha: 0.08),
            AppColors.acidLime.withValues(alpha: 0.22),
          ],
          stops: const [0.0, 0.55, 1.0],
          transform: const GradientRotation(-math.pi * 0.62),
        ).createShader(rect),
    );

    // Leading scanner needle with soft bloom.
    final needleEnd = Offset(center.dx + maxR * 0.90, center.dy);
    canvas.drawLine(
      center,
      needleEnd,
      Paint()
        ..color = AppColors.acidLime.withValues(alpha: 0.16)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      center,
      needleEnd,
      Paint()
        ..color = AppColors.acidLime.withValues(alpha: 0.82)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarSweepPainter oldDelegate) => false;
}

class _SatelliteLayerPainter extends CustomPainter {
  final List<({double angle, double radiusFactor, double size, double trailRadians})>
      satellites;
  final bool reverse;

  const _SatelliteLayerPainter({
    required this.satellites,
    this.reverse = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) / 2 - 5;

    for (final sat in satellites) {
      final r = maxR * sat.radiusFactor;
      final orbitRect = Rect.fromCircle(center: center, radius: r);
      final pos = Offset(
        center.dx + math.cos(sat.angle) * r,
        center.dy + math.sin(sat.angle) * r,
      );

      // Subtle trailing light arc behind the satellite.
      final trailStart = reverse ? sat.angle : sat.angle - sat.trailRadians;
      canvas.drawArc(
        orbitRect,
        trailStart,
        sat.trailRadians,
        false,
        Paint()
          ..shader = SweepGradient(
            startAngle: 0,
            endAngle: sat.trailRadians,
            colors: reverse
                ? [
                    AppColors.acidLime.withValues(alpha: 0.58),
                    AppColors.acidLime.withValues(alpha: 0.0),
                  ]
                : [
                    AppColors.acidLime.withValues(alpha: 0.0),
                    AppColors.acidLime.withValues(alpha: 0.58),
                  ],
            transform: GradientRotation(trailStart),
          ).createShader(orbitRect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );

      // Restrained outer halo + crisp bright core.
      canvas.drawCircle(
        pos,
        sat.size * 3.8,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.acidLime.withValues(alpha: 0.28),
              AppColors.acidLime.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: pos, radius: sat.size * 3.8)),
      );
      canvas.drawCircle(
        pos,
        sat.size,
        Paint()..color = const Color(0xFFE6FF94),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SatelliteLayerPainter oldDelegate) => false;
}

class _CenterShieldPainter extends CustomPainter {
  const _CenterShieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) / 2 - 5;
    final badgeR = maxR * 0.30;

    // Layered center shield badge.
    canvas.drawCircle(
      center,
      badgeR * 1.55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.acidLime.withValues(alpha: 0.16),
            AppColors.acidLime.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: badgeR * 1.55)),
    );
    canvas.drawCircle(
      center,
      badgeR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          radius: 1.25,
          colors: [Color(0xFF20262F), Color(0xFF0C0E12)],
        ).createShader(Rect.fromCircle(center: center, radius: badgeR)),
    );
    canvas.drawCircle(
      center,
      badgeR,
      Paint()
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 1.5,
          colors: [
            AppColors.acidLime.withValues(alpha: 0.7),
            AppColors.acidLime.withValues(alpha: 0.18),
            AppColors.acidLime.withValues(alpha: 0.55),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: badgeR))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      center,
      badgeR * 0.82,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Minimal geometric shield glyph with subtle inner fill.
    final w = badgeR * 0.84;
    final h = badgeR * 1.0;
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

    final shieldBounds = shieldPath.getBounds();
    canvas.drawPath(
      shieldPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.acidLime.withValues(alpha: 0.22),
            AppColors.acidLime.withValues(alpha: 0.03),
          ],
        ).createShader(shieldBounds),
    );
    canvas.drawPath(
      shieldPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE2FF88), AppColors.acidLime],
        ).createShader(shieldBounds)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeJoin = StrokeJoin.round,
    );

    // Precision check core.
    final checkPath = Path()
      ..moveTo(center.dx - w * 0.24, center.dy + h * 0.02)
      ..lineTo(center.dx - w * 0.04, center.dy + h * 0.22)
      ..lineTo(center.dx + w * 0.28, center.dy - h * 0.16);
    canvas.drawPath(
      checkPath,
      Paint()
        ..color = AppColors.acidLime
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CenterShieldPainter oldDelegate) => false;
}
