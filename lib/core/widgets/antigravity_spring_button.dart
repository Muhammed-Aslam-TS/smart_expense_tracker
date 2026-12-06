import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/theme.dart';

/// Pressable wrapper driven by [SpringSimulation] for smooth tactile feedback.
class AntigravitySpringButton extends StatefulWidget {
  const AntigravitySpringButton({
    super.key,
    required this.child,
    required this.onTap,
    this.pressedScale = 0.94,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;

  @override
  State<AntigravitySpringButton> createState() =>
      _AntigravitySpringButtonState();
}

class _AntigravitySpringButtonState extends State<AntigravitySpringButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: 1.0,
      lowerBound: 0.85,
      upperBound: 1.08,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    final simulation = SpringSimulation(
      AppTheme.defaultSpring,
      _controller.value,
      target,
      0.0,
    );
    _controller.animateWith(simulation);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => _animateTo(widget.pressedScale),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              _animateTo(1.0);
              widget.onTap?.call();
            },
      onTapCancel: widget.onTap == null ? null : () => _animateTo(1.0),
      child: ScaleTransition(
        scale: _controller,
        child: widget.child,
      ),
    );
  }
}
