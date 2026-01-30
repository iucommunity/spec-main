import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:flutter/material.dart';

class CustomBadge extends StatelessWidget {
  final String label;
  final EdgeInsetsGeometry? padding;
  final TextStyle? style;
  final Color? activeColor;
  final double? radius;
  final bool isActive;
  const CustomBadge(
      {required this.label,
      this.padding,
      this.style,
      this.radius,
      this.isActive = false,
      this.activeColor = ColorConstants.primaryBlue,
      super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: isActive ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(radius ?? 4),
          border: Border.all(color: activeColor!)),
      child: Text(
        label,
        style: (style ??
                const TextStyle(
                    fontSize: 12, height: 1, fontWeight: FontWeight.w500))
            .copyWith(color: isActive ? Colors.white : activeColor),
      ),
    );
  }
}
