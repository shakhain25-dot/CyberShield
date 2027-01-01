import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/cyber_theme.dart';

/// Staggered fade + subtle upward entrance for dashboard sections.
/// Automatically renders immediately when reduced-motion is enabled.
class CyberStaggeredEntrance extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration baseDelay;
  final Duration duration;
  final double offsetY;

  const CyberStaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.baseDelay = const Duration(milliseconds: 55),
    this.duration = const Duration(milliseconds: 420),
    this.offsetY = 16,
  });

  @override
  State<CyberStaggeredEntrance> createState() =>
      _CyberStaggeredEntranceState();
}

class _CyberStaggeredEntranceState extends State<CyberStaggeredEntrance>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _opacity;
  Animation<Offset>? _slide;
  Timer? _delayTimer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (CyberMotion.reduceMotion(context)) {
      return;
    }

    final controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _controller = controller;
    _opacity = CurvedAnimation(
      parent: controller,
      curve: Curves.easeOutCubic,
    );
    _slide = Tween<Offset>(
      begin: Offset(0, widget.offsetY),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: Curves.easeOutCubic,
      ),
    );

    final delay = widget.baseDelay * widget.index;
    if (delay == Duration.zero) {
      controller.forward();
    } else {
      _delayTimer = Timer(delay, () {
        if (mounted && _controller == controller) {
          controller.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return widget.child;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity?.value ?? 1.0,
          child: Transform.translate(
            offset: _slide?.value ?? Offset.zero,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Interactive obsidian surface with subtle hover border elevation and press
/// feedback. Respects reduced-motion settings.
class CyberInteractiveCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? hoverBorderColor;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color backgroundColor;
  final Color borderColor;
  final ValueChanged<bool>? onHoverChanged;

  const CyberInteractiveCard({
    super.key,
    required this.child,
    this.onTap,
    this.hoverBorderColor,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = CyberRadii.lg,
    this.backgroundColor = AppColors.card,
    this.borderColor = AppColors.border,
    this.onHoverChanged,
  });

  @override
  State<CyberInteractiveCard> createState() => _CyberInteractiveCardState();
}

class _CyberInteractiveCardState extends State<CyberInteractiveCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  void _setHovered(bool value) {
    if (_isHovered == value) return;
    setState(() => _isHovered = value);
    widget.onHoverChanged?.call(value);
  }

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = CyberMotion.reduceMotion(context);
    final duration = CyberMotion.effective(context, CyberMotion.fast);
    final activeBorder = _isHovered
        ? (widget.hoverBorderColor ?? AppColors.borderStrong)
        : widget.borderColor;
    final activeBg =
        _isHovered ? AppColors.cardElevated : widget.backgroundColor;

    final scale = (reduce || !_isPressed || widget.onTap == null) ? 1.0 : 0.988;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => _setHovered(true),
      onExit: (_) {
        _setHovered(false);
        _setPressed(false);
      },
      child: GestureDetector(
        onTapDown: widget.onTap != null ? (_) => _setPressed(true) : null,
        onTapUp: widget.onTap != null ? (_) => _setPressed(false) : null,
        onTapCancel: widget.onTap != null ? () => _setPressed(false) : null,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: scale,
          duration: duration,
          curve: CyberMotion.easeOut,
          child: AnimatedContainer(
            duration: duration,
            curve: CyberMotion.easeOut,
            padding: widget.padding,
            decoration: BoxDecoration(
              color: activeBg,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(color: activeBorder),
              boxShadow: _isHovered && widget.onTap != null
                  ? [
                      BoxShadow(
                        color: (widget.hoverBorderColor ?? AppColors.acidLime)
                            .withValues(alpha: 0.08),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : const [],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Pulsing telemetry dot for live connection states.
/// Renders statically when [active] is false or reduced-motion is enabled.
class CyberPulseDot extends StatefulWidget {
  final Color color;
  final double size;
  final bool active;

  const CyberPulseDot({
    super.key,
    required this.color,
    this.size = 8,
    this.active = true,
  });

  @override
  State<CyberPulseDot> createState() => _CyberPulseDotState();
}

class _CyberPulseDotState extends State<CyberPulseDot>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant CyberPulseDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncController();
  }

  void _syncController() {
    final shouldAnimate = widget.active && !CyberMotion.reduceMotion(context);
    if (shouldAnimate && _controller == null) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1800),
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
      return Container(
        height: widget.size,
        width: widget.size,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
        ),
      );
    }

    return SizedBox(
      height: widget.size * 2.2,
      width: widget.size * 2.2,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          final t = controller.value;
          final ringScale = 0.7 + (t * 0.9);
          final ringOpacity = (1.0 - t) * 0.55;
          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: ringScale,
                child: Container(
                  height: widget.size * 1.6,
                  width: widget.size * 1.6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.color.withValues(alpha: ringOpacity),
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              child!,
            ],
          );
        },
        child: Container(
          height: widget.size,
          width: widget.size,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// Smoothly animates the transition whenever [activeIndex] changes while
/// preserving every child's widget state inside an [IndexedStack].
class CyberAnimatedTabStack extends StatefulWidget {
  final int activeIndex;
  final List<Widget> children;

  const CyberAnimatedTabStack({
    super.key,
    required this.activeIndex,
    required this.children,
  });

  @override
  State<CyberAnimatedTabStack> createState() => _CyberAnimatedTabStackState();
}

class _CyberAnimatedTabStackState extends State<CyberAnimatedTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1.0,
  );

  @override
  void didUpdateWidget(covariant CyberAnimatedTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex) {
      if (CyberMotion.reduceMotion(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stack = IndexedStack(
      index: widget.activeIndex,
      children: widget.children,
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        return Opacity(
          opacity: 0.35 + (t * 0.65),
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * 8),
            child: child,
          ),
        );
      },
      child: stack,
    );
  }
}
