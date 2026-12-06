import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../constants/app_constants.dart';
import '../theme/antigravity_colors.dart';

/// Simple translucent container used for modals and the floating bottom navigation bar.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius,
    this.blurSigma = 16.0,
    this.tintColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final double blurSigma;
  final Color? tintColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius =
        borderRadius ?? BorderRadius.circular(AppConstants.cardBorderRadius);
    final defaultTint = theme.colorScheme.surface.withValues(alpha: 0.90);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppColors.cardShadow(theme.brightness),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              color: tintColor ?? defaultTint,
              border: Border.all(
                color: borderColor ?? theme.colorScheme.outline,
                width: 1.0,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
