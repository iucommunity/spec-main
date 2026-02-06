import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

/// A glassmorphism card with frosted backdrop blur, translucent fill, and
/// subtle border stroke.
class GlassCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? fillColor;
  final Color? borderColor;
  final double? blurSigma;
  final List<BoxShadow>? shadows;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.borderRadius = AppRadii.card,
    this.padding,
    this.margin,
    this.fillColor,
    this.borderColor,
    this.blurSigma,
    this.shadows,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sigma = blurSigma ?? AppEffects.activeBlurSigma;
    final fill = fillColor ?? AppColors.glassFill;
    final border = borderColor ?? AppColors.glassBorder;
    final radius = BorderRadius.circular(borderRadius);

    Widget card = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: radius,
            border: Border.all(color: border, width: 1),
            gradient: AppGradients.glass,
            boxShadow: shadows,
          ),
          padding: padding,
          margin: margin,
          child: child,
        ),
      ),
    );

    if (onTap != null) {
      card = GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: card,
      );
    }

    return card;
  }
}

/// A glass card without backdrop filter for performance-critical lists.
/// Uses a solid translucent fill instead of blur.
class GlassCardLite extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final List<BoxShadow>? shadows;

  const GlassCardLite({
    super.key,
    required this.child,
    this.borderRadius = AppRadii.card,
    this.padding,
    this.margin,
    this.onTap,
    this.shadows,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);

    Widget card = Container(
      decoration: BoxDecoration(
        color: AppColors.glassFillLight,
        borderRadius: radius,
        border: Border.all(color: AppColors.glassBorder, width: 1),
        boxShadow: shadows,
      ),
      padding: padding,
      margin: margin,
      child: child,
    );

    if (onTap != null) {
      card = GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: card,
      );
    }

    return card;
  }
}
