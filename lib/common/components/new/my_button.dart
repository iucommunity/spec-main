import 'package:flutter/material.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:spectraven/design/tokens.dart';

class MyButton extends StatelessWidget {
  final String buttonText;
  final void Function()? onPressed;
  final bool isDoingAction;
  const MyButton(
      {super.key,
      this.onPressed,
      this.buttonText = "Continue",
      this.isDoingAction = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isDoingAction ? null : onPressed,
      child: AnimatedOpacity(
        opacity: isDoingAction ? 0.7 : 1.0,
        duration: AppDurations.fast,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          decoration: BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: AppRadii.pillBorder,
            boxShadow: AppEffects.glowShadow,
          ),
          child: Stack(children: [
            Visibility(
              visible: isDoingAction,
              maintainAnimation: true,
              maintainState: true,
              maintainSize: true,
              child: Center(
                child: LoadingAnimationWidget.staggeredDotsWave(
                    color: AppColors.textOnPrimary, size: 20),
              ),
            ),
            Visibility(
              visible: !isDoingAction,
              maintainAnimation: true,
              maintainState: true,
              maintainSize: true,
              child: Center(
                child: Text(
                  buttonText,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textOnPrimary,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
