import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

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
    return CupertinoButton(
        padding: EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        borderRadius: BorderRadius.circular(15),
        color: ColorConstants.primaryBlue,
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
                  child: Text(
                buttonText,
                style: TextStyles.button.copyWith(color: Colors.white),
              )))
        ]));
  }
}
