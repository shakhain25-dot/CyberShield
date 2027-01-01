import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../main.dart';
import 'cyber_controls.dart';
import 'cyber_motion.dart';

class AuthValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? validateFullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your full name.';
    }
    if (trimmed.length < 2) {
      return 'Full name must be at least 2 characters.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your email address.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  static String? validateLoginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password.';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  static String? validateRegistrationPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please create a password.';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Include at least one uppercase letter.';
    }
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Include at least one lowercase letter.';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Include at least one number.';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }
    if (value != password) {
      return 'Passwords do not match.';
    }
    return null;
  }
}

class PasswordStrength {
  final double progress;
  final String label;
  final Color color;
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasNumber;
  final bool hasSpecial;

  const PasswordStrength({
    required this.progress,
    required this.label,
    required this.color,
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasNumber,
    required this.hasSpecial,
  });

  factory PasswordStrength.evaluate(String password) {
    final hasMinLength = password.length >= 8;
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
    final hasLowercase = RegExp(r'[a-z]').hasMatch(password);
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);
    final hasSpecial =
        RegExp(r'''[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\/;`~]''').hasMatch(password);

    int score = 0;
    if (hasMinLength) score += 1;
    if (hasUppercase) score += 1;
    if (hasLowercase) score += 1;
    if (hasNumber) score += 1;
    if (hasSpecial) score += 1;

    if (password.isEmpty) {
      return PasswordStrength(
        progress: 0,
        label: 'Enter a password',
        color: AppColors.muted,
        hasMinLength: hasMinLength,
        hasUppercase: hasUppercase,
        hasLowercase: hasLowercase,
        hasNumber: hasNumber,
        hasSpecial: hasSpecial,
      );
    }

    if (score <= 2) {
      return PasswordStrength(
        progress: 0.25,
        label: 'Weak',
        color: AppColors.red,
        hasMinLength: hasMinLength,
        hasUppercase: hasUppercase,
        hasLowercase: hasLowercase,
        hasNumber: hasNumber,
        hasSpecial: hasSpecial,
      );
    }
    if (score == 3) {
      return PasswordStrength(
        progress: 0.5,
        label: 'Fair',
        color: AppColors.orange,
        hasMinLength: hasMinLength,
        hasUppercase: hasUppercase,
        hasLowercase: hasLowercase,
        hasNumber: hasNumber,
        hasSpecial: hasSpecial,
      );
    }
    if (score == 4) {
      return PasswordStrength(
        progress: 0.78,
        label: 'Good',
        color: AppColors.blue,
        hasMinLength: hasMinLength,
        hasUppercase: hasUppercase,
        hasLowercase: hasLowercase,
        hasNumber: hasNumber,
        hasSpecial: hasSpecial,
      );
    }
    return PasswordStrength(
      progress: 1.0,
      label: 'Strong',
      color: AppColors.green,
      hasMinLength: hasMinLength,
      hasUppercase: hasUppercase,
      hasLowercase: hasLowercase,
      hasNumber: hasNumber,
      hasSpecial: hasSpecial,
    );
  }
}

class PasswordStrengthIndicator extends StatelessWidget {
  final String password;

  const PasswordStrengthIndicator({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final strength = PasswordStrength.evaluate(password);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Password strength',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              strength.label,
              style: TextStyle(
                color: strength.color,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: strength.progress),
          duration: CyberMotion.effective(
            context,
            const Duration(milliseconds: 320),
          ),
          curve: CyberMotion.easeOut,
          builder: (context, value, _) {
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  if (strength.progress > 0)
                    BoxShadow(
                      color: strength.color.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  backgroundColor: AppColors.surface,
                  color: strength.color,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _CriteriaBadge(label: '8+ chars', met: strength.hasMinLength),
            _CriteriaBadge(label: 'Uppercase', met: strength.hasUppercase),
            _CriteriaBadge(label: 'Lowercase', met: strength.hasLowercase),
            _CriteriaBadge(label: 'Number', met: strength.hasNumber),
            _CriteriaBadge(label: 'Symbol', met: strength.hasSpecial),
          ],
        ),
      ],
    );
  }
}

class _CriteriaBadge extends StatelessWidget {
  final String label;
  final bool met;

  const _CriteriaBadge({required this.label, required this.met});

  @override
  Widget build(BuildContext context) {
    final color = met ? AppColors.green : AppColors.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.circle_outlined,
          size: 12,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(color: color, fontSize: 10),
        ),
      ],
    );
  }
}

class AuthBrandHeader extends StatelessWidget {
  final bool centered;

  const AuthBrandHeader({super.key, this.centered = true});

  @override
  Widget build(BuildContext context) {
    final alignment =
        centered ? CrossAxisAlignment.center : CrossAxisAlignment.start;

    return Column(
      crossAxisAlignment: alignment,
      children: [
        const CyberBrandMark(size: 62),
        const SizedBox(height: 14),
        const Text(
          'CyberShield AI',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Secure Your Digital World',
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 13,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

class AuthScaffold extends StatelessWidget {
  final Widget child;

  const AuthScaffold({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: _AnimatedAuthAmbientLayer(),
              ),
            ),
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isDesktop = constraints.maxWidth >= 960;

                  if (!isDesktop) {
                    return Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 28,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CyberStaggeredEntrance(
                                index: 0,
                                child: AuthBrandHeader(centered: true),
                              ),
                              const SizedBox(height: 26),
                              CyberStaggeredEntrance(
                                index: 1,
                                child: _AuthCardShell(child: child),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return Row(
                    children: [
                      const Expanded(
                        flex: 5,
                        child: _DesktopSecurityPanel(),
                      ),
                      Expanded(
                        flex: 6,
                        child: Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(36),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 460),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CyberStaggeredEntrance(
                                    index: 1,
                                    offsetY: 18,
                                    child: _AuthCardShell(child: child),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthCardShell extends StatelessWidget {
  final Widget child;

  const _AuthCardShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CyberRadii.xl),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF181C24),
            AppColors.card,
            Color(0xFF0F1217),
          ],
          stops: [0.0, 0.45, 1.0],
        ),
        border: Border.all(color: AppColors.border),
        boxShadow: CyberShadows.elevated,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(CyberRadii.xl - 1),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 22,
              right: 22,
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
            Padding(padding: const EdgeInsets.all(28), child: child),
          ],
        ),
      ),
    );
  }
}

class _DesktopSecurityPanel extends StatelessWidget {
  const _DesktopSecurityPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.transparent,
        border: Border(
          right: BorderSide(color: AppColors.border),
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 52, vertical: 44),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CyberStaggeredEntrance(
                  index: 0,
                  offsetY: 14,
                  child: AuthBrandHeader(centered: false),
                ),
                const SizedBox(height: 30),
                const CyberStaggeredEntrance(
                  index: 1,
                  offsetY: 14,
                  child: _AuthLiveStatusBadge(),
                ),
                const SizedBox(height: 20),
                const CyberStaggeredEntrance(
                  index: 2,
                  offsetY: 16,
                  child: Text(
                    'AI-Powered Banking\nThreat Intelligence',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      height: 1.18,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const CyberStaggeredEntrance(
                  index: 3,
                  offsetY: 14,
                  child: Text(
                    'Protect your accounts with real-time phishing URL analysis and multi-model transaction fraud detection.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 14,
                      height: 1.65,
                    ),
                  ),
                ),
                const SizedBox(height: 34),
                const CyberStaggeredEntrance(
                  index: 4,
                  offsetY: 14,
                  child: _SecurityFeatureItem(
                    icon: Icons.link_rounded,
                    color: AppColors.blue,
                    title: 'Phishing CNN Detection',
                    subtitle: 'Character-level deep learning URL risk analysis.',
                  ),
                ),
                const SizedBox(height: 12),
                const CyberStaggeredEntrance(
                  index: 5,
                  offsetY: 14,
                  child: _SecurityFeatureItem(
                    icon: Icons.account_balance_rounded,
                    color: AppColors.acidLime,
                    title: 'Multi-Model Fraud Engine',
                    subtitle: 'Decision Tree, Random Forest, and XGBoost checks.',
                  ),
                ),
                const SizedBox(height: 12),
                const CyberStaggeredEntrance(
                  index: 6,
                  offsetY: 14,
                  child: _SecurityFeatureItem(
                    icon: Icons.lock_outline_rounded,
                    color: AppColors.blue,
                    title: 'Secure Session Architecture',
                    subtitle: 'Token-based authentication with zero plaintext storage.',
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

class _AuthLiveStatusBadge extends StatelessWidget {
  const _AuthLiveStatusBadge();

  @override
  Widget build(BuildContext context) {
    final isTest =
        WidgetsBinding.instance.runtimeType.toString().contains('Test');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
      decoration: BoxDecoration(
        color: AppColors.acidLime.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(CyberRadii.pill),
        border: Border.all(
          color: AppColors.acidLime.withValues(alpha: 0.24),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CyberPulseDot(
            color: AppColors.acidLime,
            size: 6,
            active: !isTest,
          ),
          const SizedBox(width: 8),
          const Text(
            'ENCRYPTED ACCESS GATEWAY',
            style: TextStyle(
              color: AppColors.acidLime,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Seamless obsidian ambient backdrop with slow-breathing aura and delicate
/// rotating orbital arcs — no grid boxes and no tinted teal box.
class _AnimatedAuthAmbientLayer extends StatefulWidget {
  const _AnimatedAuthAmbientLayer();

  @override
  State<_AnimatedAuthAmbientLayer> createState() =>
      _AnimatedAuthAmbientLayerState();
}

class _AnimatedAuthAmbientLayerState extends State<_AnimatedAuthAmbientLayer>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isTest =
        WidgetsBinding.instance.runtimeType.toString().contains('Test');
    final shouldAnimate = !CyberMotion.reduceMotion(context) && !isTest;
    if (shouldAnimate && _controller == null) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 26),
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
      return const CustomPaint(
        painter: _AuthAmbientPainter(progress: 0.15),
      );
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _AuthAmbientPainter(progress: controller.value),
        );
      },
    );
  }
}

class _AuthAmbientPainter extends CustomPainter {
  final double progress;

  const _AuthAmbientPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final phase = progress * 2 * math.pi;

    // Gentle breathing acid-lime radial aura near upper-left brand area.
    final driftX = math.sin(phase) * 28;
    final driftY = math.cos(phase) * 18;
    final limeAlpha = 0.055 + (math.sin(phase * 2) * 0.015);
    final limeCenter = Offset(size.width * 0.14 + driftX, size.height * 0.18 + driftY);
    final limeRadius = math.max(size.width, size.height) * 0.36;

    canvas.drawCircle(
      limeCenter,
      limeRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.acidLime.withValues(alpha: limeAlpha),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: limeCenter, radius: limeRadius)),
    );

    // Subtle cool silver-blue counterweight glow near lower-right.
    final blueCenter = Offset(
      size.width * 0.86 - driftX * 0.6,
      size.height * 0.84 - driftY * 0.6,
    );
    final blueRadius = math.max(size.width, size.height) * 0.34;
    canvas.drawCircle(
      blueCenter,
      blueRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.blue.withValues(alpha: 0.045),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: blueCenter, radius: blueRadius)),
    );

    // Delicate rotating orbital rings in the left-panel periphery (no grid lines).
    final orbitCenter = Offset(size.width * 0.22, size.height * 0.78);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final radii = [150.0, 225.0, 300.0];
    for (int i = 0; i < radii.length; i++) {
      final r = radii[i];
      ringPaint.color = AppColors.borderStrong.withValues(
        alpha: 0.16 - (i * 0.03),
      );
      canvas.drawCircle(orbitCenter, r, ringPaint);

      // Travelling luminous arc segment along each ring.
      final dir = i.isEven ? 1.0 : -1.0;
      final start = phase * dir + (i * 2.1);
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round
        ..color = (i == 1 ? AppColors.blue : AppColors.acidLime)
            .withValues(alpha: 0.28);

      canvas.drawArc(
        Rect.fromCircle(center: orbitCenter, radius: r),
        start,
        0.55,
        false,
        arcPaint,
      );

      // Orbiting signal node dot at the leading tip of the arc.
      final tipAngle = start + 0.55;
      final tip = Offset(
        orbitCenter.dx + math.cos(tipAngle) * r,
        orbitCenter.dy + math.sin(tipAngle) * r,
      );
      final nodeColor = i == 1 ? AppColors.blue : AppColors.acidLime;
      canvas.drawCircle(
        tip,
        2.5,
        Paint()..color = nodeColor.withValues(alpha: 0.65),
      );
      canvas.drawCircle(
        tip,
        6.5,
        Paint()..color = nodeColor.withValues(alpha: 0.14),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuthAmbientPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _SecurityFeatureItem extends StatefulWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _SecurityFeatureItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  State<_SecurityFeatureItem> createState() => _SecurityFeatureItemState();
}

class _SecurityFeatureItemState extends State<_SecurityFeatureItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final duration = CyberMotion.effective(context, CyberMotion.fast);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: duration,
        curve: CyberMotion.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: _hovered
              ? AppColors.cardElevated.withValues(alpha: 0.9)
              : AppColors.card.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(CyberRadii.md),
          border: Border.all(
            color: _hovered
                ? widget.color.withValues(alpha: 0.36)
                : AppColors.border.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CyberIconBadge(
              icon: widget.icon,
              color: widget.color,
              size: 40,
              iconSize: CyberIconSize.lg,
              borderRadius: 11,
              elevated: true,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.subtitle,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData prefixIcon;
  final bool obscureText;
  final bool enabled;
  final Widget? suffixIcon;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;

  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.prefixIcon,
    this.obscureText = false,
    this.enabled = true,
    this.suffixIcon,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.validator,
    this.onFieldSubmitted,
    this.onChanged,
    this.autofillHints,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late final FocusNode _focusNode = FocusNode()..addListener(_onFocusChange);
  bool _focused = false;

  void _onFocusChange() {
    if (_focused == _focusNode.hasFocus) return;
    setState(() => _focused = _focusNode.hasFocus);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(CyberRadii.md),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    final duration = CyberMotion.effective(context, CyberMotion.fast);
    final enabled = widget.enabled;

    return AnimatedContainer(
      duration: duration,
      curve: CyberMotion.easeOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CyberRadii.md),
        boxShadow: [
          if (_focused && enabled)
            BoxShadow(
              color: AppColors.acidLime.withValues(alpha: 0.16),
              blurRadius: 20,
              offset: const Offset(0, 4),
              spreadRadius: -6,
            ),
        ],
      ),
      child: TextFormField(
        focusNode: _focusNode,
        controller: widget.controller,
        obscureText: widget.obscureText,
        enabled: enabled,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        validator: widget.validator,
        onFieldSubmitted: widget.onFieldSubmitted,
        onChanged: widget.onChanged,
        autofillHints: widget.autofillHints,
        cursorColor: AppColors.acidLime,
        style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
          labelStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
          floatingLabelStyle: TextStyle(
            color: _focused ? AppColors.acidLime : AppColors.muted,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
          hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
          prefixIcon: Icon(
            widget.prefixIcon,
            color: enabled
                ? (_focused ? AppColors.acidLime : AppColors.green)
                : AppColors.textDim,
            size: CyberIconSize.lg,
          ),
          suffixIcon: widget.suffixIcon,
          filled: true,
          fillColor: _focused
              ? const Color(0xFF11151B)
              : AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 15,
          ),
          border: _border(AppColors.border),
          enabledBorder: _border(
            _focused
                ? AppColors.acidLime.withValues(alpha: 0.7)
                : AppColors.border,
          ),
          disabledBorder: _border(AppColors.border.withValues(alpha: 0.6)),
          focusedBorder: _border(AppColors.acidLime, width: 1.5),
          errorBorder: _border(AppColors.red),
          focusedErrorBorder: _border(AppColors.red, width: 1.5),
        ),
      ),
    );
  }
}

class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final String loadingLabel;
  final bool isLoading;
  final VoidCallback? onPressed;
  final IconData icon;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.loadingLabel,
    required this.isLoading,
    required this.onPressed,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = !isLoading && onPressed != null;

    return SizedBox(
      width: double.infinity,
      child: CyberButtonMotion(
        enabled: enabled,
        glowColor: AppColors.acidLime,
        child: ElevatedButton.icon(
          onPressed: isLoading ? null : onPressed,
          icon: isLoading
              ? const CyberSpinner(
                  size: 16,
                  color: AppColors.background,
                )
              : Icon(icon, size: CyberIconSize.md),
          label: Text(
            isLoading ? loadingLabel : label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.15,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.acidLime,
            foregroundColor: AppColors.background,
            disabledBackgroundColor: AppColors.acidLime.withValues(alpha: 0.38),
            disabledForegroundColor: AppColors.background.withValues(alpha: 0.7),
            elevation: 0,
            shadowColor: Colors.transparent,
            overlayColor: AppColors.background.withValues(alpha: 0.1),
            animationDuration: CyberMotion.fast,
            minimumSize: const Size.fromHeight(50),
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(CyberRadii.md),
            ),
          ),
        ),
      ),
    );
  }
}

enum AuthBannerType { info, success, warning, error }

class AuthStatusBanner extends StatelessWidget {
  final AuthBannerType type;
  final String message;

  const AuthStatusBanner({
    super.key,
    required this.type,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;

    switch (type) {
      case AuthBannerType.info:
        color = AppColors.blue;
        icon = Icons.info_outline_rounded;
      case AuthBannerType.success:
        color = AppColors.green;
        icon = Icons.check_circle_outline_rounded;
      case AuthBannerType.warning:
        color = AppColors.orange;
        icon = Icons.warning_amber_rounded;
      case AuthBannerType.error:
        color = AppColors.red;
        icon = Icons.error_outline_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CyberRadii.md),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.14),
            color.withValues(alpha: 0.06),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 16,
            offset: const Offset(0, 6),
            spreadRadius: -6,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CyberIconBadge(
            icon: icon,
            color: color,
            size: 28,
            iconSize: CyberIconSize.sm,
            borderRadius: CyberRadii.sm,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
