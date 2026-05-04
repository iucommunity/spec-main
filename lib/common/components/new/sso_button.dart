import 'package:flutter/material.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:spectraven/design/tokens.dart';

class SSOButton extends StatelessWidget {
  final String buttonText;
  final void Function()? onPressed;
  final bool isDoingAction;
  final bool isFullWidth;
  /// Asset path for the leading icon. Defaults to the Google logo so existing
  /// call sites keep working; Apple / Facebook callers pass their own asset.
  final String iconAsset;
  const SSOButton({
    super.key,
    this.onPressed,
    this.isFullWidth = true,
    this.buttonText = "Continue",
    this.isDoingAction = false,
    this.iconAsset = 'assets/icons/google.png',
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: isFullWidth ? double.infinity : null,
      child: GestureDetector(
        onTap: isDoingAction ? null : onPressed,
        child: AnimatedOpacity(
          opacity: isDoingAction ? 0.7 : 1.0,
          duration: AppDurations.fast,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            decoration: BoxDecoration(
              color: AppColors.glassFillLight,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppColors.glassBorder, width: 1.5),
            ),
            child: Stack(
              children: [
                Visibility(
                  visible: isDoingAction,
                  maintainAnimation: true,
                  maintainState: true,
                  maintainSize: true,
                  child: Center(
                    child: LoadingAnimationWidget.staggeredDotsWave(
                      color: AppColors.textPrimary,
                      size: 20,
                    ),
                  ),
                ),
                Visibility(
                  visible: !isDoingAction,
                  maintainAnimation: true,
                  maintainState: true,
                  maintainSize: true,
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          iconAsset,
                          height: 20,
                          width: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          buttonText,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            height: 1.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
