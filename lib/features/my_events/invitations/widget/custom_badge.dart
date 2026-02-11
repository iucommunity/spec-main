import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

class CustomBadge extends StatelessWidget {
  final String label;
  final EdgeInsetsGeometry? padding;
  final TextStyle? style;
  final Color? activeColor;
  final double? radius;
  final bool isActive;

  const CustomBadge({
    required this.label,
    this.padding,
    this.style,
    this.radius,
    this.isActive = false,
    this.activeColor = AppColors.primary,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final color = activeColor ?? AppColors.primary;

    return AnimatedContainer(
      duration: AppDurations.fast,
      curve: AppCurves.standard,
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: isActive ? AppGradients.primary : null,
        color: isActive ? null : AppColors.glassFill,
        borderRadius: BorderRadius.circular(radius ?? AppRadii.pill),
        border: Border.all(
          color: isActive
              ? color.withValues(alpha: 0.3)
              : AppColors.glassBorder,
        ),
        boxShadow: isActive ? AppEffects.glowShadow : null,
      ),
      child: Text(
        label,
        style: (style ??
                const TextStyle(
                  fontSize: 12,
                  height: 1,
                  fontWeight: FontWeight.w500,
                ))
            .copyWith(
          color: isActive ? AppColors.textOnPrimary : AppColors.textSecondary,
        ),
      ),
    );
  }
}
