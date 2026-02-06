import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

/// Minimal glass app bar with title + action icons.
class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final double height;

  const GlassAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.actions,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.height = 56,
  });

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: AppEffects.activeBlurSigma * 0.6,
          sigmaY: AppEffects.activeBlurSigma * 0.6,
        ),
        child: AppBar(
          backgroundColor: AppColors.background.withValues(alpha: 0.7),
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          elevation: 0,
          automaticallyImplyLeading: automaticallyImplyLeading,
          leading: leading,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          title: titleWidget ??
              (title != null
                  ? Text(
                      title!,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : null),
          actions: actions != null
              ? [
                  ...actions!,
                  const SizedBox(width: 8),
                ]
              : null,
        ),
      ),
    );
  }
}
