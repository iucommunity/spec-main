import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class SSOButton extends StatelessWidget {
  final String buttonText;
  final void Function()? onPressed;
  final bool isDoingAction;
  final bool isFullWidth;
  const SSOButton(
      {super.key,
      this.onPressed,
      this.isFullWidth = true,
      this.buttonText = "Continue",
      this.isDoingAction = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
        width: isFullWidth ? double.infinity : null,
        child: CupertinoButton(
            padding: EdgeInsets.symmetric(vertical: 20, horizontal: 24),
            color: Color(0x80DDDDDD),
            borderRadius: BorderRadius.circular(15),
            onPressed: isDoingAction ? () {} : onPressed,
            child: Stack(children: [
              Visibility(
                  visible: isDoingAction,
                  maintainAnimation: true,
                  maintainState: true,
                  maintainSize: true,
                  child: Center(
                      child: LoadingAnimationWidget.staggeredDotsWave(
                          color: Colors.white, size: 20))),
              Visibility(
                  visible: !isDoingAction,
                  maintainAnimation: true,
                  maintainState: true,
                  maintainSize: true,
                  child: Center(
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 8,
                          children: [
                        Image.asset('assets/icons/google.png'),
                        isDoingAction
                            ? CupertinoActivityIndicator(
                                color: ColorConstants.inputBorder)
                            : Text(
                                buttonText,
                                style: TextStyles.button
                                    .copyWith(color: ColorConstants.typo),
                              ),
                      ])))
            ])));
  }
}
