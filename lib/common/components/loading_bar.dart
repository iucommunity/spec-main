import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:spectraven/design/tokens.dart';

class LoadingOverlay extends StatelessWidget {
  final Color color;
  final double size;

  const LoadingOverlay({
    super.key,
    this.color = AppColors.primary,
    this.size = 50,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: LoadingAnimationWidget.stretchedDots(
        color: color,
        size: size,
      ),
    );
  }
}

class LoadingOverlayWithBackdrop extends LoadingOverlay {
  const LoadingOverlayWithBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
        child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
            child: Container(
              color: AppColors.scrim.withValues(alpha: 0.3),
              child: super.build(context),
            )));
  }
}
