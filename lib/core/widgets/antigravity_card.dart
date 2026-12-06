import 'package:material_ui/material_ui.dart';
import '../constants/app_constants.dart';
import '../theme/antigravity_colors.dart';

/// Clean floating card surface that adapts automatically to Light and Dark mode.
class AntigravityCard extends StatelessWidget {
  const AntigravityCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.borderRadius,
    this.backgroundColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius =
        borderRadius ?? BorderRadius.circular(AppConstants.cardBorderRadius);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: backgroundColor ?? theme.colorScheme.surface,
        border: Border.all(
          color: theme.colorScheme.outline,
          width: 1.0,
        ),
        boxShadow: AppColors.cardShadow(theme.brightness),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
