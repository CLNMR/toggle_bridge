import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/neumorphic_theme.dart';

class NeuButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final NeuStyle style;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final bool isEnabled;

  const NeuButton({
    super.key,
    required this.child,
    this.onPressed,
    this.onLongPress,
    this.style = NeuStyle.button,
    this.color,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
    this.borderRadius,
    this.isEnabled = true,
  });

  @override
  State<NeuButton> createState() => _NeuButtonState();
}

class _NeuButtonState extends State<NeuButton>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _animation = Tween<double>(begin: 1, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (!widget.isEnabled) return;
    setState(() => _isPressed = true);
    _controller.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    if (!widget.isEnabled) return;
    setState(() => _isPressed = false);
    _controller.reverse();
  }

  void _handleTapCancel() {
    if (!widget.isEnabled) return;
    setState(() => _isPressed = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = widget.borderRadius != null
        ? widget.style.copyWith(borderRadius: widget.borderRadius)
        : widget.style;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.isEnabled ? widget.onPressed : null,
      onLongPress: widget.isEnabled ? widget.onLongPress : null,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return Transform.scale(
            scale: _animation.value,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              padding: widget.padding,
              decoration: _isPressed
                  ? NeuTheme.pressedDecoration(
                      style: effectiveStyle,
                      backgroundColor: widget.color ?? AppColors.background,
                    )
                  : NeuTheme.decoration(
                      style: effectiveStyle,
                      backgroundColor: widget.color ?? AppColors.background,
                    ),
              child: Opacity(
                opacity: widget.isEnabled ? 1.0 : 0.5,
                child: widget.child,
              ),
            ),
          );
        },
      ),
    );
  }
}

class NeuIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final Color? iconColor;
  final Color? backgroundColor;
  final bool isEnabled;

  const NeuIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.size = 48,
    this.iconColor,
    this.backgroundColor,
    this.isEnabled = true,
  });

  @override
  State<NeuIconButton> createState() => _NeuIconButtonState();
}

class _NeuIconButtonState extends State<NeuIconButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.isEnabled ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: widget.isEnabled ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: widget.isEnabled ? () => setState(() => _isPressed = false) : null,
      onTap: widget.isEnabled ? widget.onPressed : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        width: widget.size,
        height: widget.size,
        decoration: _isPressed
            ? NeuTheme.pressedDecoration(
                style: NeuStyle.button.copyWith(
                  borderRadius: BorderRadius.circular(widget.size / 2),
                ),
                backgroundColor: widget.backgroundColor ?? AppColors.background,
              )
            : NeuTheme.decoration(
                style: NeuStyle.button.copyWith(
                  borderRadius: BorderRadius.circular(widget.size / 2),
                ),
                backgroundColor: widget.backgroundColor ?? AppColors.background,
              ),
        child: Center(
          child: Icon(
            widget.icon,
            color: widget.isEnabled
                ? (widget.iconColor ?? AppColors.textPrimary)
                : AppColors.textMuted,
            size: widget.size * 0.5,
          ),
        ),
      ),
    );
  }
}

class NeuFloatingActionButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final double size;
  final Color? color;

  const NeuFloatingActionButton({
    super.key,
    required this.child,
    this.onPressed,
    this.size = 64,
    this.color,
  });

  @override
  State<NeuFloatingActionButton> createState() => _NeuFloatingActionButtonState();
}

class _NeuFloatingActionButtonState extends State<NeuFloatingActionButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        width: widget.size,
        height: widget.size,
        decoration: _isPressed
            ? NeuTheme.pressedDecoration(
                style: NeuStyle(
                  depth: 6,
                  intensity: 0.5,
                  blur: 12,
                  borderRadius: BorderRadius.circular(widget.size / 2),
                ),
                backgroundColor: widget.color ?? AppColors.accent,
              )
            : NeuTheme.decoration(
                style: NeuStyle(
                  depth: 6,
                  intensity: 0.5,
                  blur: 12,
                  borderRadius: BorderRadius.circular(widget.size / 2),
                ),
                backgroundColor: widget.color ?? AppColors.accent,
              ),
        child: Center(child: widget.child),
      ),
    );
  }
}
